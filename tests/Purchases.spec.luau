-- The real PurchaseService and PassService, on the real save service (tests/lib/SaveWorld), with a Roblox that
-- sells, forgets, asks twice and fails.
local task = require("@lune/task")

local Actions = require("../src/shared/game/Actions")
local Receipts = require("../src/shared/robux/Receipts")
local Robux = require("../src/shared/robux/Robux")
local SaveWorld = require("./lib/SaveWorld")
local config = require("../src/shared/config/robux")

local USER = 7
local SMALL, BOOST, RUSH, VIP = 2001, 2004, 2005, 1004

-- Gives everything an id while `fn` runs: passes 1001 .., products 2001 ..
local function withIds(fn)
	local before = {}
	for i, list in { config.passes, config.products } do
		for n, entry in list do
			before[entry] = entry.id
			entry.id = i * 1000 + n
		end
	end
	local ok, err = pcall(fn)
	for entry, id in before do
		entry.id = id
	end
	assert(ok, err)
end

local function market()
	local finished = {}
	return {
		owns = {}, -- pass id -> true
		fails = false,
		asked = 0,
		UserOwnsGamePassAsync = function(self, _, passId)
			self.asked += 1
			task.wait()
			if self.fails then
				error("HTTP 429")
			end
			return self.owns[passId] == true
		end,
		PromptGamePassPurchaseFinished = {
			Connect = function(_, callback)
				table.insert(finished, callback)
			end,
			Fire = function(_, ...)
				for _, callback in finished do
					task.spawn(callback, ...)
				end
			end,
		},
	}
end

-- A server with the two services, and a list of what they told everybody else.
local function shop(world, jobId, roblox)
	local server = world.server(jobId)
	local log = { count = {} }
	local function note(name)
		return function(...)
			log.count[name] = (log.count[name] or 0) + 1
			log[name] = { ... }
		end
	end
	local passes = server.service(
		"PassService",
		{ Robux = Robux, robux = config, SaveService = server.SaveService },
		{
			MarketplaceService = roblox,
		}
	)
	server.service("PurchaseService", {
		Actions = Actions,
		Receipts = Receipts,
		Robux = Robux,
		SaveService = server.SaveService,
		PassService = passes,
		Net = {
			remote = function(name)
				return {
					FireClient = function(_, _, ...)
						note(name)(...)
						log.said = (log.said or "") .. table.concat({ ... }, ":", 4, 4) .. " "
					end,
				}
			end,
		},
		VipTag = { show = note("tag") },
		ClientService = { hurry = note("hurry") },
		EconomyService = { logCash = note("cash"), push = note("push") },
		PlotService = {
			hasPlot = function()
				return true
			end,
			rebuild = note("rebuild"),
		},
		TelemetryService = { note = note("telemetry") },
	}, {})
	return server, log, passes
end

local function receipt(purchaseId, productId, userId)
	return { PlayerId = userId or USER, ProductId = productId, PurchaseId = purchaseId, CurrencySpent = 49 }
end

