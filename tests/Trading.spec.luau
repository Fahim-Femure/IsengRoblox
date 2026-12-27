-- Trading between players (GDD 16.3, PLAN_M5_TRADING): what may be traded, for how much, what makes both sides agree
-- again, and that a piece or Cash is never there twice or gone. The transfer on real saves is in tests/TradeService.
local Actions = require("../src/shared/game/Actions")
local Admin = require("../src/shared/admin/Admin")
local bands = require("../src/shared/config/bands")
local Collection = require("../src/shared/collection/Collection")
local Offers = require("../src/shared/trade/Offers")
local Schema = require("../src/shared/save/Schema")
local Swap = require("../src/shared/trade/Swap")
local cities = require("../src/shared/config/cities")
local config = require("../src/shared/config/trade")

local DAY = 86400
local NOW = 20000 * DAY + 500
local RARE, OTHER_RARE, LEGENDARY = "tin_basilisk", "brine_fins", "copper_howl"
local A, B = 11, 22 -- user ids

local MYTHICAL
for _, band in bands.list do
	MYTHICAL = if band.grade == "mythical" then band.id else MYTHICAL
end

-- A player with these pieces: { band, number }.
local function player(cash, pieces)
	local data = Schema.template()
	data.cash = cash
	local keys = {}
	for i, piece in pieces do
		keys[i] = assert(Collection.add(data.collection, piece[1], piece[2], 1))
	end
	return data, keys
end

local function offer(items, cash)
	return { items = items or {}, cash = cash or 0 }
end

local function held(data)
	return select(2, next(data.trades.held))
end

