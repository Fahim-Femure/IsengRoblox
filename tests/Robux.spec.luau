-- What Robux buys (M3 wave D, GDD 8): passes, products, and receipts that are paid out exactly once.
local fs = require("@lune/fs")
local task = require("@lune/task")

local Actions = require("../src/shared/game/Actions")
local City = require("../src/shared/city/City")
local Queue = require("../src/shared/clients/Queue")
local Receipts = require("../src/shared/robux/Receipts")
local Robux = require("../src/shared/robux/Robux")
local Schema = require("../src/shared/save/Schema")
local Starter = require("./lib/Starter")
local archetypes = require("../src/shared/config/archetypes")
local bands = require("../src/shared/config/bands")
local config = require("../src/shared/config/robux")
local economy = require("../src/shared/config/economy")
local plot = require("../src/shared/config/plot")

local ctx = Actions.context()

local solo
for _, a in archetypes do
	if a.id == "solo_acoustic" then
		solo = a
	end
end

local PERFECT = {
	signalScore = 100,
	items = { { defId = "mic_dynamic", weight = 1, path = { complete = true, score = 100 } } },
}

-- Runs `fn` with these ids in the config, and puts back what was there.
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

local function product(key)
	for _, p in config.products do
		if p.key == key then
			return p
		end
	end
	error("no product " .. key)
end

local ALL = { cash2x = true, autopatch = true, slot = true, vip = true }

-- A save that a data store keeps, as ProfileStore does: `broken` saves fail, `left` = the session is over.
local function profile(data)
	local p = { live = data, stored = nil, saves = 0, broken = 0, left = false }
	p.ports = {
		data = function()
			return if p.left then nil else p.live
		end,
		saved = function()
			return p.stored
		end,
		save = function()
			p.saves += 1
			task.wait()
			if p.broken > 0 then
				p.broken -= 1
			else
				p.stored = Schema.migrate(p.live)
			end
		end,
		grant = function(d, key)
			p.granted = (p.granted or 0) + 1
			return Actions.grantProduct(d, key)
		end,
	}
	return p
end

