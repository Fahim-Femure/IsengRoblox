-- The inventory (D63): every piece of gear has its section, the same things lie on one pile, and "Place all" puts them in
-- a room so that a band can walk in and play.
local Actions = require("../src/shared/game/Actions")
local Arrange = require("../src/shared/studio/Arrange")
local Fit = require("../src/shared/clients/Fit")
local Inventory = require("../src/shared/studio/Inventory")
local Layout = require("../src/shared/studio/Layout")
local Schema = require("../src/shared/save/Schema")
local Stage = require("../src/shared/clients/Stage")
local Starter = require("./lib/Starter")
local Stock = require("../src/shared/studio/Stock")
local Store = require("../src/shared/store/Store")
local Studios = require("../src/shared/studio/Studios")
local archetypes = require("../src/shared/config/archetypes")
local sections = require("../src/shared/config/gearSections")

local ctx = Actions.context()

-- A player who has played before, with one studio of this kind and these things.
local function owner(typeId, defIds)
	local data = Schema.template()
	data.stats.sessions, data.city.sessions = 5, 5
	data.studios[typeId] = { unlocked = true, connections = {}, x = 100, z = 60, r = 0 }
	for _, defId in defIds do
		Inventory.add(data.inventory, defId)
	end
	return data
end

-- What the server tells the client about it.
local function told(data)
	local list = {}
	for id, item in data.inventory.items do
		table.insert(list, { id = id, defId = item.defId, spot = item.spot })
	end
	return list
end

local function repeated(defId, count, list)
	for _ = 1, count do
		table.insert(list, defId)
	end
	return list
end

-- Everything in a room stands where the rules allow it.
local function allowed(T, data, studio)
	local items = Inventory.placedIn(data.inventory, studio.id)
	for i, item in items do
		local others = table.clone(items)
		table.remove(others, i)
		local ok, why = Layout.check(studio, item.defId, item.spot, others)
		T.truthy(ok, studio.id .. " " .. item.defId .. " " .. tostring(why))
	end
	return items
end

