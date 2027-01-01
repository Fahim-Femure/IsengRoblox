-- The gear of the special bands (M3 wave B): serial numbers no two players share, a purchase that happens
-- once or not at all, and what stands on the pedestals.
local task = require("@lune/task")

local Actions = require("../src/shared/game/Actions")
local Offline = require("./lib/Offline")
local Bands = require("../src/shared/clients/Bands")
local Collection = require("../src/shared/collection/Collection")
local Deal = require("../src/shared/collection/Deal")
local Schema = require("../src/shared/save/Schema")
local SerialBook = require("../src/server/lib/SerialBook")
local UiModels = require("../src/shared/ui/UiModels")
local config = require("../src/shared/config/bands")
local plot = require("../src/shared/config/plot")
local tints = require("../src/shared/config/assetTints")

local MYTHIC = #plot.pedestals.x + 1

local function gradeOf(band)
	for _, g in config.grades do
		if g.id == band.grade then
			return g
		end
	end
	error("no grade " .. band.grade)
end

-- A data store shared by several servers. Like Roblox's, it calls the function again if another server was
-- faster. `trouble`: what the next calls do instead.
local function sharedStore()
	local store = { values = {}, versions = {}, calls = 0, trouble = {} }
	function store:UpdateAsync(key, transform)
		self.calls += 1
		local trouble = table.remove(self.trouble, 1)
		if trouble == "fail" then
			error("502: API Services rejected request")
		end
		while true do
			local seen = self.versions[key] or 0
			local value = transform(self.values[key])
			task.wait(0.001 * (self.calls % 3)) -- time for others to get in between
			if value == nil then
				return nil
			end
			if (self.versions[key] or 0) == seen then
				self.values[key] = value
				self.versions[key] = seen + 1
				if trouble == "lost answer" then
					error("504: the answer got lost")
				end
				return value
			end
		end
	end
	function store:GetAsync(key)
		return self.values[key]
	end
	return store
end

local function rich(cash)
	local data = Schema.template()
	data.cash = cash or 1e7
	return data
end

local function count(map)
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

