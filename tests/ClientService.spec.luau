-- The real ClientService with the services around it as stand-ins: which studio a client gets when the player
-- lets them in, and what the server tells the screens about it (D55).
local Actions = require("../src/shared/game/Actions")
local Offline = require("./lib/Offline")
local Schema = require("../src/shared/save/Schema")
local Starter = require("./lib/Starter")
local bandConfig = require("../src/shared/config/bands")

local PLAYER = { UserId = 5 }
-- What stands in the test studios: enough for a cover band and for somebody with a guitar.
local GEAR = {
	mic_dynamic = 3,
	drum_kit = 1,
	keyboard = 1,
	bass = 1,
	guitar_basic = 2,
	guitar_acoustic = 1,
	amp_basic = 2,
	mixer_16ch = 1,
	speaker_small = 1,
	power_strip_6 = 2,
}

-- A server with one player who owns `studios`, all with the same gear. `tick()` lets a second pass, `ask` is
-- what the player's screen sends, `heard` what it was sent last, by remote.
local function world(studios)
	local ctx = Actions.context()
	local data = Schema.template()
	data.stats.sessions = 50
	data.reputation = 2000
	local item = 0
	for _, studioId in studios do
		Starter.open(data, studioId)
		for defId, count in GEAR do
			for _ = 1, count do
				item += 1
				-- Only what is in which studio matters here, not where.
				data.inventory.items["i" .. item] =
					{ defId = defId, spot = { studio = studioId, x = 5, z = 5, r = 0 } }
			end
		end
	end
	local w = { data = data, now = 100, heard = {}, groups = {}, log = {} }
	local handlers, onLoaded = {}, nil
	local none = function() end
	local groups = {
		new = function(_, people)
			local group = { figures = { {} }, ids = {}, name = people[1].npc.name }
			table.insert(w.groups, group)
			return group
		end,
		toQueue = none,
		toStudio = function(group, studio)
			group.studio = studio.id
		end,
		setPlaying = none,
		setSong = function(group, id, share)
			group.song = { id = id, share = share }
		end,
		paid = function(group, userId, cash, reputation, remark)
			group.paid = {
				userId = userId,
				cash = cash,
				reputation = reputation,
				remark = remark,
				left = group.left == true,
			}
		end,
		leave = function(group)
			group.left = true
		end,
		arrivesAt = function()
			return 0
		end,
	}
	w.group = groups
	local env = Offline.new({
		Net = {
			remote = function(name)
				return {
					OnServerEvent = {
						Connect = function(_, callback)
							handlers[name] = callback
						end,
					},
					FireClient = function(_, _, ...)
						w.heard[name] = { ... }
					end,
				}
			end,
		},
		RateLimit = {
			allow = function()
				return true
			end,
		},
		ClientFigures = { init = none },
		ClientGroup = groups,
		FanCrowd = { AHEAD = 0, AHEAD_TO_STUDIO = 0, new = none, follow = none, leave = none },
		EconomyService = {
			context = function()
				return ctx
			end,
			logCash = none,
			push = none,
		},
		PassService = {
			perksOf = function()
				return {}
			end,
		},
		PlotService = {
			hasPlot = function()
				return true
			end,
			indexOf = function()
				return 1
			end,
			onRebuilt = none,
		},
		SaveService = {
			get = function()
				return data
			end,
			onLoaded = function(callback)
				onLoaded = callback
			end,
			onRemoving = none,
		},
		StudioService = { setRequirementProvider = none, push = none },
		TelemetryService = { note = none },
	})
	env.clock = function()
		return w.now
	end
	env.task.wait = coroutine.yield
	-- What the service does later, by hand: `seat` lets whoever walks in arrive.
	local later = {}
	env.task.delay = function(_, callback)
		table.insert(later, callback)
	end
	function w.seat()
		local list = later
		later = {}
		for _, callback in list do
			callback()
		end
	end
	local service = env.require("server/services/ClientService")
	service.init()
	onLoaded(PLAYER)
	local loop = coroutine.create(service.start)
	assert(coroutine.resume(loop))
	function w.tick(seconds)
		for _ = 1, seconds or 1 do
			w.now += 1
			assert(coroutine.resume(loop))
		end
	end
	function w.ask(name, ...)
		handlers[name](PLAYER, ...)
		return w.heard.ActionResult
	end
	-- Who waits, as the screen was told, by archetype.
	function w.waiting()
		local list = {}
		for _, entry in w.heard.ClientState[1].waiting do
			list[entry.archetypeId] = entry
		end
		return list
	end
	function w.activeIn(studioId)
		for _, entry in w.heard.ClientState[1].active do
			if entry.studioId == studioId then
				return entry
			end
		end
		return nil
	end
	w.service = service
	return w
end

-- Lets time pass until at least `n` ordinary clients wait.
local function fill(w, n)
	for _ = 1, 400 do
		if #w.heard.ClientState[1].waiting >= n then
			return
		end
		w.tick()
	end
	error("nobody comes")
end

