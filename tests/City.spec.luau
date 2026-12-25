-- Moving to another city (M3 wave C, GDD 6): what it takes, what is lost, what stays, and that nobody can get
-- stuck in a new city.
local Actions = require("../src/shared/game/Actions")
local City = require("../src/shared/city/City")
local CityText = require("../src/shared/city/CityText")
local Collection = require("../src/shared/collection/Collection")
local Queue = require("../src/shared/clients/Queue")
local Schema = require("../src/shared/save/Schema")
local Starter = require("./lib/Starter")
local Store = require("../src/shared/store/Store")
local archetypes = require("../src/shared/config/archetypes")
local bands = require("../src/shared/config/bands")
local config = require("../src/shared/config/cities")
local economy = require("../src/shared/config/economy")
local staff = require("../src/shared/config/staff")
local store = require("../src/shared/config/store")

local ctx = Actions.context()

local byId = {}
for _, a in archetypes do
	byId[a.id] = a
end

-- A player who may move: four studios, and enough of everything.
local function ready()
	local data = Starter.furnished(ctx)
	data.reputation = config.needs.reputation
	data.city.sessions = config.needs.sessions
	data.city.revenue = 200000
	data.stats.sessions, data.stats.revenue = 900, 200000
	data.cash = 54321
	for _, studioId in { "practice_room", "band_room", "recording_studio" } do
		Starter.open(data, studioId)
	end
	data.studios.band_room.style = "rock"
	data.staff.technician = { on = true, level = 3 }
	data.cables.xlr_premium = true
	data.tutorial.done = true
	Collection.add(data.collection, "tin_basilisk", 4, 0)
	Collection.show(data.collection, "tin_basilisk_4", 2)
	data.bands.met.tin_basilisk = 3
	return data
end

local function count(map)
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

-- Brand Equity for a city in which clients paid this much.
local function paidFor(revenue, moves)
	local state = City.new()
	state.revenue, state.moves = revenue, moves or 0
	return City.equityFor(state)
end

-- All levels of a bonus, paid for.
local function full(data, id)
	data.city.equity += 1000
	for _ = 1, #config.costs do
		assert(Actions.buyBonus(data, id))
	end
end

