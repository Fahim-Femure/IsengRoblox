-- Several studios at once (M2 K2): one visit per studio, every visit paid once, and where a client goes.
local Assign = require("../src/shared/clients/Assign")
local Bands = require("../src/shared/clients/Bands")
local Fit = require("../src/shared/clients/Fit")
local Queue = require("../src/shared/clients/Queue")
local Session = require("../src/shared/clients/Session")
local Sessions = require("../src/shared/clients/Sessions")
local archetypes = require("../src/shared/config/archetypes")
local bandConfig = require("../src/shared/config/bands")
local economy = require("../src/shared/config/economy")

local function visit(id, studioId)
	return { session = Session.new(id, "solo_acoustic", studioId) }
end

local function playing(id, studioId, now, seconds)
	local entry = visit(id, studioId)
	Session.seat(entry.session)
	Session.start(entry.session, now, seconds)
	return entry
end

local SOLO = archetypes[1]
local SOLO_GEAR = { "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small", "power_strip_4" }

return function(T)
	T.describe("Sessions", function()
		T.it("one visit per studio, different studios at the same time", function()
			local list = Sessions.new()
			T.truthy(Sessions.open(list, visit(1, "garage_booth")))
			T.falsy(Sessions.open(list, visit(2, "garage_booth")), "the studio is taken")
			T.truthy(Sessions.open(list, visit(2, "practice_room")))
			T.eq(Sessions.count(list), 2)
			T.eq(list.garage_booth.session.clientId, 1, "the first visit is untouched")
		end)

		T.it("each finished visit comes back exactly once", function()
			local list = Sessions.new()
			Sessions.open(list, playing(1, "garage_booth", 0, 20))
			Sessions.open(list, playing(2, "practice_room", 5, 20))
			T.eq(#Sessions.finished(list, 19), 0)
			local first = Sessions.finished(list, 20)
			T.eq(#first, 1)
			T.eq(first[1].session.clientId, 1)
			T.eq(#Sessions.finished(list, 21), 0, "not again before it is closed")
			Sessions.close(list, "garage_booth")
			T.eq(#Sessions.finished(list, 60), 1, "the other one, however late the look")
			T.eq(#Sessions.finished(list, 90), 0)
		end)

		T.it("a closed studio takes the next client", function()
			local list = Sessions.new()
			Sessions.open(list, visit(1, "garage_booth"))
			T.eq(Sessions.close(list, "garage_booth").session.clientId, 1)
			T.eq(Sessions.close(list, "garage_booth"), nil)
			T.truthy(Sessions.open(list, visit(2, "garage_booth")))
		end)

		T.it("isPlaying looks at every studio", function()
			local list = Sessions.new()
			T.falsy(Sessions.isPlaying(list))
			Sessions.open(list, visit(1, "garage_booth"))
			T.falsy(Sessions.isPlaying(list), "walking in is not playing")
			Sessions.open(list, playing(2, "practice_room", 0, 20))
			T.truthy(Sessions.isPlaying(list))
		end)
	end)

	-- The higher the client, the better the studio (D55).
	T.describe("Assign.plan", function()
		local byId = Bands.directory
		local EVERYTHING = {}
		for _, defId in
			{
				"drum_kit",
				"mic_dynamic",
				"mic_dynamic",
				"mic_dynamic",
				"keyboard",
				"bass",
				"guitar_basic",
				"guitar_basic",
				"guitar_acoustic",
				"amp_basic",
				"amp_basic",
				"mixer_16ch",
				"speaker_small",
				"power_strip_6",
				"power_strip_6",
			}
		do
			table.insert(EVERYTHING, defId)
		end
		local function room(id, defIds, busy)
			return { id = id, defIds = defIds or EVERYTHING, busy = busy == true }
		end
		-- "id>studio" for everybody, with the verdict if it is not OK.
		local function plan(line, rooms, current)
			local words = {}
			local places = Assign.plan(line, rooms, byId, current)
			for _, w in line do
				local place = places[w.id]
				local verdict = if place.verdict == "OK" then "" else " " .. place.verdict
				table.insert(words, w.id .. ">" .. tostring(place.studioId) .. verdict)
			end
			return table.concat(words, ", ")
		end
		local function guest(id, archetypeId, holds)
			return { id = id, archetypeId = archetypeId, special = holds ~= nil, holds = holds }
		end
		local band = Bands.list[1].id
		for _, archetype in Bands.list do -- one that plays with what is in EVERYTHING
			if Fit.check(EVERYTHING, archetype) == "OK" and Bands.gradeOf(archetype.id).id == "epic" then
				band = archetype.id
			end
		end

		T.it("the test rooms are fit for everybody in it", function()
			for _, id in { "solo_acoustic", "garage_duo", "punk_trio", "cover_band", band } do
				T.eq(Fit.check(EVERYTHING, byId[id]), "OK", id)
			end
		end)

		T.it("who ranks higher gets the better studio, whoever came first", function()
			local rooms = { room("garage_booth"), room("practice_room"), room("band_room") }
			local line = { guest(1, "solo_acoustic"), guest(2, "cover_band"), guest(3, "garage_duo") }
			T.eq(plan(line, rooms), "1>garage_booth, 2>band_room, 3>practice_room")
			T.eq(plan(line, rooms, "band_room"), "1>garage_booth, 2>band_room, 3>practice_room")
		end)

		T.it("a special band goes before everybody, and its studio is kept", function()
			local rooms = { room("garage_booth"), room("band_room") }
			local line = { guest(1, "cover_band"), guest(2, "punk_trio"), guest(3, band, true) }
			T.eq(plan(line, rooms), "1>garage_booth, 2>garage_booth, 3>band_room")
			T.eq(plan(line, { room("band_room") }), "1>band_room BUSY, 2>band_room BUSY, 3>band_room")
		end)

		T.it("it waits for the best studio while somebody is still in it, but not forever", function()
			local rooms = { room("garage_booth"), room("band_room", nil, true) }
			T.eq(
				plan({ guest(1, band, true), guest(2, "solo_acoustic") }, rooms),
				"1>band_room BUSY, 2>garage_booth"
			)
			T.eq(plan({ guest(1, band, false) }, rooms), "1>garage_booth")
			T.eq(Assign.holds(true, 100, 100 + bandConfig.holdSeconds - 1), true)
			T.eq(Assign.holds(true, 100, 100 + bandConfig.holdSeconds), false)
			T.eq(Assign.holds(nil, 100, 100), false, "nobody else")
		end)

		T.it("the player may let anybody in, who then leaves the best studio to the others", function()
			local rooms = { room("garage_booth"), room("practice_room") }
			local line = { guest(1, "cover_band"), guest(2, "punk_trio"), guest(3, "solo_acoustic") }
			T.eq(plan(line, rooms), "1>practice_room, 2>garage_booth, 3>garage_booth")
		end)

		T.it("a better studio without the gear is named, not given", function()
			local rooms = { room("garage_booth"), room("band_room", SOLO_GEAR) }
			T.eq(plan({ guest(1, "cover_band") }, rooms), "1>garage_booth")
			T.eq(Assign.better(rooms, byId.cover_band, "garage_booth"), "band_room")
			T.eq(Assign.better(rooms, byId.solo_acoustic, "garage_booth"), nil, "it is fit for them")
			T.eq(plan({ guest(1, "cover_band") }, { room("band_room", SOLO_GEAR) }), "1>band_room UNFIT")
		end)

		T.it("the receptionist lets in who is here, and leaves the bands to the player", function()
			local rooms = { room("garage_booth"), room("band_room") }
			local line = { guest(1, "solo_acoustic"), guest(2, "cover_band") }
			local w, studioId = Assign.best(line, rooms, byId)
			T.eq(w.id .. studioId, "2band_room")
			w, studioId = Assign.best(line, rooms, byId, function(one)
				return one.id == 1
			end)
			T.eq(w.id .. studioId, "1garage_booth", "the better one is for who is still on the way")
			w, studioId = Assign.best({ guest(1, "solo_acoustic"), guest(2, band, true) }, rooms, byId)
			T.eq(w.id .. studioId, "1garage_booth")
		end)
	end)

	T.describe("Assign", function()
		local function room(id, defIds, busy)
			return { id = id, defIds = defIds, busy = busy == true }
		end
		local function choose(rooms, current)
			local id, verdict = Assign.choose(rooms, SOLO, current)
			return tostring(id) .. " " .. verdict
		end

		T.it("the studio the player looks at goes first, then the order of the plot", function()
			local rooms = { room("a", SOLO_GEAR), room("b", SOLO_GEAR) }
			T.eq(choose(rooms, "b"), "b OK")
			T.eq(choose(rooms, "a"), "a OK")
			T.eq(choose(rooms, nil), "a OK")
		end)

		T.it("a taken studio is passed over", function()
			local rooms = { room("a", SOLO_GEAR, true), room("b", SOLO_GEAR) }
			T.eq(choose(rooms, "a"), "b OK")
		end)

		T.it("a studio without the gear is passed over", function()
			local rooms = { room("a", { "mic_dynamic" }), room("b", SOLO_GEAR) }
			T.eq(choose(rooms, "a"), "b OK")
		end)

		T.it("says busy only if waiting would help", function()
			T.eq(choose({ room("a", SOLO_GEAR, true), room("b", {}) }, "b"), "a BUSY")
			T.eq(choose({ room("a", {}, true), room("b", {}) }, nil), "b UNFIT")
			T.eq(choose({}, nil), "nil UNFIT")
		end)
	end)

	T.describe("Queue and what the player can serve", function()
		local CONFIG = { maxSize = 3, firstArrivalSeconds = 0, arrivalSeconds = 1, patienceSeconds = 1e9 }
		local ONLY_SOLO = { solo_acoustic = true }

		local function solos(q)
			local n = 0
			for _, w in q.waiting do
				n += if w.archetypeId == "solo_acoustic" then 1 else 0
			end
			return n
		end

		T.it("a full line always has somebody to serve", function()
			for seed = 1, 200 do
				local q = Queue.new(CONFIG, 0, seed)
				Queue.tick(q, 10, 100, archetypes, { servable = ONLY_SOLO })
				T.eq(#q.waiting, 3)
				T.truthy(solos(q) >= 1, "seed " .. seed)
			end
		end)

		T.it("the others still come, so the player sees what to buy for", function()
			local others = 0
			for seed = 1, 200 do
				local q = Queue.new(CONFIG, 0, seed)
				Queue.tick(q, 10, 100, archetypes, { servable = ONLY_SOLO })
				others += 3 - solos(q)
			end
			T.truthy(others > 200, "only " .. others .. " of 600")
		end)

		T.it("without any gear everyone may come", function()
			local q = Queue.new(CONFIG, 0, 4)
			Queue.tick(q, 10, 100, archetypes, { servable = {} })
			T.eq(#q.waiting, 3)
		end)
	end)

	T.describe("Queue with more studios", function()
		T.it("clients come faster with every studio, down to a limit", function()
			local config = economy.queue
			T.eq(Queue.gap(config, 1), config.arrivalSeconds)
			T.near(Queue.gap(config, 2), config.arrivalSeconds / 2, 1e-9)
			T.eq(Queue.gap(config, 50), config.minArrivalSeconds)
			T.eq(Queue.gap(config, 0), config.arrivalSeconds, "a plot without studios counts as one")
		end)

		T.it("the gap decides when the next one comes", function()
			local q = Queue.new(
				{ maxSize = 3, firstArrivalSeconds = 0, arrivalSeconds = 25, patienceSeconds = 120 },
				0,
				5
			)
			T.eq(#Queue.tick(q, 0, 0, archetypes, { gap = 10 }).arrived, 1)
			T.eq(#Queue.tick(q, 9, 0, archetypes, { gap = 10 }).arrived, 0)
			T.eq(#Queue.tick(q, 10, 0, archetypes, { gap = 10 }).arrived, 1)
			T.eq(#Queue.tick(q, 20, 0, archetypes, { gap = 25 }).arrived, 1, "planned with the old gap")
			Queue.take(q, 1)
			T.eq(#Queue.tick(q, 44, 0, archetypes, { gap = 25 }).arrived, 0)
			T.eq(#Queue.tick(q, 45, 0, archetypes, { gap = 25 }).arrived, 1)
		end)
	end)
end