return function(T)
	T.describe("The sections of the inventory", function()
		T.it("everything one can own is in exactly one, and none is empty", function()
			local filled = {}
			local function look(defId)
				local id = Stock.sectionOf(defId)
				local known = false
				for _, section in sections do
					known = known or section.id == id
				end
				T.truthy(known, defId .. ": " .. tostring(id))
				filled[id] = true
			end
			for defId in ctx.catalog.devices do
				look(defId)
			end
			for defId in ctx.decor do
				look(defId)
			end
			for _, section in sections do
				T.truthy(filled[section.id], section.id .. " is empty")
			end
			T.eq(Stock.sectionOf("guitar_hall"), "instruments")
			T.eq(Stock.sectionOf("drum_kit"), "instruments")
			T.eq(Stock.sectionOf("mic_dynamic"), "microphones")
			T.eq(Stock.sectionOf("mixer_8ch"), "mixers")
			T.eq(Stock.sectionOf("amp_basic"), "mixers")
			T.eq(Stock.sectionOf("speaker_small"), "speakers")
			T.eq(Stock.sectionOf("power_strip_4"), "power")
			T.eq(Stock.sectionOf("rug_round"), "decor")
		end)

		T.it("the same things lie on one pile, by section and name, without what is placed", function()
			local data = owner(
				"garage_booth",
				{ "speaker_small", "mic_dynamic", "bass", "mic_dynamic", "mic_dynamic" }
			)
			data.inventory.items.i2.spot = { studio = "garage_booth", x = 10, z = 10, r = 0 }
			local piles = Stock.loose(told(data))
			T.eq(#piles, 3)
			T.eq(piles[1].defId, "bass")
			T.eq(piles[2].defId, "mic_dynamic")
			T.eq(piles[2].section, "microphones")
			T.eq(#piles[2].ids, 2)
			T.eq(piles[2].ids[1], "i4", "the oldest first")
			T.eq(piles[3].defId, "speaker_small")
			local here = Stock.placedIn(told(data), "garage_booth")
			T.eq(#here, 1)
			T.eq(here[1].id, "i2")
			T.eq(#Stock.placedIn(told(data), "band_room"), 0)
		end)
	end)

	T.describe("Selling gear (audit C14)", function()
		local function rich()
			local data = Starter.furnished(ctx)
			data.cash, data.reputation, data.city.sessions = 1e9, 1e6, 3
			return data
		end
		-- What the screen of this player knows (EconomyService).
		local function screenOf(data)
			return {
				cash = data.cash,
				reputation = data.reputation,
				items = told(data),
				cables = {},
				shop = {},
				priceCut = 0,
			}
		end

		T.it("brings half of what the last ones cost, whatever and however many", function()
			for shopId, item in ctx.shop do
				if item.kind ~= "cable" then
					local data = rich()
					data.city.id = item.city or data.city.id
					local before = data.cash
					local had = 0
					for _, one in data.inventory.items do
						had += if one.defId == item.refId then 1 else 0
					end
					local paid = assert(Actions.buy(data, ctx, shopId, 3)).cost
					T.eq(
						Store.sellPrice(item.refId, screenOf(data), 2),
						Actions.gearValue(data, ctx, item.refId, 2),
						shopId
					)
					local one = assert(Actions.sellGear(data, ctx, item.refId, 1))
					local two = assert(Actions.sellGear(data, ctx, item.refId, 2))
					T.truthy(one > two / 2, "the last one was the dearest")
					T.truthy(one + two <= paid / 2, shopId)
					T.eq(data.cash, before - paid + one + two)
					T.eq(Inventory.count(data.inventory, item.refId), had)
				end
			end
		end)

		T.it("only what stands nowhere, and not before the first session of a city", function()
			local data = rich()
			T.eq(
				select(2, Actions.sellGear(data, ctx, "mic_dynamic", 1)),
				"NOT_OWNED",
				"it stands in the garage"
			)
			T.eq(select(2, Actions.sellGear(data, ctx, "piano", 1)), "NOT_OWNED")
			T.eq(select(2, Actions.sellGear(data, ctx, "nonsense", 1)), "NOT_OWNED")
			assert(Actions.buy(data, ctx, "buy_mic_dynamic"))
			T.eq(select(2, Actions.sellGear(data, ctx, "mic_dynamic", 2)), "NOT_OWNED")
			T.eq(select(2, Actions.sellGear(data, ctx, "mic_dynamic", 0)), "NOT_OWNED")
			T.eq(select(2, Actions.sellGear(data, ctx, "mic_dynamic", -1)), "NOT_OWNED")
			data.city.sessions = 0
			local cash = data.cash
			T.eq(select(2, Actions.sellGear(data, ctx, "mic_dynamic", 1)), "SAVE_FOR_FIRST_CLIENT")
			T.eq(data.cash, cash)
			T.eq(data.inventory.items.i1.defId, "mic_dynamic", "what stands there stays")
		end)
	end)

	T.describe("Place all", function()
		T.it("puts everything in the room, on spots that are allowed", function()
			for _, kind in Studios.types do
				local list = { "drum_kit", "bass", "guitar_basic", "amp_basic", "keyboard", "mixer_8ch" }
				repeated("mic_dynamic", 3, list)
				repeated("speaker_small", 2, list)
				repeated("power_strip_4", 2, list)
				for defId in ctx.decor do
					table.insert(list, defId)
				end
				local data = owner(kind.id, list)
				local result = assert(Actions.placeAll(data, ctx, kind.id))
				T.eq(result.left, 0, kind.id)
				T.eq(result.placed, #list, kind.id)
				T.eq(#allowed(T, data, Studios.def(kind.id)), #list, kind.id)
			end
		end)

		T.it("a band finds its places, behind what it plays, and gets there from the door", function()
			for _, kind in Studios.types do
				for _, archetype in archetypes do
					local list, plays = { "mixer_8ch", "speaker_small", "power_strip_4", "power_strip_4" }, {}
					for _, item in archetype.items do
						table.insert(list, item.defId)
						table.insert(plays, item.defId)
						if item.defId == "guitar_basic" then
							table.insert(list, "amp_basic")
						end
					end
					local data = owner(kind.id, list)
					local words = kind.id .. " " .. archetype.id
					T.eq(assert(Actions.placeAll(data, ctx, kind.id)).left, 0, words)
					local studio = Studios.def(kind.id)
					local items = Inventory.placedIn(data.inventory, studio.id)
					for i, item in items do -- room to walk between any two
						local box = Layout.box(item.defId, item.spot)
						box.half, box.front, box.back = box.half + 2, box.front + 2, box.back + 2
						for j = i + 1, #items do
							local other = Layout.box(items[j].defId, items[j].spot)
							T.falsy(
								Layout.overlaps(box, other),
								words .. ": " .. item.defId .. ", " .. items[j].defId
							)
						end
					end
					local edge = Layout.WALL + 0.8
					for i, spot in Stage.spots(studio, items, plays) do
						local way = Stage.way(studio, items, spot)
						T.truthy(#way >= 1, words .. ": no way to place " .. i)
						local at = { x = studio.size[1] / 2, z = edge }
						for _, corner in way do -- not through the gear
							for _, box in Layout.obstacles(items, studio) do
								for step = 1, 19 do
									local s = step / 20
									local x, z = at.x + (corner.x - at.x) * s, at.z + (corner.z - at.z) * s
									local point =
										{ x = x, z = z, r = 0, half = 0.05, front = 0.05, back = 0.05 }
									T.falsy(
										Layout.overlaps(point, box),
										words .. ": through the gear to " .. i
									)
								end
							end
							at = corner
						end
					end
				end
			end
		end)

		T.it("mixers and speakers go into the control room, the band in front of it", function()
			for _, id in { "recording_studio", "pro_studio" } do
				local studio = Studios.def(id)
				local data =
					owner(id, { "mixer_16ch", "monitor", "monitor", "piano", "drum_kit", "mic_condenser" })
				assert(Actions.placeAll(data, ctx, id))
				for _, item in Inventory.placedIn(data.inventory, id) do
					local desk = item.defId == "mixer_16ch" or item.defId == "monitor"
					T.eq(item.spot.z < studio.control, desk, id .. " " .. item.defId)
				end
				T.truthy(Actions.roomFactor(data, ctx, id) > 1, "which is good for the signal")
			end
		end)

		T.it("one section only, if that is the one on the screen", function()
			local data = owner("band_room", { "mic_dynamic", "mic_dynamic", "speaker_small", "bass" })
			T.eq(assert(Actions.placeAll(data, ctx, "band_room", "microphones")).placed, 2)
			local here = Actions.placedDefs(data, "band_room")
			T.eq(table.concat(here, " "), "mic_dynamic mic_dynamic")
			T.eq(select(2, Actions.placeAll(data, ctx, "band_room", "microphones")), "NOTHING_LOOSE")
			T.eq(select(2, Actions.placeAll(data, ctx, "band_room", "spaceships")), "NOTHING_LOOSE")
		end)

		T.it("what stands there already stays where it is", function()
			local data = owner("band_room", { "mic_dynamic", "drum_kit", "bass" })
			assert(Actions.place(data, ctx, "i1", "band_room", 20, 20, 90))
			local before = table.clone(data.inventory.items.i1.spot)
			assert(Actions.placeAll(data, ctx, "band_room"))
			local after = data.inventory.items.i1.spot
			T.eq(after.x, before.x)
			T.eq(after.z, before.z)
			T.eq(after.r, before.r)
			allowed(T, data, Studios.def("band_room"))
		end)

		T.it("a full room takes what fits; the rest stays in the inventory", function()
			local data = owner("garage_booth", repeated("piano", 40, {}))
			local result = assert(Actions.placeAll(data, ctx, "garage_booth"))
			T.truthy(result.placed >= 4, result.placed .. " placed")
			T.eq(result.placed + result.left, 40)
			T.eq(#allowed(T, data, Studios.def("garage_booth")), result.placed)
			T.eq(select(2, Actions.placeAll(data, ctx, "garage_booth")), "NO_ROOM")
		end)

		T.it("only in a studio that is theirs", function()
			local data = owner("garage_booth", { "mic_dynamic" })
			T.eq(select(2, Actions.placeAll(data, ctx, "band_room")), "STUDIO_LOCKED")
			T.eq(select(2, Actions.placeAll(data, ctx, "nowhere")), "STUDIO_LOCKED")
			T.eq(data.inventory.items.i1.spot, nil)
		end)

		T.it("in the tutorial it does what Set up does, and what is left over as well", function()
			local function starter(extra)
				local data = Schema.template()
				data.studios.garage_booth = { unlocked = true, connections = {}, x = 100, z = 60, r = 0 }
				for _, defId in ctx.economy.firstGear do
					Inventory.add(data.inventory, defId)
				end
				for _, defId in extra do
					Inventory.add(data.inventory, defId)
				end
				return data
			end
			local a, b = starter({}), starter({ "mic_dynamic", "rug_round" })
			Actions.setUp(a, ctx)
			local result = assert(Actions.placeAll(b, ctx, "garage_booth"))
			T.eq(result.placed, #ctx.economy.firstGear + 2)
			for id, item in a.inventory.items do
				local other = b.inventory.items[id].spot
				T.near(other.x, item.spot.x, 1e-6, item.defId)
				T.near(other.z, item.spot.z, 1e-6, item.defId)
			end
			T.truthy(Actions.firstGearPlaced(b, ctx))
			T.eq(Fit.check(Actions.placedDefs(b, "garage_booth"), archetypes[1]), "OK")
		end)

		T.it("is quick, even with the largest room and more than fits", function()
			local list = {}
			for defId, def in ctx.catalog.devices do
				if def.kind == "source" then
					table.insert(list, defId)
				end
			end
			table.sort(list)
			local studio = Studios.def("pro_studio")
			local began = os.clock()
			local spots = Arrange.spots(studio, list, {})
			local took = os.clock() - began
			local count = 0
			for _ in spots do
				count += 1
			end
			T.truthy(count > 25, count .. " of " .. #list)
			-- A server stands still meanwhile. Several specs run side by side, so this is generous.
			T.truthy(took < 0.8, string.format("%.2f s for %d things", took, #list))
			local pianos = repeated("piano", 60, {})
			began = os.clock()
			Arrange.spots(Studios.def("garage_booth"), pianos, {})
			took = os.clock() - began
			T.truthy(took < 0.8, string.format("%.2f s for a room that is too small", took))
		end)
	end)
end