return function(T)
	T.describe("Cities", function()
		T.it("each has a legendary band, clients who like it, and a look", function()
			local bandOf = {}
			for _, b in bands.list do
				if b.city then
					bandOf[b.city] = b.id
				end
			end
			T.eq(#config.list, 4)
			for _, city in config.list do
				T.truthy(bandOf[city.id], city.id .. " has a legendary band")
				T.truthy(#city.likes > 0, city.id)
				for _, id in city.likes do
					T.truthy(byId[id], city.id .. " likes " .. id)
				end
				T.truthy(string.match(city.accent, "^#%x%x%x%x%x%x$"), city.id)
			end
		end)

		T.it("the first round goes through all of them, then the player chooses", function()
			local state = City.new()
			local been = { [state.id] = true }
			for _ = 2, #config.list do
				local choices = City.choices(state)
				T.eq(#choices, 1)
				T.falsy(been[choices[1]], choices[1] .. " again")
				been[choices[1]] = true
				state.id = choices[1]
				state.moves += 1
			end
			T.eq(count(been), #config.list)
			local free = City.choices(state)
			T.eq(#free, #config.list - 1)
			T.falsy(table.find(free, state.id), "not to where they are")
		end)

		T.it("clients who like the city come more often, as with a style", function()
			local data = ready()
			data.studios.band_room.style = nil
			for _, city in config.list do
				data.city.id = city.id
				local drawn = Actions.drawn(data, archetypes)
				T.eq(count(drawn), #city.likes, city.id)
				for _, id in city.likes do
					T.truthy(drawn[id], city.id .. " " .. id)
				end
			end
		end)
	end)

	T.describe("Moving", function()
		T.it("takes studios, reputation and sessions in this city", function()
			T.truthy(Actions.move(ready(), ctx, "jazz"))
			local short = {
				function(d)
					d.studios.recording_studio = nil
				end,
				function(d)
					d.reputation -= 1
				end,
				function(d)
					d.city.sessions -= 1 -- however many in cities before
				end,
			}
			for i, change in short do
				local data = ready()
				change(data)
				local before = data.cash
				T.eq(select(2, Actions.move(data, ctx, "jazz")), "NOT_READY_TO_MOVE", "case " .. i)
				T.eq(data.cash, before)
				T.eq(data.city.id, "rock")
				T.eq(data.city.equity, 0)
			end
			T.eq(select(2, Actions.move(ready(), ctx, "pop")), "UNKNOWN_ITEM", "not the next one")
			T.eq(select(2, Actions.move(ready(), ctx, "rock")), "UNKNOWN_ITEM")
			T.eq(select(2, Actions.move(ready(), ctx, "nowhere")), "UNKNOWN_ITEM")
		end)

		T.it("leaves everything behind but the collection, the name and the memories", function()
			local data = ready()
			local gained = Actions.move(data, ctx, "jazz")
			T.eq(gained, paidFor(200000))
			T.truthy(gained > 0)
			T.eq(data.city.equity, gained)
			T.eq(data.city.id, "jazz")
			T.eq(data.city.moves, 1)
			T.eq(data.city.sessions, 0)
			T.eq(data.city.revenue, 0)
			T.eq(
				data.cash,
				economy.startingCash * config.scale,
				"as much as the first city gave, for its prices"
			)
			T.eq(data.reputation, 0)
			T.eq(Actions.stageOf(data, ctx), 0)
			T.eq(count(data.studios), 0, "new land, with nothing on it")
			T.eq(Actions.studioPrice(data, "garage_booth"), 0, "and the first studio is free again")
			T.eq(count(data.inventory.items), 0)
			T.eq(count(data.staff), 0)
			T.falsy(data.cables.xlr_premium)
			for _, id in economy.starterCables do
				T.truthy(data.cables[id], id)
			end
			T.eq(#data.quests.daily + #data.quests.weekly, 0)
			-- Kept:
			T.eq(Collection.slotOf(data.collection, "tin_basilisk_4"), 2)
			T.eq(data.bands.met.tin_basilisk, 3)
			T.eq(data.stats.sessions, 900)
			T.truthy(data.tutorial.done)
			T.eq(select(2, Actions.move(data, ctx, "electronic")), "NOT_READY_TO_MOVE", "once")
			T.eq(data.city.equity, gained)
		end)

		T.it("pays for quests that were done and not claimed", function()
			local data = ready()
			data.quests.day = 5
			data.quests.daily = {
				{ id = "d_sessions", goal = 20, progress = 20, cash = 111, reputation = 3, claimed = false },
			}
			local before = City.equityFor(data.city)
			Actions.move(data, ctx, "jazz")
			T.eq(data.cash, economy.startingCash * config.scale + 111)
			T.eq(data.city.equity, before)
		end)

		T.it("cannot leave anybody without the first gear, bonus or not", function()
			for _, bonuses in { {}, { start = 5 }, { prices = 5 }, { start = 5, prices = 5, crew = 5 } } do
				local data = ready()
				data.city.bonuses = bonuses
				Actions.move(data, ctx, "jazz")
				local first = data.cash
				assert(Starter.build(data, ctx, "garage_booth"), "the first studio is free")
				-- Tries to waste the Cash on everything else first.
				for _ = 1, 40 do
					for id in ctx.shop do
						if not Actions.neededGear(data, ctx)[id] then
							Actions.buy(data, ctx, id)
						end
					end
				end
				T.truthy(count(Actions.neededGear(data, ctx)) == 5 or first > economy.startingCash)
				for id in Actions.neededGear(data, ctx) do
					T.truthy(Actions.buy(data, ctx, id), id .. " can always be bought")
				end
				T.truthy(Actions.setUp(data, ctx), "and set up in one go")
				T.truthy(Actions.firstGearPlaced(data, ctx))
			end
		end)

		T.it("Brand Equity: more for more, but less and less of it", function()
			T.eq(paidFor(0), 0)
			local last, step = 0, math.huge
			for i = 1, 6 do
				local now = paidFor(i * 200000)
				T.truthy(now >= last)
				T.truthy(now - last <= step + 1, "slower and slower")
				last, step = now, math.max(now - last, 1)
			end
			T.truthy(paidFor(200000) >= 1 + 2, "the first move buys something to notice")
			T.truthy(paidFor(1e12) < 300, "however rich somebody is")
			T.eq(
				paidFor(2e8 * config.scale ^ 3, 3),
				paidFor(2e8),
				"the same work is worth the same in every city"
			)
		end)
	end)

	T.describe("A new city", function()
		T.it("everything costs and pays as many times more, so it is played the same", function()
			local first, later = Starter.furnished(ctx), Starter.furnished(ctx)
			later.city.moves = 2
			local times = config.scale ^ 2
			T.eq(City.scale(later.city), times)
			for id in ctx.shop do
				T.near(
					Actions.price(later, ctx, id) or 0,
					(Actions.price(first, ctx, id) or 0) * times,
					times * 10,
					id
				)
			end
			for _, typeId in { "garage_booth", "practice_room", "pro_studio" } do
				T.eq(Actions.studioPrice(later, typeId), Actions.studioPrice(first, typeId) * times)
				T.eq(
					Actions.staffPrice(later, ctx, "technician"),
					Actions.staffPrice(first, ctx, "technician") * times
				)
			end
			local good = { signalScore = 90, items = {} }
			local a = Actions.settle(first, ctx, archetypes[1], good, 10)
			local b = Actions.settle(later, ctx, archetypes[1], good, 10)
			T.near(b.pay / a.pay, times, times * 0.02)
			later.city.moves = 1000
			T.eq(City.scale(later.city), config.scale ^ config.mostMoves, "it ends somewhere")
			T.truthy(Actions.studioPrice(later, "pro_studio") < 1e40, "and can still be written")
		end)

		T.it("nobody comes until a studio can take somebody, whatever gear it has", function()
			local data = ready()
			Actions.move(data, ctx, "jazz")
			local function open()
				return Actions.isOpen(data, ctx, Actions.servable(data, archetypes, {}))
			end
			T.falsy(open(), "no studio")
			assert(Starter.build(data, ctx, "garage_booth"))
			T.falsy(open(), "an empty studio")
			data.cash = 1e6
			for id in Actions.neededGear(data, ctx) do
				assert(Actions.buy(data, ctx, id))
			end
			T.falsy(open(), "the gear is still in the bag")
			T.truthy(Actions.canSetUp(data, ctx))
			assert(Actions.setUp(data, ctx))
			T.falsy(Actions.canSetUp(data, ctx), "done")
			T.truthy(open())
			data.city.sessions = 1
			T.truthy(Actions.unplace(data, ctx, (next(data.inventory.items))))
			T.falsy(Actions.firstGearPlaced(data, ctx))
			T.truthy(open(), "later the player may move gear as they like")
			T.falsy(Actions.canSetUp(data, ctx))
		end)

		T.it("a player's very first client waits for the whole first set", function()
			local data = Schema.template()
			Actions.claim(data, ctx, 0)
			T.falsy(Actions.isOpen(data, ctx, { solo_acoustic = true }))
			T.truthy(Actions.isOpen(Starter.furnished(ctx), ctx, {}))
		end)

		T.it("what is missing, and what every bonus does, in words", function()
			local needs = City.needs(ready().city, 3, 900)
			T.eq(CityText.progress(needs), "Studios 3/4, Reputation 900/1,500, Sessions 300/300")
			for _, bonus in config.bonuses do
				local before = ""
				for level = 1, City.MAX_LEVEL do
					local text = CityText.effect(bonus.id, level)
					T.truthy(#text > 5 and #text <= 60, text)
					T.falsy(text == before, "a new level is something new")
					before = text
				end
			end
			T.eq(CityText.effect("pay", 2), "Clients bring 16% more Cash and reputation")
			T.eq(CityText.effect("crew", 1), "Omar works from the start")
			T.eq(CityText.effect("crew", 5), "Omar (level 3) and Clara (level 2) work from the start")
		end)
	end)

	T.describe("Bonuses", function()
		T.it("cost more with each level and end at the last", function()
			local data = ready()
			data.city.equity = 1000
			for _, bonus in config.bonuses do
				for level, cost in config.costs do
					local before = data.city.equity
					T.eq(City.nextCost(data.city, bonus.id), cost)
					T.eq(Actions.buyBonus(data, bonus.id), cost)
					T.eq(data.city.equity, before - cost)
					T.eq(City.level(data.city, bonus.id), level)
				end
				T.eq(City.nextCost(data.city, bonus.id), nil)
				T.eq(select(2, Actions.buyBonus(data, bonus.id)), "TOP_LEVEL")
			end
			T.eq(select(2, Actions.buyBonus(data, "luck")), "UNKNOWN_ITEM")
			data.city.equity, data.city.bonuses = 0, {}
			T.eq(select(2, Actions.buyBonus(data, "pay")), "NOT_ENOUGH_EQUITY")
			T.eq(City.level(data.city, "pay"), 0)
		end)

		T.it("pay: clients pay more, and more of it counts for the next move", function()
			local solo = byId.solo_acoustic
			local perfect = {
				signalScore = 100,
				items = { { defId = "mic_dynamic", weight = 1, path = { complete = true, score = 100 } } },
			}
			local plain, known = ready(), ready()
			full(known, "pay")
			local a = Actions.settle(plain, ctx, solo, perfect, 10)
			local b = Actions.settle(known, ctx, solo, perfect, 10)
			T.eq(b.pay, math.floor(a.pay * (1 + City.payBonus(known.city)) + 0.5))
			T.truthy(b.pay > a.pay)
			T.eq(known.city.revenue, 200000 + b.pay)
			T.eq(known.city.sessions, config.needs.sessions + 1)
			T.eq(known.stats.sessions, 901)
		end)

		T.it("pay: the name travels, so reputation grows faster by the same share", function()
			local solo = byId.solo_acoustic
			local perfect = {
				signalScore = 100,
				items = { { defId = "mic_dynamic", weight = 1, path = { complete = true, score = 100 } } },
			}
			local silent = { signalScore = 0, items = {} }
			for level = 0, #config.costs do
				local data = ready()
				data.reputation, data.city.sessions = 0, 0
				data.city.bonuses.pay = level
				for i = 1, 100 do
					local r = Actions.settle(data, ctx, solo, perfect, 10)
					T.truthy(r.reputationDelta >= economy.reputation.bonus)
					T.eq(data.reputation % 1, 0, "whole numbers only, session " .. i)
				end
				local usual = 100 * economy.reputation.bonus
				T.near(data.reputation, usual * (1 + City.payBonus(data.city)), 1)
				local bad = Actions.settle(data, ctx, solo, silent, 0)
				T.eq(bad.reputationDelta, economy.reputation.poor, "a bad session costs the same")
			end
		end)

		T.it("prices: gear, decor and cables cost less, in the store's window too", function()
			local plain, known = ready(), ready()
			full(known, "prices")
			plain.reputation, known.reputation = 1e5, 1e5
			for _, item in store.sections[1].items do
				if item.shop then
					local usual, cut =
						Actions.price(plain, ctx, item.shop), Actions.price(known, ctx, item.shop)
					T.truthy(cut < usual, item.id)
					local player = { cash = 0, reputation = 1e5, items = {}, cables = {}, shop = {} }
					for _, owned in known.inventory.items do
						table.insert(player.items, { defId = owned.defId })
					end
					player.priceCut = City.priceCut(known.city)
					T.eq(Store.price(item, player), cut, item.id .. " on its tag")
				end
			end
		end)

		T.it("start: Cash at once, and in every city after", function()
			local data = ready()
			data.city.equity = 100
			local before = data.cash
			Actions.buyBonus(data, "start")
			Actions.buyBonus(data, "start")
			local more = City.startCash(data.city)
			T.truthy(more > 0)
			T.eq(data.cash, before + more)
			Actions.move(data, ctx, "jazz")
			T.eq(data.cash, (economy.startingCash + more) * config.scale)
		end)

		T.it("crew: they work at once, and come along", function()
			local data = ready()
			data.staff = {}
			full(data, "crew")
			local crew = City.crew(data.city)
			T.truthy(count(crew) >= 1)
			local function check(when)
				for _, person in staff do
					T.eq(Actions.levelOf(data, person.id), crew[person.id] or 0, person.id .. " " .. when)
				end
			end
			check("at once")
			Actions.move(data, ctx, "jazz")
			check("in the next city")
			-- Somebody trained further is not set back.
			local other = ready()
			other.city.equity = 100
			Actions.buyBonus(other, "crew")
			T.eq(Actions.levelOf(other, "technician"), 3)
			T.eq(Actions.nextLevel(data, ctx, "technician") == nil, crew.technician == 3)
		end)

		T.it("crew: each level brings something new", function()
			local before = ""
			for level = 1, #config.costs do
				local crew = City.crew({ bonuses = { crew = level } })
				local now = string.format("%d %d", crew.technician or 0, crew.receptionist or 0)
				T.falsy(now == before, "level " .. level)
				before = now
			end
		end)

		T.it("buzz: ordinary clients come faster, and nothing else changes", function()
			local data = ready()
			T.eq(City.gapMult(data.city), 1)
			full(data, "buzz")
			local mult = City.gapMult(data.city)
			T.truthy(mult < 1 and mult >= 0.7)
			T.truthy(Queue.gap(economy.queue, 5) * mult >= 3, "still time to look at them")
		end)
	end)

	T.describe("City in the save", function()
		T.it("survives, and nonsense does not", function()
			local data = ready()
			data.city.equity = 9
			Actions.buyBonus(data, "pay")
			Actions.move(data, ctx, "jazz")
			local back = Schema.migrate(data)
			T.eq(back.city.id, "jazz")
			T.eq(back.city.moves, 1)
			T.eq(back.city.equity, data.city.equity)
			T.eq(back.city.bonuses.pay, 1)
			for _, bad in
				{
					5,
					{
						id = "atlantis",
						equity = -3,
						moves = "x",
						bonuses = { luck = 3, pay = 99, start = 0 / 0 },
					},
				} :: { any }
			do
				local raw = ready()
				raw.city = bad
				local m = Schema.migrate(raw).city
				T.eq(m.id, "rock")
				T.eq(m.equity, 0)
				T.eq(m.moves, 0)
				T.truthy(City.level(m, "pay") <= #config.costs)
				T.eq(City.level(m, "start"), 0)
				T.eq(m.bonuses.luck, nil)
			end
		end)

		T.it("a save from before the cities counts what was played as played here", function()
			local old = ready()
			old.version, old.city = 4, nil
			local m = Schema.migrate(old)
			T.eq(m.city.id, "rock")
			T.eq(m.city.sessions, 900)
			T.eq(m.city.revenue, 200000)
			T.eq(count(Actions.neededGear(m, ctx)), 0, "the opening does not come back")
		end)
	end)
end
