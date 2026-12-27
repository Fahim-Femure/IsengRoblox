-- The Music Store (D37): its layout, and that cards say the same as the purchase.
local Actions = require("../src/shared/game/Actions")
local Starter = require("./lib/Starter")
local Schema = require("../src/shared/save/Schema")
local Store = require("../src/shared/store/Store")
local plot = require("../src/shared/config/plot")
local shop = require("../src/shared/config/shop")
local store = require("../src/shared/config/store")
local visuals = require("../src/shared/config/deviceVisuals")

local ctx = Actions.context()

local function eachItem()
	local list = {}
	for _, section in store.sections do
		for _, item in section.items do
			table.insert(list, { item = item, section = section })
		end
	end
	return list
end

local function find(id)
	for _, entry in eachItem() do
		if entry.item.id == id then
			return entry.item
		end
	end
	error("no item " .. id)
end

-- What EconomyService sends about a save.
local function playerOf(data)
	local needed = Actions.neededGear(data, ctx)
	local items, cables, list = {}, {}, {}
	for _, item in data.inventory.items do
		table.insert(items, { defId = item.defId })
	end
	for id in data.cables do
		table.insert(cables, id)
	end
	for id in ctx.shop do
		table.insert(list, { id = id, needed = needed[id] == true })
	end
	return { cash = data.cash, reputation = data.reputation, items = items, cables = cables, shop = list }
end