return function(T)
	T.describe("The Robux shop", function()
		T.it("sells what the plan says, each with a name and words", function()
			local keys = {}
			for _, list in { config.passes, config.products } do
				for _, entry in list do
					T.falsy(keys[entry.key], "twice: " .. entry.key)
					keys[entry.key] = true
					T.truthy(#entry.name > 0 and #entry.name <= 24, entry.key)
					T.truthy(#entry.about > 10 and #entry.about <= 90, entry.key)
					T.eq(typeof(entry.id), "number")
				end
			end
			T.eq(#config.passes, 4)
			T.eq(#config.products, 11, "five, and six Encore cases")
			for key in ALL do
				T.truthy(keys[key], key)
			end
		end)

		T.it("is closed without ids, and shows only what has one", function()
			local first = config.products[1]
			local ids = {}
			for _, list in { config.passes, config.products } do
				for _, entry in list do
					ids[entry] = entry.id
					entry.id = 0
				end
			end
			T.falsy(Robux.isOpen())
			T.eq(Robux.productOf(0), nil, "0 is no product")
			T.eq(Robux.passOf(0), nil)
			T.eq(Robux.packFor(1), nil)
			first.id = 77
			T.truthy(Robux.isOpen())
			T.eq(#Robux.onSale(config.products), 1)
			T.eq(#Robux.onSale(config.passes), 0)
			T.eq(Robux.productOf(77), first)
			for entry, id in ids do
				entry.id = id
			end
		end)

		T.it("offers the smallest pack that is enough", function()
			withIds(function()
				local small, medium, large =
					product("cash_small"), product("cash_medium"), product("cash_large")
				T.truthy(small.cash < medium.cash and medium.cash < large.cash)
				T.eq(Robux.packFor(1), small)
				T.eq(Robux.packFor(small.cash), small)
				T.eq(Robux.packFor(small.cash + 1), medium)
				T.eq(Robux.packFor(1e9), large, "the largest, if none is")
			end)
		end)
	end)

	T.describe("What they do", function()
		T.it("double Cash and the booster add up, on the client's pay only", function()
			local function pay(perks, boosts)
				local data = Starter.furnished(ctx)
				data.boosts = boosts
				local r = Actions.settle(data, ctx, solo, PERFECT, 10, perks)
				return r.pay, data, r
			end
			local usual, plain = pay({}, {})
			T.eq(pay({ cash2x = true }, {}), usual * 2)
			T.near(pay({}, { boost = 60 }), usual * 1.5, 1)
			T.near(pay({ cash2x = true }, { boost = 60 }), usual * 2.5, 1)
			T.eq(pay({ autopatch = true, slot = true, vip = true }, { rush = 60 }), usual)
			local all, rich, r = pay(ALL, { boost = 60, rush = 60 })
			T.eq(rich.cash - plain.cash, all - usual)
			T.eq(rich.reputation, plain.reputation, "no reputation for Robux")
			T.eq(rich.city.revenue, plain.city.revenue, "and no Brand Equity")
			T.eq(rich.city.revenue, usual)
			T.eq(rich.stats.revenue, all)
			T.eq(r.pay, all)
		end)

		T.it("Cash packs grow with the player, and bring nothing towards the next city", function()
			for _, key in { "cash_small", "cash_medium", "cash_large" } do
				local data = Schema.template()
				T.truthy(Actions.grantProduct(data, key))
				T.eq(data.cash, product(key).cash, "for a new player")
				T.eq(data.city.revenue + data.stats.revenue + data.reputation, 0)
				Starter.open(data, "band_room")
				local said, before = Actions.packCash(data, key), data.cash
				T.truthy(said > product(key).cash)
				Actions.grantProduct(data, key)
				T.eq(data.cash, before + said, "exactly what the shop said")
			end
			local data = Schema.template()
			T.falsy(Actions.grantProduct(data, "nothing"))
			T.falsy(Actions.grantProduct(data, "cash2x"), "a pass is no product")
			T.eq(data.cash, 0)
		end)

		T.it("boosts run only while the player plays, and a second one adds its time", function()
			local data = Schema.template()
			Actions.grantProduct(data, "boost")
			local seconds = product("boost").minutes * 60
			T.eq(data.boosts.boost, seconds)
			T.eq(#Actions.tickBoosts(data, 100), 0)
			Actions.grantProduct(data, "boost")
			T.eq(data.boosts.boost, 2 * seconds - 100)
			Actions.grantProduct(data, "rush")
			T.truthy(Robux.gapMult(data.boosts) < 1)
			local over = Actions.tickBoosts(data, product("rush").minutes * 60)
			T.eq(#over, 1)
			T.eq(over[1], "rush")
			T.eq(data.boosts.rush, nil)
			T.eq(Robux.gapMult(data.boosts), 1)
			T.truthy(data.boosts.boost > 0)
		end)

		T.it("the extra spot is one more place in the line, with room to sit", function()
			T.eq(Robux.places({}), 0)
			local extra = Robux.places({ slot = true })
			T.eq(extra, 1)
			T.truthy(#plot.lounge.places >= economy.queue.maxSize + extra + 1, "and one for a band")
			local q = Queue.new(economy.queue, 0, 5)
			Queue.tick(q, 80, 0, archetypes, { extra = extra, gap = 1 })
			T.eq(#q.waiting, economy.queue.maxSize + extra)
			local without = Queue.new(economy.queue, 0, 5)
			Queue.tick(without, 80, 0, archetypes, { gap = 1 })
			T.eq(#without.waiting, economy.queue.maxSize)
		end)

		T.it("Auto-Patch plugs like the best technician, but not in the tutorial", function()
			local data = Starter.furnished(ctx)
			data.stats.sessions = 0
			T.eq(Actions.wiringSpeed(data, ctx, ALL), nil, "the first client teaches the wiring")
			data.stats.sessions = 1
			local work = ctx.staff.technician.work
			T.eq(Actions.wiringSpeed(data, ctx, {}), nil)
			T.eq(Actions.wiringSpeed(data, ctx, ALL), work[#work])
			data.staff.technician = { on = true, level = 1 }
			T.eq(Actions.wiringSpeed(data, ctx, {}), work[1])
			T.eq(Actions.wiringSpeed(data, ctx, ALL), work[#work])
			data.staff.technician.on = false
			T.eq(Actions.wiringSpeed(data, ctx, {}), nil)
		end)
	end)

	T.describe("Robux and the special bands (D13)", function()
		T.it("the schedule of the bands never hears of a pass or a boost", function()
			local source = fs.readFile("src/server/services/ClientService.luau")
			local from = string.find(source, "local function worldOf", 1, true)
			local to = from and string.find(source, "\nend\n", from, true)
			assert(from and to, "worldOf is what Encore gets to know")
			local world = string.lower(string.sub(source, from, to))
			for _, word in { "perks", "boost", "pass", "robux", "slot", "rush" } do
				T.falsy(string.find(world, word, 1, true), "worldOf mentions " .. word)
			end
			local encore = string.lower(fs.readFile("src/shared/clients/Encore.luau"))
			for _, word in { "perks", "boost", "robux/" } do
				T.falsy(string.find(encore, word, 1, true), "Encore mentions " .. word)
			end
		end)

		T.it("nothing on sale is a band, its gear, or a chance", function()
			for _, list in { config.passes, config.products } do
				for _, entry in list do
					local text = string.lower(entry.name .. " " .. entry.about)
					T.falsy(string.find(text, "band") or string.find(text, "luck"), entry.key)
				end
			end
			T.truthy(#bands.list > 0)
		end)
	end)

	T.describe("Receipts", function()
		T.it("pays once, and says so only after it is saved", function()
			local p = profile(Schema.template())
			T.eq(Receipts.process("A-1", "cash_small", p.ports), true)
			T.eq(p.live.cash, product("cash_small").cash)
			T.eq(p.stored.cash, p.live.cash)
			T.eq(p.saves, 1)
			for _ = 1, 3 do -- Roblox asks again
				T.eq(Receipts.process("A-1", "cash_small", p.ports), true)
			end
			T.eq(p.granted, 1)
			T.eq(p.live.cash, product("cash_small").cash)
			T.eq(Receipts.process("A-2", "cash_small", p.ports), true, "another purchase of the same")
			T.eq(p.live.cash, 2 * product("cash_small").cash)
		end)

		T.it("keeps trying while the data store is down, without paying again", function()
			local p = profile(Schema.template())
			p.broken = 4
			T.eq(Receipts.process("B-1", "cash_small", p.ports), true)
			T.eq(p.saves, 5)
			T.eq(p.granted, 1)
		end)

		T.it("two calls at once for the same purchase pay once", function()
			local p = profile(Schema.template())
			local results = {}
			for i = 1, 2 do
				task.spawn(function()
					results[i] = Receipts.process("C-1", "cash_large", p.ports)
				end)
			end
			task.wait(0.1)
			T.eq(results[1], true)
			T.eq(results[2], true)
			T.eq(p.live.cash, product("cash_large").cash)
		end)

		T.it("the player leaves before it is saved: later, and then only once", function()
			local p = profile(Schema.template())
			p.broken = 1000
			local result = nil
			task.spawn(function()
				result = Receipts.process("D-1", "cash_small", p.ports)
			end)
			task.wait(0.05)
			T.eq(result, nil, "no answer before it is safe")
			p.left = true
			task.wait(0.05)
			T.eq(result, false)
			-- Their last save did go through: the next server knows the purchase.
			local next = profile(Schema.migrate(p.live))
			T.eq(Receipts.process("D-1", "cash_small", next.ports), true)
			T.eq(next.live.cash, product("cash_small").cash)
			T.eq(next.granted, nil)
			-- It did not: the next server pays.
			local other = profile(Schema.template())
			T.eq(Receipts.process("D-1", "cash_small", other.ports), true)
			T.eq(other.live.cash, product("cash_small").cash)
		end)

		T.it("no data, an unknown product or a broken grant: not now, and nothing is noted", function()
			local gone = profile(Schema.template())
			gone.left = true
			T.eq(Receipts.process("E-1", "cash_small", gone.ports), false)
			local p = profile(Schema.template())
			T.eq(Receipts.process("E-2", "no_such_thing", p.ports), false)
			p.ports.grant = function()
				error("broken")
			end
			T.eq(Receipts.process("E-3", "cash_small", p.ports), false)
			T.eq(#p.live.receipts, 0)
			T.eq(p.live.cash, 0)
			T.eq(p.saves, 0)
		end)

		T.it("remembers a hundred purchases, the newest", function()
			local p = profile(Schema.template())
			for i = 1, 130 do
				T.eq(Receipts.process("F-" .. i, "cash_small", p.ports), true)
			end
			T.eq(#p.live.receipts, Receipts.KEEP)
			T.eq(p.live.receipts[Receipts.KEEP], "F-130")
			T.eq(p.granted, 130)
		end)
	end)

	T.describe("Purchases in the save", function()
		T.it("survive, a move to another city too, and nonsense does not", function()
			local data = Starter.furnished(ctx)
			Actions.grantProduct(data, "boost")
			table.insert(data.receipts, "G-1")
			data.reputation, data.city.sessions, data.city.revenue = 9999, 9999, 1e6
			for _, studioId in { "practice_room", "band_room", "recording_studio", "pro_studio" } do
				Starter.open(data, studioId)
			end
			assert(Actions.move(data, ctx, City.choices(data.city)[1]))
			local back = Schema.migrate(data)
			T.eq(back.boosts.boost, product("boost").minutes * 60)
			T.eq(back.receipts[1], "G-1")
			data.boosts = { boost = -5, rush = 0 / 0, luck = 100, cash2x = 100 }
			data.receipts = { 5, "ok", {}, string.rep("x", 500) }
			back = Schema.migrate(data)
			T.eq(next(back.boosts), nil)
			T.eq(#back.receipts, 1)
			T.eq(back.receipts[1], "ok")
			data.boosts, data.receipts = 7, "x"
			back = Schema.migrate(data)
			T.eq(next(back.boosts), nil)
			T.eq(#back.receipts, 0)
		end)

		T.it("a pass is never saved: what it gives ends when it does", function()
			local data = Starter.furnished(ctx)
			Actions.settle(data, ctx, solo, PERFECT, 10, ALL)
			local text = require("@lune/serde").encode("json", data)
			for key in ALL do
				T.falsy(string.find(text, key, 1, true), key)
			end
		end)
	end)
end