return function(T)
	T.describe("ClientService", function()
		T.it("the server picks the studio: the highest client gets the best one", function()
			local w = world({ "garage_booth", "band_room" })
			fill(w, 2)
			local Assign = require("../src/shared/clients/Assign")
			local Bands = require("../src/shared/clients/Bands")
			local waiting = w.heard.ClientState[1].waiting
			local top = waiting[1]
			for _, entry in waiting do
				local pays = Assign.rank(Bands.directory[entry.archetypeId])
				top = if pays > Assign.rank(Bands.directory[top.archetypeId]) then entry else top
			end
			-- The others first; whatever studio the screen names, the best one stays free for `top`.
			for _, entry in waiting do
				if entry ~= top then
					local answer = w.ask("RequestAccept", entry.id, "band_room")
					T.eq(answer[2], true, tostring(answer[3]))
					T.truthy(w.activeIn("garage_booth"))
					T.eq(w.activeIn("band_room"), nil)
					break
				end
			end
			T.eq(w.ask("RequestAccept", top.id, "garage_booth")[2], true)
			T.eq(w.activeIn("band_room").id, top.id)
		end)

		T.it("a special band keeps the best studio, and for a while only", function()
			local w = world({ "band_room" })
			fill(w, 1)
			local first = w.heard.ClientState[1].waiting[1]
			T.eq(w.service.callBand(PLAYER, "epic") or w.service.callBand(PLAYER, "rare"), true)
			local band
			for _, entry in w.heard.ClientState[1].waiting do
				band = if entry.special then entry else band
			end
			T.eq(band.holds, true)
			local answer = w.ask("RequestAccept", first.id, "band_room")
			T.eq(answer[2], false)
			T.eq(answer[3], "KEPT")
			T.eq(w.activeIn("band_room"), nil)
			w.tick(bandConfig.holdSeconds + 1)
			for _, entry in w.heard.ClientState[1].waiting do
				T.eq(entry.holds, false, "the screen hears that the studio is free for others")
			end
			w.ask("RequestAccept", band.id, "band_room")
			T.eq(w.activeIn("band_room").id, band.id)
		end)

		T.it("who has played says over their own head what they paid, before they walk off", function()
			local w = world({ "garage_booth" })
			fill(w, 1)
			local id = w.heard.ClientState[1].waiting[1].id
			w.ask("RequestAccept", id, nil)
			w.service.wireNow(PLAYER)
			local before, had = w.data.cash, w.data.reputation
			T.eq(w.activeIn("garage_booth").id, id)
			w.seat()
			w.ask("RequestStartSession", "garage_booth")
			w.service.finishNow(PLAYER)
			w.tick()
			local paid
			for _, group in w.groups do
				paid = if group.paid then group.paid else paid
			end
			T.truthy(paid, "nobody paid")
			T.eq(paid.userId, PLAYER.UserId)
			T.eq(paid.cash, w.data.cash - before)
			T.eq(paid.reputation, w.data.reputation - had)
			T.eq(paid.remark, "room", "all wired, and nothing in the room to make it cosy")
			T.eq(paid.left, false)
			T.eq(w.heard.SessionResult, nil, "no message for the whole screen")
		end)

		T.it("a session nobody would hear has to be asked for twice (audit E4)", function()
			local w = world({ "garage_booth" })
			fill(w, 1)
			w.ask("RequestAccept", w.heard.ClientState[1].waiting[1].id, nil)
			w.seat()
			local answer = w.ask("RequestStartSession", "garage_booth")
			T.eq(answer[2], false)
			T.eq(answer[3], "SILENT")
			T.eq(w.activeIn("garage_booth").state, "seated")
			-- With a cable or two it is the player's own business.
			T.eq(w.ask("RequestStartSession", "garage_booth")[2], true, "nobody is stuck with a client")
			T.eq(w.activeIn("garage_booth").state, "playing")
			T.eq(w.groups[1].song.share, 0, "and nobody hears a note")
		end)

		T.it("everybody hears what they play, as good as it is wired at that moment", function()
			local w = world({ "garage_booth" })
			fill(w, 1)
			w.ask("RequestAccept", w.heard.ClientState[1].waiting[1].id, nil)
			w.seat()
			T.eq(w.groups[1].song, nil, "not before they play")
			w.service.wireNow(PLAYER)
			w.ask("RequestStartSession", "garage_booth")
			T.eq(w.groups[1].song.id, w.activeIn("garage_booth").archetypeId)
			T.eq(w.groups[1].song.share, 1)
			local cables = w.data.studios.garage_booth.connections
			w.data.studios.garage_booth.connections = {}
			w.tick(1)
			T.eq(w.groups[1].song.share, 0, "the cables were pulled out")
			w.data.studios.garage_booth.connections = cables
			w.tick(1)
			T.eq(w.groups[1].song.share, 1)
		end)

		T.it("the start can be asked for while they walk in, once it sounds right (D69)", function()
			local w = world({ "garage_booth" })
			fill(w, 1)
			w.ask("RequestAccept", w.heard.ClientState[1].waiting[1].id, nil)
			T.eq(w.ask("RequestStartSession", "garage_booth")[3], "NOT_HERE", "nothing is connected")
			T.eq(w.activeIn("garage_booth").eager, nil)
			w.service.wireNow(PLAYER)
			T.eq(w.ask("RequestStartSession", "garage_booth")[2], true)
			T.eq(w.activeIn("garage_booth").eager, true)
			T.eq(w.activeIn("garage_booth").state, "waiting")
			w.seat()
			T.eq(w.activeIn("garage_booth").state, "playing", "without another press")
			-- Not the very first one: that teaches how it goes.
			local new = world({ "garage_booth" })
			fill(new, 1)
			new.ask("RequestAccept", new.heard.ClientState[1].waiting[1].id, nil)
			new.service.wireNow(PLAYER)
			new.data.stats.sessions = 0
			T.eq(new.ask("RequestStartSession", "garage_booth")[3], "NOT_HERE")
		end)

		T.it("nonsense from a screen changes nothing", function()
			local w = world({ "garage_booth" })
			fill(w, 1)
			local id = w.heard.ClientState[1].waiting[1].id
			T.eq(w.ask("RequestAccept", 999, "garage_booth")[3], "GONE")
			w.heard.ActionResult = nil
			T.eq(w.ask("RequestAccept", "x", "garage_booth"), nil)
			T.eq(w.ask("RequestAccept", id, { "garage_booth" })[2], true, "the studio is only a wish")
		end)
	end)
end