return function(T)
	T.describe("What may be traded", function()
		local function problem(a, b, offerA, offerB, options)
			return (Swap.problem(a, b, offerA, offerB, NOW, options))
		end

		T.it("a piece for a piece, and a piece for Cash", function()
			local a, ka = player(5000, { { RARE, 1 } })
			local b, kb = player(0, { { OTHER_RARE, 7 } })
			T.eq(problem(a, b, offer(ka), offer(kb)), nil)
			T.eq(problem(a, b, offer({}, 3000), offer(kb)), nil)
			T.eq(problem(b, a, offer(kb), offer({}, 3000)), nil)
			T.eq(problem(a, b, offer(ka, 3000), offer(kb)), nil, "a piece and Cash for a better one")
		end)

		T.it("nothing for nothing: both sides give something, and Cash is only for a piece", function()
			local a, ka = player(5000, { { RARE, 1 } })
			local b = player(5000, {})
			T.eq(problem(a, b, offer(ka), offer()), "TRADE_EMPTY")
			T.eq(problem(a, b, offer(), offer()), "TRADE_EMPTY")
			T.eq(problem(b, a, offer(), offer(ka)), "TRADE_EMPTY")
			T.eq(problem(a, b, offer({}, 100), offer({}, 100)), "TRADE_PRICE", "Cash for Cash")
		end)

		T.it("only what is theirs, each piece once, and no more than fit on the table", function()
			local pieces = {}
			for i = 1, config.mostItems + 1 do
				pieces[i] = { RARE, i }
			end
			local a, ka = player(0, pieces)
			local b, kb = player(0, { { OTHER_RARE, 7 } })
			T.eq(problem(a, b, offer(ka), offer(kb)), "TRADE_FULL")
			T.eq(problem(a, b, offer({ ka[1], ka[1] }), offer(kb)), "NOT_OWNED")
			T.eq(problem(a, b, offer({ kb[1] }), offer(kb)), "NOT_OWNED")
			T.eq(problem(a, b, offer({ "nobody_1" }), offer(kb)), "NOT_OWNED")
		end)

		T.it("Cash: whole, there, and not more than the piece can be worth to who sells it", function()
			local b, kb = player(0, { { RARE, 7 } })
			local a = player(1e12, {})
			local most = Collection.worth(RARE) * config.mostTimes
			T.eq(Swap.mostCash(a, b, kb, NOW), most)
			T.eq(problem(a, b, offer({}, most), offer(kb)), nil)
			T.eq(problem(a, b, offer({}, most + 1), offer(kb)), "TRADE_PRICE")
			for _, bad in { -1, 0.5, 0 / 0, math.huge } do
				T.truthy(problem(a, b, offer({}, bad), offer(kb)), tostring(bad))
			end
			a.cash = 2000
			T.eq(Swap.mostCash(a, b, kb, NOW), 2000, "never more than they have")
			T.eq(problem(a, b, offer({}, 2001), offer(kb)), "NOT_ENOUGH_CASH")
			-- Whoever has larger studios sells for more.
			b.studios.band_room = { unlocked = true, connections = {}, x = 0, z = 0, r = 0 }
			a.cash = 1e12
			T.eq(Swap.mostCash(a, b, kb, NOW), most * 35)
		end)

		T.it("so many trades and so much Cash a day, and a new day starts over", function()
			local a, ka = player(1e12, { { LEGENDARY, 3 } })
			local b, kb = player(0, { { RARE, 7 }, { MYTHICAL, 1 } })
			T.eq(Swap.mostCash(a, b, { kb[2] }, NOW), config.cashPerDay, "less than twice its worth")
			b.trades.day, b.trades.cash = 20000, config.cashPerDay - 100
			T.eq(Swap.mostCash(a, b, { kb[1] }, NOW), 100)
			T.eq(problem(a, b, offer({}, 101), offer({ kb[1] })), "TRADE_PRICE")
			T.eq(Swap.mostCash(a, b, { kb[1] }, NOW + DAY), Collection.worth(RARE) * config.mostTimes)
			b.trades.count = config.perDay
			T.eq(problem(a, b, offer(ka), offer({ kb[1] })), "TRADE_DAY")
			T.eq(problem(b, a, offer({ kb[1] }), offer(ka)), "TRADE_DAY")
			T.eq((Swap.problem(a, b, offer(ka), offer({ kb[1] }), NOW + DAY)), nil)
		end)

		T.it("pieces out of the admin tools stay where they are, but for a try in Studio", function()
			local a = player(0, {})
			Admin.collectAll(a, NOW, 1)
			local key = Collection.keyOf(RARE, 1)
			T.truthy(a.collection.items[key].bound)
			local b, kb = player(0, { { OTHER_RARE, 7 } })
			T.eq(problem(a, b, offer({ key }), offer(kb)), "TRADE_BOUND")
			T.eq(problem(a, b, offer({ key }), offer(kb), { bound = true }), nil)
			-- And they stay marked, whoever has them.
			assert(Swap.begin(a, b, "t1", { A, B }, offer({ key }), offer(kb), NOW, { bound = true }))
			Swap.finish(b, "t1", NOW)
			T.truthy(b.collection.items[key].bound)
			T.truthy(Schema.migrate(b).collection.items[key].bound, "after a reload too")
		end)

		T.it("the number of a piece is there once: nobody gets one they have", function()
			local a, ka = player(0, { { RARE, 7 } })
			local b = player(3000, { { RARE, 7 } })
			T.eq(problem(a, b, offer(ka), offer({}, 3000)), "TRADE_TWICE")
		end)
	end)

	T.describe("The transfer in the saves", function()
		T.it("takes both sides away at once, and hands them over once", function()
			local a, ka = player(1000, { { RARE, 1 }, { RARE, 2 } })
			local b, kb = player(50, { { LEGENDARY, 9 } })
			assert(Collection.show(a.collection, ka[1], nil))
			T.truthy(Swap.begin(a, b, "t1", { A, B }, offer(ka, 400), offer(kb), NOW))
			T.eq(next(a.collection.items), nil)
			T.eq(next(a.collection.shown), nil, "down from its pedestal")
			T.eq(next(b.collection.items), nil)
			T.eq(a.cash, 600)
			T.eq(b.cash, 50)
			T.eq(held(a).with, B)
			T.eq(held(b).with, A)
			for _ = 1, 2 do -- the second time does nothing
				Swap.finish(a, "t1", NOW)
				Swap.finish(b, "t1", NOW)
				T.truthy(a.collection.items[kb[1]])
				T.truthy(b.collection.items[ka[1]] and b.collection.items[ka[2]])
				T.eq(a.cash, 600)
				T.eq(b.cash, 450)
				T.eq(held(a), nil)
			end
			T.eq(a.trades.count, 1)
			T.eq(b.trades.count, 1)
			T.eq(b.trades.cash, 400, "Cash that came in")
			T.eq(a.trades.cash, 0)
			T.eq(#b.trades.log, 1)
			T.eq(b.trades.log[1].id, "t1")
		end)

		T.it("or gives everything back, and that is no trade of the day", function()
			local a, ka = player(1000, { { RARE, 1 } })
			local b, kb = player(50, { { LEGENDARY, 9 } })
			Swap.begin(a, b, "t1", { A, B }, offer(ka, 400), offer(kb), NOW)
			for _ = 1, 2 do
				Swap.undo(a, "t1")
				Swap.undo(b, "t1")
			end
			Swap.finish(a, "t1", NOW)
			T.truthy(a.collection.items[ka[1]])
			T.truthy(b.collection.items[kb[1]])
			T.eq(a.cash, 1000)
			T.eq(b.cash, 50)
			T.eq(a.trades.count, 0)
			T.eq(#a.trades.log, 0)
		end)

		T.it("a refused trade changes nothing, and one at a time", function()
			local a, ka = player(1000, { { RARE, 1 }, { RARE, 2 } })
			local b, kb = player(50, { { LEGENDARY, 9 }, { LEGENDARY, 10 } })
			local ok, err = Swap.begin(a, b, "t1", { A, B }, offer(ka, 5000), offer(kb), NOW)
			T.falsy(ok)
			T.eq(err, "NOT_ENOUGH_CASH")
			T.eq(a.cash, 1000)
			T.truthy(a.collection.items[ka[1]])
			assert(Swap.begin(a, b, "t1", { A, B }, offer({ ka[1] }), offer({ kb[1] }), NOW))
			T.eq(
				select(2, Swap.begin(a, b, "t2", { A, B }, offer({ ka[2] }), offer({ kb[2] }), NOW)),
				"TRADE_SAVING"
			)
		end)

		T.it("what is held stays in the save, and nonsense in it does not", function()
			local a, ka = player(1000, { { RARE, 1 } })
			local b, kb = player(50, { { LEGENDARY, 9 } })
			Swap.begin(a, b, "t1", { A, B }, offer(ka, 400), offer(kb), NOW)
			local again = Schema.migrate(a)
			T.eq(again.cash, 600)
			Swap.finish(again, "t1", NOW)
			T.truthy(again.collection.items[kb[1]])
			local back = Schema.migrate(a)
			Swap.undo(back, "t1")
			T.eq(back.cash, 1000)
			T.truthy(back.collection.items[ka[1]])

			a.trades.held.t2 = "x"
			a.trades.held["../"] = a.trades.held.t1
			a.trades.held.t3 = { with = 1, at = 1, give = { items = { 5, { band = RARE } }, cash = -5 } }
			a.trades.count, a.trades.log = "many", { 5, {} }
			local clean = Schema.migrate(a)
			T.truthy(clean.trades.held.t1)
			T.eq(clean.trades.held.t2, nil)
			T.eq(clean.trades.held["../"], nil)
			T.eq(#clean.trades.held.t3.give.items, 0)
			T.eq(clean.trades.held.t3.give.cash, 0)
			T.eq(clean.trades.count, 0)
			T.eq(#clean.trades.log, 0)
		end)

		T.it("an older save has traded nothing, and remembers whether it had its first piece", function()
			local old = Schema.template()
			old.version, old.trades = 9, nil
			old.collection = { items = {}, shown = {} } :: any
			local data = Schema.migrate(old)
			T.eq(data.version, Schema.CURRENT_VERSION)
			T.eq(next(data.trades.held), nil)
			T.eq(data.collection.started, false)
			old.collection.items[Collection.keyOf(RARE, 4)] = { band = RARE, serial = 4, at = 0 }
			T.eq(Schema.migrate(old).collection.started, true)
		end)

		T.it("only the last few trades stay in the save", function()
			local a, ka = player(0, { { RARE, 1 } })
			local b, kb = player(0, { { LEGENDARY, 9 } })
			for i = 1, config.keepLog + 5 do
				a.trades.count, b.trades.count = 0, 0
				local mine, theirs = if i % 2 == 1 then ka else kb, if i % 2 == 1 then kb else ka
				assert(Swap.begin(a, b, "t" .. i, { A, B }, offer(mine), offer(theirs), NOW))
				Swap.finish(a, "t" .. i, NOW)
				Swap.finish(b, "t" .. i, NOW)
			end
			T.eq(#a.trades.log, config.keepLog)
			T.eq(a.trades.log[config.keepLog].id, "t" .. config.keepLog + 5, "the newest last")
			T.eq(#Schema.migrate(a).trades.log, config.keepLog)
		end)
	end)

	T.describe("What trading must not open", function()
		T.it("the first piece costs less once, also after it was traded away", function()
			local a = player(1e6, {})
			local first = assert(Actions.bandGearCost(a, RARE))
			local key = assert(Actions.buyBandGear(a, RARE, 1, NOW))
			local usual = Actions.bandGearCost(a, RARE)
			T.truthy(first < usual)
			local b = player(3000, {})
			assert(Swap.begin(a, b, "t1", { A, B }, offer({ key }), offer({}, 3000), NOW))
			T.eq(Actions.bandGearCost(a, RARE), usual)
			Swap.finish(a, "t1", NOW)
			T.eq(next(a.collection.items), nil)
			T.eq(Actions.bandGearCost(a, RARE), usual)
			T.eq(Actions.bandGearCost(Schema.migrate(a), RARE), usual)
		end)

		T.it("Cash from a trade is no income, and does not come along to the next city", function()
			local ctx = Actions.context()
			local a, ka = player(0, { { RARE, 1 } })
			Admin.readyToMove(a, ctx)
			local choice
			for _, city in cities.list do
				choice = if city.id ~= a.city.id and not Actions.moveProblem(a, ctx, city.id)
					then city.id
					else choice
			end
			T.truthy(choice, "could move")
			local b = player(1e9, {})
			local revenue, cityRevenue = a.stats.revenue, a.city.revenue
			assert(Swap.begin(a, b, "t1", { A, B }, offer(ka), offer({}, 3000), NOW))
			T.eq(Actions.moveProblem(a, ctx, choice), "TRADE_SAVING")
			T.eq(Actions.move(a, ctx, choice), nil)
			Swap.finish(a, "t1", NOW)
			T.eq(a.stats.revenue, revenue)
			T.eq(a.city.revenue, cityRevenue)
			T.eq(Actions.moveProblem(a, ctx, choice), nil)
		end)
	end)

	T.describe("Agreeing", function()
		local WAIT = config.reviewSeconds

		T.it("both are ready, both look once more, both say yes", function()
			local t = Offers.new()
			T.truthy(Offers.setItem(t, 1, "a_1", true))
			T.truthy(Offers.setCash(t, 2, 500))
			T.truthy(Offers.setReady(t, 1, true, 0))
			T.eq(t.phase, "offer")
			T.falsy(Offers.setSure(t, 1, 100), "not before both are ready")
			T.truthy(Offers.setReady(t, 2, true, 10))
			T.eq(t.phase, "review")
			T.falsy(Offers.setSure(t, 1, 10 + WAIT - 0.1), "time to look")
			T.eq(Offers.secondsToWait(t, 10 + 1), WAIT - 1)
			T.truthy(Offers.setSure(t, 1, 10 + WAIT))
			T.eq(t.phase, "review")
			T.truthy(Offers.setSure(t, 2, 10 + WAIT))
			T.eq(t.phase, "saving")
		end)

		T.it("any change takes back the yes of both", function()
			local changes = {
				function(t)
					return Offers.setItem(t, 2, "b_2", true)
				end,
				function(t)
					return Offers.setItem(t, 1, "a_1", false)
				end,
				function(t)
					return Offers.setCash(t, 1, 5)
				end,
				function(t)
					return Offers.setCash(t, 2, 0)
				end,
			}
			for i, change in changes do
				local t = Offers.new()
				Offers.setItem(t, 1, "a_1", true)
				Offers.setCash(t, 2, 500)
				Offers.setReady(t, 1, true, 0)
				T.truthy(change(t), "change " .. i)
				T.falsy(t.sides[1].ready, "change " .. i)
				Offers.setReady(t, 2, true, 0)
				T.eq(t.phase, "offer", "change " .. i)
			end
		end)

		T.it("nothing changes while they look; going back is for both", function()
			local t = Offers.new()
			Offers.setItem(t, 1, "a_1", true)
			Offers.setCash(t, 2, 500)
			Offers.setReady(t, 1, true, 0)
			Offers.setReady(t, 2, true, 0)
			T.falsy(Offers.setItem(t, 1, "a_1", false))
			T.falsy(Offers.setCash(t, 2, 1))
			T.eq(t.sides[2].cash, 500)
			Offers.setSure(t, 2, WAIT)
			T.truthy(Offers.setReady(t, 1, false, WAIT))
			T.eq(t.phase, "offer")
			for i = 1, 2 do
				T.falsy(t.sides[i].ready)
				T.falsy(t.sides[i].sure)
			end
		end)

		T.it("while it is saved nobody can do anything", function()
			local t = Offers.new()
			Offers.setItem(t, 1, "a_1", true)
			Offers.setCash(t, 2, 500)
			Offers.setReady(t, 1, true, 0)
			Offers.setReady(t, 2, true, 0)
			Offers.setSure(t, 1, WAIT)
			Offers.setSure(t, 2, WAIT)
			T.falsy(Offers.setReady(t, 1, false, WAIT))
			T.falsy(Offers.setItem(t, 1, "a_2", true))
			T.falsy(Offers.setCash(t, 1, 5))
			T.falsy(Offers.setSure(t, 1, WAIT))
			T.eq(t.phase, "saving")
		end)

		T.it("the table holds so many pieces, each once", function()
			local t = Offers.new()
			for i = 1, config.mostItems do
				T.truthy(Offers.setItem(t, 1, "a_" .. i, true))
			end
			T.falsy(Offers.setItem(t, 1, "a_99", true))
			T.falsy(Offers.setItem(t, 1, "a_1", true))
			T.falsy(Offers.setItem(t, 1, "nothing", false))
			T.eq(#t.sides[1].items, config.mostItems)
			T.eq(#t.sides[2].items, 0)
		end)

		T.it("Cash over the limit comes down when a piece leaves the table", function()
			local t = Offers.new()
			Offers.setCash(t, 2, 500)
			Offers.setReady(t, 1, true, 0)
			T.falsy(Offers.limit(t, { 1000, 500 }), "it still fits")
			T.truthy(t.sides[1].ready)
			T.truthy(Offers.limit(t, { 1000, 300 }))
			T.eq(t.sides[2].cash, 300)
			T.falsy(t.sides[1].ready)
		end)
	end)
end