return function(T)
	T.describe("Store layout", function()
		T.it("sells everything in the shop except rooms, each once", function()
			local sold = {}
			for _, entry in eachItem() do
				local id = entry.item.shop
				if id then
					T.falsy(sold[id], "twice: " .. id)
					sold[id] = true
					T.eq(ctx.shop[id].refId, entry.item.ref, id)
				end
			end
			for _, entry in shop do
				T.eq(sold[entry.id] == true, entry.kind ~= "studio", entry.id)
			end
		end)

		T.it("items stand in the building, in the zone of their section or right beside it", function()
			local b = store.building
			for _, entry in eachItem() do
				local x, z = entry.item.at[1], entry.item.at[3]
				T.truthy(x > b.x0 and x < b.x1 and z > b.z0 and z < b.z1, entry.item.id)
				local within = false
				for _, zone in entry.section.zones do
					within = within
						or x >= zone[1]
							and x <= zone[1] + zone[3]
							and z >= zone[2]
							and z <= zone[2] + zone[4]
				end
				T.truthy(within, entry.item.id .. " in " .. entry.section.id)
				T.eq(Store.sectionAt(x, z).id, entry.section.id)
				T.eq(Store.sectionOf(entry.item.id).id, entry.section.id)
				T.eq(Store.nearest(x, z).id, entry.item.id)
			end
		end)

		T.it("the cashier has everything in one list, and stands clear of the way in", function()
			local all = Store.tabs(true)[1]
			T.eq(all.id, Store.ALL)
			local count = 0
			for _, section in store.sections do
				count += #section.items
			end
			T.eq(#all.items, count)
			T.eq(#Store.tabs(true), #store.sections + 1)
			T.eq(#Store.tabs(false), #store.sections, "only at the counter")
			local c = store.cashier
			T.truthy(Store.contains(c.x, c.z, 0))
			T.truthy(math.abs(c.x - store.door[1]) > 8, "beside the door, not in it")
			T.truthy(c.z - store.door[2] < 10, "the first thing one sees")
		end)

		T.it("the lot lies past the plots and turns the way the street runs", function()
			local halfRow = (3 * plot.size[1] + 2 * plot.plotGap) / 2
			T.truthy(Store.FRONT < -halfRow)
			for _, p in { { 0, 0 }, { 32, 6 }, { 64, 64 } } do
				local wx, wz = Store.toWorld(p[1], p[2])
				T.truthy(wx <= Store.FRONT, "behind its front")
				local x, z = Store.toLot(wx, wz)
				T.near(x, p[1])
				T.near(z, p[2])
			end
			local _, middle = Store.toWorld(32, 0)
			T.eq(middle, 0, "centred on the street")
		end)

		T.it("contains: the lot and its margin, not the street", function()
			T.truthy(Store.contains(store.arrive[1], store.arrive[2], 0))
			T.truthy(Store.contains(-3, 10, 4))
			T.falsy(Store.contains(32, -5, 4))
			T.eq(Store.sectionAt(32, 26), nil, "the aisle belongs to nobody")
			T.eq(Store.sectionFor(32, 26), nil)
			T.eq(Store.sectionFor(54, 50), nil, "the way into the Instrument Hall")
			T.eq(Store.sectionFor(find("synth").at[1], find("synth").at[3]).id, "keys")
		end)
	end)

	T.describe("The Instrument Hall", function()
		T.it("has a place for all of them, inside its walls, off the way along the right side", function()
			local hall, n = store.hall, 0
			for _, entry in eachItem() do
				local item = entry.item
				if item.kind then
					n += 1
					local half = visuals[item.ref].size[1] * item.scale / 2
					T.truthy(item.at[1] - half > hall.x0 + 1.4, item.id .. " in the left wall")
					T.truthy(item.at[1] + half < hall.x1 - 4, item.id .. " in the way")
					T.truthy(item.at[3] > hall.z0 and item.at[3] < hall.z1, item.id)
				end
			end
			T.eq(n, 50 + 4 + 12)
			T.eq(#store.signs, 15)
			for _, sign in store.signs do
				T.truthy(sign.at[1] - sign.width / 2 > hall.x0 + 1, sign.name)
			end
		end)

		T.it("nothing stands in something else, and the rows have room between them", function()
			local list = {}
			for _, entry in eachItem() do
				if entry.item.at[3] > store.hall.z0 then
					local v = visuals[entry.item.ref]
					local k = if entry.item.kind then entry.item.scale else entry.item.scale / v.scale
					table.insert(list, { item = entry.item, w = v.size[1] * k, d = v.size[3] * k })
				end
			end
			for i, a in list do
				for j = i + 1, #list do
					local b = list[j]
					local dx = math.abs(a.item.at[1] - b.item.at[1]) - (a.w + b.w) / 2
					local dz = math.abs(a.item.at[3] - b.item.at[3]) - (a.d + b.d) / 2
					T.truthy(dx > 0.1 or dz > 4, a.item.id .. " and " .. b.item.id)
				end
			end
		end)

		T.it("a panel has each kind in one row, the first one before the better ones", function()
			for _, section in store.sections do
				local seen, before, level = {}, nil, 0
				for _, item in section.items do
					local group = item.group or "all"
					if group ~= before then
						T.falsy(seen[group], section.id .. ": " .. group .. " twice")
						seen[group], before, level = true, group, -1
					end
					T.truthy((item.level or 0) >= level, item.id)
					level = item.level or 0
				end
			end
		end)

		T.it("every card says what the thing is good for", function()
			for _, entry in eachItem() do
				local gain = Store.gain(entry.item)
				T.truthy(gain and #gain >= 6 and #gain <= 22, entry.item.id)
			end
			T.eq(Store.gain(find("guitar_hall")), "+20% Cash")
			T.eq(Store.gain(find("mic_dynamic")), "+2% Cash")
			T.eq(Store.gain(find("mixer_8ch")), "8 inputs")
		end)
	end)

	T.describe("Store.stateOf", function()
		T.it("can be bought exactly when the purchase goes through", function()
			for _, cash in { 0, 60, 119, 400, 5000 } do
				for _, reputation in { 0, 3, 8, 20 } do
					for _, entry in eachItem() do
						local item = entry.item
						if item.shop then
							local data = Starter.furnished(ctx)
							data.city.sessions = 1
							data.cash, data.reputation = cash, reputation
							local state = Store.stateOf(item, playerOf(data))
							local price = Store.price(item, playerOf(data))
							local result = Actions.buy(data, ctx, item.shop)
							T.eq(state == "buy" or state == "needed", result ~= nil, item.id .. " " .. state)
							if result then
								T.eq(result.cost, price, item.id)
							end
						end
					end
				end
			end
		end)

		T.it(
			"the price of several is what the server asks for, and so is whether they can be paid",
			function()
				local data = Schema.template()
				data.cash, data.reputation, data.city.sessions = 100000, 200, 1
				for _, section in store.sections do
					for _, item in section.items do
						for _, count in { 1, 2, 7 } do
							local price = Actions.price(data, ctx, item.shop or "", count)
							if price then
								local player = playerOf(data)
								T.eq(Store.price(item, player, count), price, item.id .. " x" .. count)
								T.eq(
									Store.stateOf(item, player, nil, count),
									if price > data.cash then "short" else "buy",
									item.id .. " x" .. count
								)
							end
						end
					end
				end
			end
		)

		T.it("the first gear is marked until it is bought", function()
			local data = Schema.template()
			Actions.claim(data, ctx, 0)
			local mic = find("mic_dynamic")
			T.eq(Store.stateOf(mic, playerOf(data)), "needed")
			T.eq(Store.note(mic, playerOf(data), "needed"), "For your first client")
			Actions.buy(data, ctx, mic.shop)
			T.eq(Store.stateOf(mic, playerOf(data), "mic_dynamic"), "bought")
			T.eq(Store.note(mic, playerOf(data), "bought"), "You own 1")
			T.truthy(Store.stateOf(mic, playerOf(data)) ~= "needed")
		end)

		T.it("premium cables are bought once, some things not at all yet", function()
			local data = Starter.furnished(ctx)
			data.cash, data.reputation, data.city.sessions = 500, 5, 1
			local cable = find("xlr_premium")
			T.eq(Store.amount(cable, 6), 1, "a cable is bought once")
			T.eq(Store.price(cable, playerOf(data), 6), Store.price(cable, playerOf(data)))
			T.eq(Store.stateOf(cable, playerOf(data)), "buy")
			T.eq(Store.note(cable, playerOf(data), "buy"), "You own 0")
			Actions.buy(data, ctx, cable.shop)
			T.eq(Store.stateOf(cable, playerOf(data)), "owned")
			T.eq(Store.note(cable, playerOf(data), "owned"), "Used on every cable")
			local later = { id = "x", name = "x", use = "", at = { 0, 0, 0 }, turn = 0, scale = 1 }
			T.eq(Store.stateOf(later, playerOf(data)), "soon")
			T.eq(Store.price(later, playerOf(data)), 0)
		end)

		T.it("locked items still show their price", function()
			local data = Starter.furnished(ctx)
			local mixer = find("mixer_4ch")
			T.eq(Store.stateOf(mixer, playerOf(data)), "locked")
			T.eq(Store.note(mixer, playerOf(data), "locked"), "Price 400")
			T.eq(Store.minReputation(mixer), 8)
			T.eq(Store.withCommas(1234567), "1,234,567")
		end)
	end)
end
