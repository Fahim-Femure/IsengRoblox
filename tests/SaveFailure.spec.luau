-- Saving when Roblox's DataStore fails, and two servers wanting the same player (PLAN_M1 5).
local task = require("@lune/task")

local Actions = require("../src/shared/game/Actions")
local Receipts = require("../src/shared/robux/Receipts")
local Robux = require("../src/shared/robux/Robux")
local SaveWorld = require("./lib/SaveWorld")

local USER = 7

return function(T)
	T.describe("Saving", function()
		T.it("a player's data comes back after leaving", function()
			local world = SaveWorld.new()
			local server = world.server("a")
			local player = server.join(USER)
			server.load(player, 30).cash = 321
			server.leave(player)
			T.truthy(SaveWorld.waitFor(function()
				return world.data(USER).cash == 321
			end, 30))
			T.eq(server.load(server.join(USER), 30).cash, 321)
		end)

		T.it("leaving during an outage still saves once it is over", function()
			local world = SaveWorld.new()
			local server = world.server("a")
			local player = server.join(USER)
			server.load(player, 30).cash = 321
			world.down = true
			server.leave(player)
			SaveWorld.wait(20)
			T.eq(world.data(USER).cash, 0, "nothing saved while it is down")
			world.down = false
			T.truthy(SaveWorld.waitFor(function()
				return world.data(USER).cash == 321
			end, 60))
		end)

		T.it("rejoining the same server after an outage does not lose the last visit", function()
			local world = SaveWorld.new()
			local server = world.server("a")
			local player = server.join(USER)
			server.load(player, 30).cash = 321
			world.down = true
			server.leave(player)
			SaveWorld.wait(50) -- long enough that the last save now waits between two attempts
			world.down = false
			local again = server.join(USER)
			T.eq(server.load(again, 120).cash, 321)
			SaveWorld.wait(30)
			T.eq(world.data(USER).cash, 321)
		end)

		T.it("rejoining during the outage waits, says so, and loads the last visit", function()
			local world = SaveWorld.new()
			local server = world.server("a")
			local player = server.join(USER)
			server.load(player, 30).cash = 321
			world.down = true
			server.leave(player)
			local again = server.join(USER)
			T.eq(server.load(again, 40), nil, "no data while it is down")
			T.eq(string.sub(server.noticesOf(USER), 1, 9), "LOAD_SLOW")
			world.down = false
			T.eq(server.load(again, 120).cash, 321)
			T.eq(string.sub(server.noticesOf(USER), -7), "LOAD_OK")
			T.eq(server.kicked[USER], nil)
		end)

		T.it("a failed save during play is retried and the player is told", function()
			local world = SaveWorld.new()
			local server = world.server("a")
			local player = server.join(USER)
			local data = server.load(player, 30)
			world.down = true
			data.cash = 321
			server.autoSave(player)
			SaveWorld.wait(100) -- several failed attempts
			T.eq(string.sub(server.noticesOf(USER), 1, 23), "SAVE_FAILED,SAVE_FAILED", "at every attempt")
			T.eq(server.SaveService.get(player).cash, 321, "play goes on from memory")
			world.down = false
			T.truthy(SaveWorld.waitFor(function()
				return world.data(USER).cash == 321
			end, 60))
			SaveWorld.wait(60)
			T.eq(string.sub(server.noticesOf(USER), -19), "SAVE_FAILED,SAVE_OK", "and once when it works")
		end)

		T.it("one short hiccup while loading is not worth a message", function()
			local world = SaveWorld.new()
			world.failNext = 1
			local server = world.server("a")
			T.eq(server.load(server.join(USER), 60).cash, 0)
			T.eq(server.noticesOf(USER), "")
		end)

		T.it("a second server takes over with the newest data", function()
			local world = SaveWorld.new()
			local a, b = world.server("a"), world.server("b")
			local onA = a.join(USER)
			a.load(onA, 30).cash = 321
			local onB = b.join(USER)
			T.eq(b.load(onB, 90).cash, 321)
			T.eq(a.SaveService.get(onA), nil, "the first server let go")
			T.truthy(a.kicked[USER])
		end)

		-- Purchases for Robux on the real save service (tests/Robux has the rules).
		local function buy(server, player, purchaseId)
			local service = server.SaveService
			return Receipts.process(purchaseId, "cash_small", {
				data = function()
					return service.get(player)
				end,
				saved = function()
					return service.lastSaved(player)
				end,
				save = function()
					service.saveAsync(player)
				end,
				grant = Actions.grantProduct,
			})
		end
		local PACK = Robux.get("cash_small").cash

		T.it("a purchase is done once it is in the data store, however long that takes", function()
			local world = SaveWorld.new()
			local server = world.server("a")
			local player = server.join(USER)
			server.load(player, 30)
			world.down = true
			local result = nil
			task.spawn(function()
				result = buy(server, player, "P-1")
			end)
			SaveWorld.wait(40)
			T.eq(result, nil, "not done while nothing can be saved")
			T.eq(server.SaveService.get(player).cash, PACK, "but the player has it")
			world.down = false
			T.truthy(SaveWorld.waitFor(function()
				return result == true
			end, 90))
			T.eq(world.data(USER).cash, PACK)
			T.eq(buy(server, player, "P-1"), true, "asked again")
			T.eq(server.SaveService.get(player).cash, PACK)
		end)

		T.it("a purchase on one server is known on the next", function()
			local world = SaveWorld.new()
			local a, b = world.server("a"), world.server("b")
			local player = a.join(USER)
			a.load(player, 30)
			T.eq(buy(a, player, "P-2"), true)
			a.leave(player)
			local again = b.join(USER)
			b.load(again, 60)
			T.eq(buy(b, again, "P-2"), true)
			T.eq(b.SaveService.get(again).cash, PACK)
			T.eq(buy(b, again, "P-3"), true)
			T.eq(b.SaveService.get(again).cash, 2 * PACK)
		end)
	end)
end
