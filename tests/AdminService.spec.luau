-- The real AdminService on the real save service: who gets through, and what is left in the save afterwards.
local Actions = require("../src/shared/game/Actions")
local Admin = require("../src/shared/admin/Admin")
local Money = require("../src/shared/economy/Money")
local Robux = require("../src/shared/robux/Robux")
local SaveWorld = require("./lib/SaveWorld")
local config = require("../src/shared/config/admin")
local robuxConfig = require("../src/shared/config/robux")

local OWNER, GUEST = 7, 8 -- SaveWorld's game belongs to 7

-- A server with the service. `ask` is what a player's screen sends; `log` what everybody else was told.
local function start(world)
	local server = world.server("a")
	local ctx = Actions.context()
	local log, lent = { answers = {}, rebuilt = 0, states = {} }, {}
	local heard, pushing = nil, nil
	local economy = {
		context = function()
			return ctx
		end,
		onPushing = function(callback)
			pushing = callback
		end,
	}
	function economy.push(player)
		local data = server.SaveService.get(player)
		log.states[player.UserId] = pushing(player, data) or {}
	end
	local clients = {
		isLineFull = function()
			return false
		end,
		hurry = function() end,
		sendAllHome = function() end,
		callBand = function()
			return true
		end,
		finishNow = function()
			return 0
		end,
		wireNow = function()
			return 0
		end,
	}
	server.service("AdminService", {
		Actions = Actions,
		Admin = Admin,
		Money = Money,
		Robux = Robux,
		admin = config,
		robux = robuxConfig,
		Guard = {
			id = function(value)
				return if type(value) == "string" then value else nil
			end,
			int = function(value, low, high)
				local ok = type(value) == "number"
					and value == math.floor(value)
					and value >= low
					and value <= high
				return if ok then value else nil
			end,
		},
		RateLimit = {
			allow = function()
				return true
			end,
		},
		Net = {
			remote = function()
				return {
					OnServerEvent = {
						Connect = function(_, callback)
							heard = callback
						end,
					},
					FireClient = function(_, player, action, ok, err, name)
						table.insert(log.answers, { player.UserId, action, ok, err, name })
					end,
				}
			end,
		},
		CityService = {
			move = function(player, cityId)
				return if Actions.move(server.SaveService.get(player), ctx, cityId)
					then nil
					else "NOT_READY_TO_MOVE"
			end,
		},
		ClientService = clients,
		EconomyService = economy,
		PassService = {
			lend = function(player, key, on)
				lent[player.UserId .. key] = on
			end,
			isLent = function(player, key)
				return lent[player.UserId .. key] == true
			end,
		},
		PlotService = {
			hasPlot = function()
				return true
			end,
			rebuild = function()
				log.rebuilt += 1
			end,
		},
		SaveService = server.SaveService,
	}, {})
	local function ask(player, command, value)
		heard(player, command, value)
		return log.answers[#log.answers]
	end
	return server, ask, log, economy
end

return function(T)
	T.describe("AdminService", function()
		T.it("does nothing for anybody but the owner, and does not answer", function()
			local world = SaveWorld.new()
			local server, ask, log = start(world)
			local guest = server.join(GUEST)
			local data = server.load(guest, 20)
			for _, command in { "cash", "unlimited", "rooms", "reset", "city", "furnish", "collect", "pass" } do
				ask(guest, command, 100)
				ask(guest, command, "yes")
			end
			T.eq(#log.answers, 0)
			T.eq(data.cash, 0)
			T.eq(data.studios.practice_room, nil)
			T.eq(server.kicked[GUEST], nil)
		end)

		T.it("unlimited Cash stays full, and the old wallet comes back", function()
			local world = SaveWorld.new()
			local server, ask, log, economy = start(world)
			local owner = server.join(OWNER)
			local data = server.load(owner, 20)
			data.cash = 321
			T.truthy(ask(owner, "unlimited")[3])
			T.eq(data.cash, Money.MOST)
			T.truthy(log.states[OWNER].admin.unlimited)
			data.cash -= 90000
			economy.push(owner)
			T.eq(data.cash, Money.MOST)
			ask(owner, "cash", 1000)
			ask(owner, "unlimited")
			T.eq(data.cash, 1321, "what was added is kept")
			T.falsy(log.states[OWNER].admin.unlimited)
		end)

		T.it("a save never keeps the unlimited wallet when they leave", function()
			local world = SaveWorld.new()
			local server, ask = start(world)
			local owner = server.join(OWNER)
			local data = server.load(owner, 20)
			data.cash = 50
			ask(owner, "unlimited")
			server.leave(owner)
			T.truthy(SaveWorld.waitFor(function()
				local saved = world.data(OWNER)
				return saved ~= nil and saved.cash == 50
			end, 60))
		end)

		T.it("amounts that are none are refused", function()
			local world = SaveWorld.new()
			local server, ask = start(world)
			local owner = server.join(OWNER)
			local data = server.load(owner, 20)
			for _, bad in { -5, 0, 0 / 0, math.huge, 1.5, "9", {} } do
				T.eq(ask(owner, "cash", bad)[3], false)
				T.eq(ask(owner, "reputation", bad)[3], false)
			end
			T.eq(data.cash, 0)
			T.eq(data.reputation, 0)
			ask(owner, "nonsense")
			ask(owner, nil)
			ask(owner, "pass", "nonsense")
			T.eq(data.cash, 0)
		end)

		T.it("moves to a chosen city and passes are lent and taken back", function()
			local world = SaveWorld.new()
			local server, ask, log = start(world)
			local owner = server.join(OWNER)
			local data = server.load(owner, 20)
			T.truthy(ask(owner, "city", "electronic")[3])
			T.eq(data.city.id, "electronic")
			T.eq(ask(owner, "city", "electronic")[3], false)
			ask(owner, "pass", "vip")
			T.truthy(log.states[OWNER].admin.passes.vip)
			ask(owner, "pass", "vip")
			T.falsy(log.states[OWNER].admin.passes.vip)
		end)

		T.it("a reset needs the word, empties the save and asks them to join again", function()
			local world = SaveWorld.new()
			local server, ask = start(world)
			local owner = server.join(OWNER)
			local data = server.load(owner, 20)
			ask(owner, "rooms")
			data.receipts = { "paid" }
			ask(owner, "reset")
			T.eq(server.kicked[OWNER], nil)
			ask(owner, "reset", "yes")
			T.truthy(server.kicked[OWNER])
			T.truthy(SaveWorld.waitFor(function()
				local saved = world.data(OWNER)
				return saved ~= nil and saved.studios.practice_room == nil and saved.receipts[1] == "paid"
			end, 60))
		end)
	end)
end