return function(T)
	T.describe("Buying a product", function()
		T.it("brings the Cash once, tells the player, and is saved before Roblox hears of it", function()
			withIds(function()
				local world, roblox = SaveWorld.new(), market()
				local server, log = shop(world, "a", roblox)
				local player = server.join(USER)
				server.load(player, 30)
				local cash = Robux.productOf(SMALL).cash
				T.eq(roblox.ProcessReceipt(receipt("A", SMALL)), "granted")
				T.eq(world.data(USER).cash, cash)
				task.wait()
				T.eq(log.cash[2], false, "earned, not spent")
				T.eq(log.cash[3], cash)
				T.eq(log.said, "cash_small ")
				T.eq(roblox.ProcessReceipt(receipt("A", SMALL)), "granted")
				task.wait()
				T.eq(server.SaveService.get(player).cash, cash)
				T.eq(log.said, "cash_small ", "said once")
			end)
		end)

		T.it("before the player's data is there, it waits for it", function()
			withIds(function()
				local world, roblox = SaveWorld.new(), market()
				local server = shop(world, "a", roblox)
				world.down = true
				server.join(USER)
				local answer = nil
				task.spawn(function()
					answer = roblox.ProcessReceipt(receipt("B", SMALL))
				end)
				SaveWorld.wait(20)
				T.eq(answer, nil)
				world.down = false
				T.truthy(SaveWorld.waitFor(function()
					return answer ~= nil
				end, 90))
				T.eq(answer, "granted")
				T.eq(world.data(USER).cash, Robux.productOf(SMALL).cash)
			end)
		end)

		T.it("nobody here, nobody left, or nothing of ours: Roblox shall ask again", function()
			withIds(function()
				local world, roblox = SaveWorld.new(), market()
				local server, log = shop(world, "a", roblox)
				T.eq(roblox.ProcessReceipt(receipt("C", SMALL, 99)), "later")
				world.down = true
				local player = server.join(USER)
				local answer = nil
				task.spawn(function()
					answer = roblox.ProcessReceipt(receipt("C", SMALL))
				end)
				SaveWorld.wait(5)
				server.leave(player)
				T.truthy(SaveWorld.waitFor(function()
					return answer == "later"
				end, 30))
				world.down = false
				local again = server.join(USER)
				server.load(again, 90)
				T.eq(roblox.ProcessReceipt(receipt("D", 555)), "later")
				T.eq(server.SaveService.get(again).cash, 0)
				T.eq(log.cash, nil)
			end)
		end)

		T.it("a boost runs down while the player plays, and says when it is over", function()
			withIds(function()
				local world, roblox = SaveWorld.new(), market()
				local server, log = shop(world, "a", roblox)
				local player = server.join(USER)
				local data = server.load(player, 30)
				T.eq(roblox.ProcessReceipt(receipt("E", RUSH)), "granted")
				T.eq(roblox.ProcessReceipt(receipt("F", BOOST)), "granted")
				task.wait()
				T.eq(log.count.hurry, 1, "only the rush brings a client at once")
				T.eq(log.cash, nil)
				data.boosts.rush = 5
				local before = data.boosts.boost
				T.truthy(SaveWorld.waitFor(function()
					return data.boosts.rush == nil
				end, 60))
				T.truthy(data.boosts.boost < before)
				T.truthy(
					string.find(log.said, "rush rush", 1, true)
						or string.find(log.said, "boost rush", 1, true)
				)
			end)
		end)
	end)

	T.describe("Passes", function()
		T.it("count from joining, and stop counting when they end", function()
			withIds(function()
				local world, roblox = SaveWorld.new(), market()
				roblox.owns[VIP] = true
				local server, log, passes = shop(world, "a", roblox)
				local player = server.join(USER)
				T.eq(next(passes.perksOf(player)), nil, "nothing before it is known")
				server.load(player, 30)
				T.truthy(SaveWorld.waitFor(function()
					return passes.perksOf(player).vip == true
				end, 10))
				T.eq(log.tag[2], true)
				T.eq(log.count.rebuild, 1)
				T.eq(log.said, nil, "no thanks for a pass from last year")
				roblox.owns[VIP] = nil -- a free trial ends
				T.truthy(SaveWorld.waitFor(function()
					return passes.perksOf(player).vip == nil
				end, 60))
				T.eq(log.tag[2], false)
				T.falsy(
					string.find(require("@lune/serde").encode("json", world.data(USER) or {}), "vip", 1, true)
				)
			end)
		end)

		T.it("bought while playing: at once, with thanks", function()
			withIds(function()
				local world, roblox = SaveWorld.new(), market()
				local server, log, passes = shop(world, "a", roblox)
				local player = server.join(USER)
				server.load(player, 30)
				SaveWorld.wait(5)
				roblox.PromptGamePassPurchaseFinished:Fire(player, VIP, false)
				SaveWorld.wait(3)
				T.eq(passes.perksOf(player).vip, nil, "closed without buying")
				roblox.PromptGamePassPurchaseFinished:Fire(player, VIP, true)
				SaveWorld.wait(3)
				T.eq(passes.perksOf(player).vip, nil, "the player's word is not enough: Roblox is asked")
				roblox.owns[VIP] = true
				roblox.PromptGamePassPurchaseFinished:Fire(player, VIP, true)
				T.truthy(SaveWorld.waitFor(function()
					return passes.perksOf(player).vip == true
				end, 5))
				T.eq(log.said, "vip ")
			end)
		end)

		T.it("Roblox does not answer: what was known stays, and nobody else gets anything", function()
			withIds(function()
				local world, roblox = SaveWorld.new(), market()
				roblox.owns[VIP] = true
				local server, _, passes = shop(world, "a", roblox)
				local player = server.join(USER)
				server.load(player, 30)
				SaveWorld.wait(10)
				roblox.fails = true
				local asked = roblox.asked
				SaveWorld.wait(70)
				T.truthy(roblox.asked > asked, "still asking")
				T.eq(passes.perksOf(player).vip, true)
				T.eq(passes.perksOf(player).cash2x, nil)
				server.leave(player)
				T.eq(next(passes.perksOf(player)), nil)
			end)
		end)

		T.it("without ids Roblox is never asked, and nothing is for sale", function()
			local world, roblox = SaveWorld.new(), market()
			local server = shop(world, "a", roblox)
			server.load(server.join(USER), 30)
			SaveWorld.wait(70)
			if not Robux.isOpen() then
				T.eq(roblox.asked, 0)
			end
			T.eq(roblox.ProcessReceipt(receipt("Z", 0)), "later")
		end)
	end)
end