return function(T)
	T.describe("Band gear", function()
		T.it("every band has a piece with a picture and a display", function()
			local listed, seen = UiModels.all(), {}
			local BandArt = Offline.new().require("shared/ui/BandArt")
			for _, band in config.list do
				local item, display = band.item.asset, "SM_Display_" .. band.model
				T.falsy(seen[item], band.id .. " shares its gear")
				seen[item] = true
				if band.made then -- out of plain parts (D75)
					T.truthy(BandArt.has(item) and BandArt.has(display), band.id)
				else
					T.truthy(table.find(listed, item), band.id .. " picture")
					T.truthy(tints[display], band.id .. " display")
				end
				T.eq(Bands.gearName(band.id), band.name .. " " .. band.item.word)
			end
		end)

		T.it("the very first piece costs less, if it is a rare one", function()
			local data, rare = rich(), config.grades[1]
			T.eq(Actions.bandGearCost(data, "tin_basilisk"), rare.firstPrice)
			T.truthy(rare.firstPrice < rare.price)
			T.eq(Actions.bandGearCost(data, "copper_howl"), gradeOf({ grade = "legendary" }).price)
			local before = data.cash
			assert(Actions.buyBandGear(data, "tin_basilisk", 1, 0))
			T.eq(before - data.cash, rare.firstPrice)
			T.eq(Actions.bandGearCost(data, "tin_basilisk"), rare.price, "only once")
			T.eq(Actions.bandGearCost(data, "brine_fins"), rare.price)
			T.eq(Actions.bandGearCost(data, "nobody"), nil)
			T.eq(Collection.worth("tin_basilisk"), rare.price, "it is worth no less")
		end)

		T.it("the rarer, the dearer, the fewer, and the more it is worth", function()
			local before = nil
			for _, grade in config.grades do
				local band
				for _, b in config.list do
					band = if b.grade == grade.id then b else band
				end
				local worth = Collection.worth(band.id)
				if before then
					T.truthy(grade.price > before.price, grade.id)
					T.truthy(grade.supply < before.supply, grade.id)
					T.truthy(worth / grade.price > before.worth / before.price, grade.id .. " gains more")
				end
				before = { price = grade.price, supply = grade.supply, worth = worth }
			end
			T.eq(Collection.worth("nobody"), 0)
		end)
	end)

	T.describe("SerialBook", function()
		T.it("servers that race for the last numbers never share one or go past the supply", function()
			local store = sharedStore()
			local got, soldOut, running = {}, 0, 0
			for _ = 1, 6 do -- servers
				local book = SerialBook.new(store, false)
				for _ = 1, 5 do -- players
					running += 1
					task.spawn(function()
						local serial, err = SerialBook.take(book, "tidebell", 20)
						if serial then
							T.falsy(got[serial], "number " .. serial .. " twice")
							got[serial] = true
						else
							T.eq(err, "SOLD_OUT")
							soldOut += 1
						end
						running -= 1
					end)
				end
			end
			for _ = 1, 500 do
				if running == 0 then
					break
				end
				task.wait(0.005)
			end
			T.eq(running, 0, "all answered")
			T.eq(count(got), 20)
			T.eq(soldOut, 10)
			for serial = 1, 20 do
				T.truthy(got[serial], "number " .. serial)
			end
			T.eq(SerialBook.left(SerialBook.new(store, false), "tidebell", 20), 0)
		end)

		T.it("each piece has numbers of its own", function()
			local book = SerialBook.new(sharedStore(), false)
			T.eq(SerialBook.take(book, "tidebell", 50), 1)
			T.eq(SerialBook.take(book, "copper_howl", 500), 1)
			T.eq(SerialBook.take(book, "copper_howl", 500), 2)
			T.eq(SerialBook.left(book, "copper_howl", 500), 498)
			T.eq(SerialBook.left(book, "tin_basilisk", 5000), 5000)
		end)

		T.it("a number whose answer got lost is skipped, never given out again", function()
			local store = sharedStore()
			local book = SerialBook.new(store, false)
			store.trouble = { "lost answer", "fail" }
			T.eq(select(2, SerialBook.take(book, "tidebell", 50)), "OFFLINE")
			T.eq(select(2, SerialBook.take(book, "tidebell", 50)), "OFFLINE")
			T.eq(SerialBook.take(book, "tidebell", 50), 2)
		end)

		T.it("nonsense in the store stops the sale instead of starting over at 1", function()
			for _, bad in { "12", -3, 2.5, {}, 0 / 0 } :: { any } do
				local store = sharedStore()
				store.values.tidebell = bad
				local serial, err = SerialBook.take(SerialBook.new(store, false), "tidebell", 50)
				T.eq(serial, nil, tostring(bad))
				T.eq(err, "OFFLINE")
				T.eq(SerialBook.left(SerialBook.new(store, false), "tidebell", 50), nil)
			end
		end)

		T.it("counts in memory only where that is allowed (Studio)", function()
			local store = sharedStore()
			store.trouble = { "fail", "fail", "fail" }
			local book = SerialBook.new(store, true)
			T.eq(SerialBook.take(book, "tidebell", 2), 1)
			T.eq(SerialBook.take(book, "tidebell", 2), 2)
			T.eq(select(2, SerialBook.take(book, "tidebell", 2)), "SOLD_OUT")
		end)
	end)

	T.describe("Deal", function()
		local function counter()
			local n = 0
			return function()
				n += 1
				return n, nil
			end, function()
				return n
			end
		end

		T.it("takes the Cash and hands over the piece, once per visit", function()
			local data = rich(200000)
			local deal = Deal.new("copper_howl")
			local take, taken = counter()
			local key, err, cost = Deal.buy(deal, 0, 99, function()
				return data
			end, take)
			T.eq(err, nil)
			T.eq(key, "copper_howl_1")
			T.eq(cost, gradeOf({ grade = "legendary" }).price)
			T.eq(data.cash, 200000 - cost)
			T.eq(data.collection.items[key].serial, 1)
			T.eq(data.collection.items[key].at, 99)
			data.cash = 1e9
			T.eq(
				select(
					2,
					Deal.buy(deal, 0, 99, function()
						return data
					end, take)
				),
				"ONE_PER_VISIT"
			)
			T.eq(taken(), 1, "no number wasted")
			T.eq(data.cash, 1e9)
		end)

		-- The first piece is cheaper; these players have one already.
		local function collector(cash)
			local data = rich(cash)
			Collection.add(data.collection, "willow_bench", 9, 0)
			return data
		end

		T.it("two requests at the same time buy one", function()
			local data = collector()
			local deal = Deal.new("tin_basilisk")
			local before, answers = data.cash, {}
			local serial = 0
			for _ = 1, 2 do
				task.spawn(function()
					local key, err = Deal.buy(deal, 0, 0, function()
						return data
					end, function()
						serial += 1
						local mine = serial
						task.wait(0.01)
						return mine, nil
					end)
					table.insert(answers, key or err)
				end)
			end
			task.wait(0.05)
			table.sort(answers)
			T.eq(table.concat(answers, " "), "BAD_STATE tin_basilisk_1")
			T.eq(count(data.collection.items), 2)
			T.eq(data.cash, before - gradeOf({ grade = "rare" }).price)
		end)

		T.it("costs nothing if there is no number, no Cash, or the player is gone", function()
			local price = gradeOf({ grade = "rare" }).price
			local function try(data, take, later)
				local deal = Deal.new("tin_basilisk")
				local asked = 0
				local key, err = Deal.buy(deal, 0, 0, function()
					asked += 1
					return if asked > 1 and later ~= nil then later or nil else data
				end, take)
				T.eq(key, nil)
				return err, deal
			end
			local data = collector(price)
			T.eq(
				try(data, function()
					return nil, "SOLD_OUT"
				end),
				"SOLD_OUT"
			)
			T.eq(data.cash, price)
			local take, taken = counter()
			T.eq(try(collector(price - 1), take), "NOT_ENOUGH_CASH")
			T.eq(taken(), 0, "the number is only taken once the Cash is there")
			T.eq(try(data, take, false), "GONE", "left while the number was fetched")
			T.eq(data.cash, price)
			T.eq(try(data, take, rich()), "GONE", "came back with another save")
			local spender = collector(price)
			local err, deal = try(spender, function()
				spender.cash = 0 -- bought something else meanwhile
				return 7, nil
			end)
			T.eq(err, "NOT_ENOUGH_CASH")
			T.eq(count(spender.collection.items), 1)
			spender.cash = price
			T.truthy(
				Deal.buy(deal, 0, 0, function()
					return spender
				end, take),
				"and may try again"
			)
		end)

		T.it("is on from the arrival until a while after the session", function()
			local deal = Deal.new("tin_basilisk")
			T.truthy(Deal.isOpen(deal, 1e6))
			T.eq(Deal.secondsLeft(deal, 1e6), nil)
			Deal.played(deal, 1000)
			T.eq(Deal.secondsLeft(deal, 1000), config.offerSeconds)
			T.truthy(Deal.isOpen(deal, 1000 + config.offerSeconds - 1))
			T.falsy(Deal.isOpen(deal, 1000 + config.offerSeconds))
			T.eq(select(2, Deal.buy(deal, 1000 + config.offerSeconds, 0, rich, counter())), "GONE")
		end)
	end)

	T.describe("Collection", function()
		local function filled(...)
			local state = Collection.new()
			for i, bandId in { ... } do
				assert(Collection.add(state, bandId, i, 0))
			end
			return state
		end

		T.it("shows a piece on the first free pedestal, or the one asked for", function()
			local state = filled("tin_basilisk", "brine_fins", "copper_howl")
			local order = plot.pedestals.order
			T.eq(#order, #plot.pedestals.x)
			T.truthy(Collection.show(state, "tin_basilisk_1", nil))
			T.eq(Collection.slotOf(state, "tin_basilisk_1"), order[1])
			T.truthy(Collection.show(state, "brine_fins_2", order[2]))
			T.truthy(Collection.show(state, "copper_howl_3", nil))
			T.eq(Collection.slotOf(state, "copper_howl_3"), order[3])
			T.truthy(Collection.show(state, "copper_howl_3", order[2]), "takes the place of another")
			T.eq(Collection.slotOf(state, "brine_fins_2"), nil)
			T.eq(Collection.slotOf(state, "copper_howl_3"), order[2])
			T.eq(count(state.shown), 2, "it does not stand in two places")
			T.truthy(Collection.hide(state, "copper_howl_3"))
			T.falsy(Collection.hide(state, "copper_howl_3"))
			T.eq(count(state.shown), 1)
		end)

		T.it("the pool is for the mythical piece alone, and it for the pool", function()
			local state = filled("tidebell", "tin_basilisk")
			T.eq(select(2, Collection.show(state, "tin_basilisk_2", MYTHIC)), "WRONG_PEDESTAL")
			T.eq(select(2, Collection.show(state, "tidebell_1", 1)), "WRONG_PEDESTAL")
			T.truthy(Collection.show(state, "tidebell_1", nil))
			T.eq(Collection.slotOf(state, "tidebell_1"), MYTHIC)
		end)

		T.it("says no when everything is taken, or it is not the player's", function()
			local state = Collection.new()
			for i = 1, #plot.pedestals.x + 1 do
				local key = Collection.add(state, "tin_basilisk", i, 0)
				local ok, err = Collection.show(state, key, nil)
				T.eq(ok, i <= #plot.pedestals.x)
				T.eq(err, if ok then nil else "NO_PEDESTAL")
			end
			T.eq(select(2, Collection.show(state, "tin_basilisk_99", 1)), "NOT_OWNED")
			T.eq(Collection.add(state, "tin_basilisk", 1, 0), nil, "the same number twice")
			T.eq(Collection.add(state, "nobody", 1, 0), nil)
		end)

		T.it("lists the rarest first and adds up what it is worth", function()
			local state = filled("tin_basilisk", "tidebell", "ember_turbine", "tin_basilisk")
			local names, total = {}, 0
			for _, item in Collection.list(state) do
				table.insert(names, item.key)
				total += Collection.worth(item.band)
			end
			T.eq(table.concat(names, " "), "tidebell_2 ember_turbine_3 tin_basilisk_1 tin_basilisk_4")
			T.eq(Collection.value(state), total)
		end)

		T.it("comes back from a save, without nonsense", function()
			local state = filled("tin_basilisk", "tidebell")
			Collection.show(state, "tin_basilisk_1", 4)
			local back = Collection.restore(state)
			T.eq(Collection.slotOf(back, "tin_basilisk_1"), 4)
			T.eq(count(back.items), 2)
			for _, bad in
				{
					"x",
					{ items = 3, shown = 5 },
					{ items = { a = {}, [1] = { band = "tin_basilisk", serial = 1 } }, shown = {} },
					{ items = { tin_basilisk_0 = { band = "tin_basilisk", serial = 0 } }, shown = {} },
					{ items = { x = { band = "tin_basilisk", serial = 1 } }, shown = { ["1"] = "x" } },
				} :: { any }
			do
				local fresh = Collection.restore(bad)
				T.eq(count(fresh.items), 0)
				T.eq(count(fresh.shown), 0)
			end
			local odd = filled("tin_basilisk", "tidebell")
			odd.shown = { ["1"] = "tidebell_2", ["99"] = "tin_basilisk_1", ["2"] = "gone_1" }
			T.eq(count(Collection.restore(odd).shown), 0)
			odd.shown = { ["1"] = "tin_basilisk_1", ["2"] = "tin_basilisk_1" }
			T.eq(count(Collection.restore(odd).shown), 1, "one piece, one pedestal")
		end)

		T.it("keeps pieces of bands this server does not know yet", function()
			-- While an update rolls out, older servers still run. Loading there must not cost a piece.
			local raw = { items = { rust_comet_5 = { band = "rust_comet", serial = 5, at = 1 } }, shown = {} }
			local state = Collection.restore(raw)
			T.eq(state.items.rust_comet_5.serial, 5)
			T.eq(#Collection.list(state), 0, "but it cannot be shown here")
			T.eq(Collection.value(state), 0)
			T.falsy(Collection.show(state, "rust_comet_5", 1))
		end)

		T.it("is part of the save", function()
			local data = rich()
			local key = Actions.buyBandGear(data, "moonlit_tram", 12, 34)
			T.eq(key, "moonlit_tram_12")
			T.truthy(Actions.display(data, key, 3))
			local back = Schema.migrate(data)
			T.eq(back.collection.items[key].serial, 12)
			T.eq(Collection.slotOf(back.collection, key), 3)
			T.truthy(Actions.display(data, key, 0), "0 takes it down")
			T.eq(Collection.slotOf(data.collection, key), nil)
			local old = Schema.template()
			old.version, old.collection = 4, nil
			T.eq(count(Schema.migrate(old).collection.items), 0)
		end)
	end)
end
