-- Cross-checks every M1 config file against the others, so a typo in data fails a test instead
-- of breaking the game at runtime.
local Catalog = require("../src/shared/signal/Catalog")
local Inventory = require("../src/shared/studio/Inventory")
local archetypes = require("../src/shared/config/archetypes")
local decor = require("../src/shared/config/decor")
local economy = require("../src/shared/config/economy")
local plot = require("../src/shared/config/plot")
local tints = require("../src/shared/config/assetTints")
local visuals = require("../src/shared/config/deviceVisuals")
local shop = require("../src/shared/config/shop")
local studios = require("../src/shared/config/studios")
local tutorial = require("../src/shared/config/tutorial")

local catalog = Catalog.default()

local function byId(list)
	local map = {}
	for _, entry in list do
		map[entry.id] = entry
	end
	return map
end

local function assertUniqueIds(T, list, label)
	local seen = {}
	for _, entry in list do
		T.falsy(seen[entry.id], label .. " duplicate id " .. tostring(entry.id))
		seen[entry.id] = true
	end
end

local studiosById = byId(studios)
local decorById = byId(decor)

return function(T)
	T.describe("Config", function()
		T.it("device catalog (with M1 devices) is valid", function()
			local problems = Catalog.validate(catalog)
			T.eq(#problems, 0, table.concat(problems, "; "))
			T.truthy(catalog.devices.guitar_acoustic)
			T.truthy(catalog.devices.mixer_2ch)
		end)

		T.it("archetypes reference real devices and have sane numbers", function()
			assertUniqueIds(T, archetypes, "archetype")
			for _, a in archetypes do
				T.truthy(#a.items > 0, a.id .. " needs items")
				for _, item in a.items do
					T.truthy(catalog.devices[item.defId], a.id .. " unknown device " .. item.defId)
					T.truthy(item.weight > 0, a.id .. " weight")
				end
				T.truthy(a.targetSignal > 0 and a.targetSignal <= 100, a.id .. " targetSignal")
				T.truthy(a.basePay > 0 and a.sessionSeconds > 0, a.id .. " pay/duration")
				T.truthy(a.minReputation >= 0 and a.environmentTarget >= 0, a.id .. " reputation/environment")
			end
		end)

		T.it("at least one archetype is open at reputation 0", function()
			local open = false
			for _, a in archetypes do
				open = open or a.minReputation == 0
			end
			T.truthy(open)
		end)

		T.it("every device an archetype needs can be bought", function()
			local obtainable = {}
			for _, item in shop do
				if item.kind == "device" then
					obtainable[item.refId] = true
				end
			end
			for _, a in archetypes do
				for _, item in a.items do
					T.truthy(obtainable[item.defId], a.id .. " needs unobtainable " .. item.defId)
				end
			end
		end)

		T.it("studios: unique slots inside the room, valid kinds, first studio free", function()
			assertUniqueIds(T, studios, "studio")
			local validKind = { source = true, rack = true, output = true, power = true, decor = true }
			for _, s in studios do
				local seen = {}
				for _, slot in s.slots do
					T.falsy(seen[slot.id], s.id .. " duplicate slot " .. slot.id)
					seen[slot.id] = true
					T.truthy(validKind[slot.kind], s.id .. " slot kind " .. tostring(slot.kind))
					local x, z = slot.position[1], slot.position[2]
					T.truthy(
						x > 0 and x < s.size[1] and z > 0 and z < s.size[2],
						s.id .. " slot outside room " .. slot.id
					)
				end
			end
			T.eq(studiosById.garage_booth.price, 0)
			T.eq(studiosById.garage_booth.stage, 1)
		end)

		T.it("shop: unique ids, real refs, prices match studios, no growth on unlocks", function()
			assertUniqueIds(T, shop, "shop")
			for _, item in shop do
				T.truthy(item.baseCost >= 0 and item.growth >= 1, item.id .. " price/growth")
				if item.kind == "device" then
					T.truthy(catalog.devices[item.refId], item.id .. " unknown device")
				elseif item.kind == "cable" then
					T.truthy(catalog.cables[item.refId], item.id .. " unknown cable")
					T.eq(item.growth, 1, item.id .. " cables unlock once (D27 K1)")
				elseif item.kind == "decor" then
					T.truthy(decorById[item.refId], item.id .. " unknown decor")
				elseif item.kind == "studio" then
					local s = studiosById[item.refId]
					T.truthy(s, item.id .. " unknown studio")
					T.eq(item.baseCost, s.price, item.id .. " price must match studios.luau")
					T.eq(item.growth, 1)
				else
					T.truthy(false, item.id .. " unknown kind " .. tostring(item.kind))
				end
			end
		end)

		T.it("economy: the first gear fits the Garage Booth, cables exist, numbers ordered", function()
			local free: { [string]: number } = {}
			for _, slot in studiosById.garage_booth.slots do
				free[slot.kind] = (free[slot.kind] or 0) + 1
			end
			for _, defId in economy.firstGear do
				local def = catalog.devices[defId]
				T.truthy(def, "first gear " .. defId)
				local slotKind = Inventory.slotKindFor(def.kind)
				free[slotKind] = (free[slotKind] or 0) - 1
				T.truthy(free[slotKind] >= 0, "no slot left for " .. defId)
			end
			for _, id in economy.starterCables do
				T.truthy(catalog.cables[id], "starter cable " .. id)
			end
			local w = economy.weights
			T.near(w.signal + w.equipment + w.environment, 1, 1e-9, "weights sum to 1")
			T.truthy(economy.thresholds.bonus > economy.thresholds.normal)
			T.truthy(economy.satisfactionMult.max > economy.satisfactionMult.min)
			T.truthy(economy.startingCash >= 0)
		end)

		T.it("the starting Cash covers the first gear, open to everyone", function()
			local total = 0
			for _, defId in economy.firstGear do
				local found
				for _, item in shop do
					if item.kind == "device" and item.refId == defId then
						found = item
					end
				end
				T.truthy(found, defId .. " is sold")
				T.eq(found.minReputation, 0, defId .. " needs no reputation")
				total += found.baseCost
			end
			T.truthy(total <= economy.startingCash, "costs " .. total)
		end)

		T.it("npcs: unique ids, real archetypes, every M1 archetype has NPCs, colours are hex", function()
			local npcs = require("../src/shared/config/npcs")
			assertUniqueIds(T, npcs, "npc")
			local count = {}
			for _, n in npcs do
				local known = false
				for _, a in archetypes do
					known = known or a.id == n.archetypeId
				end
				T.truthy(known, n.id .. " unknown archetype " .. n.archetypeId)
				count[n.archetypeId] = (count[n.archetypeId] or 0) + 1
				for _, hex in { n.skin, n.top, n.bottom } do
					T.truthy(string.match(hex, "^#%x%x%x%x%x%x$"), n.id .. " colour " .. hex)
				end
			end
			for _, a in archetypes do
				T.truthy((count[a.id] or 0) > 0, "no NPC for " .. a.id)
			end
		end)

		T.it("decor ids unique, comfort non-negative", function()
			assertUniqueIds(T, decor, "decor")
			for _, d in decor do
				T.truthy(d.comfort >= 0, d.id)
			end
		end)

		T.it("tutorial steps reference real devices", function()
			assertUniqueIds(T, tutorial, "tutorial")
			for _, step in tutorial do
				if step.condition.defId then
					T.truthy(catalog.devices[step.condition.defId], step.id)
				end
			end
		end)

		T.it("visuals: every shop item has a model, and tints are valid colours (D31)", function()
			for _, item in shop do
				if item.kind == "device" or item.kind == "decor" then
					local v = visuals[item.refId]
					T.truthy(v, "visual for " .. item.refId)
					T.truthy(string.match(v.asset, "^SM_[%w_]+$"), item.refId .. " asset name")
					T.truthy(v.scale > 0 and v.size[1] > 0 and v.size[2] > 0 and v.size[3] > 0, item.refId)
					T.eq(v.stand ~= nil, v.standHeight ~= nil, item.refId .. " stand needs a height")
				end
			end
			for name, colours in tints do
				for suffix, colour in colours do
					T.truthy(string.match(suffix, "^_%a+%d*$"), name .. suffix)
					T.truthy(string.match(colour, "^#%x%x%x%x%x%x$"), name .. suffix .. " " .. colour)
				end
			end
		end)

		T.it("plot: parcels cover the land each stage owns, without overlap (D25)", function()
			local covered = 0
			for index, stage in plot.stages do
				local parcel = plot.parcels[index]
				covered += parcel.width
				T.truthy(parcel.x >= stage.xMin and parcel.x + parcel.width <= stage.xMax, "parcel " .. index)
				T.eq(covered, stage.xMax - stage.xMin, "land up to stage " .. index)
			end
			for _, s in studios do
				T.eq(s.size[1] % 4, 0, s.id .. " width fits the 4-stud wall modules")
				T.eq(s.size[2] % 4, 0, s.id .. " depth fits the 4-stud wall modules")
			end
		end)

		T.it("plot: every studio sits inside the land of its stage (D24-D25)", function()
			for _, s in studios do
				local place = plot.studios[s.id]
				T.truthy(place, "plot position for " .. s.id)
				local land = plot.stages[s.stage]
				local x0, z0 = place.position[1], place.position[2]
				T.truthy(x0 >= land.xMin and x0 + s.size[1] <= land.xMax, s.id .. " outside stage land (x)")
				T.truthy(z0 >= 0 and z0 + s.size[2] <= plot.size[2], s.id .. " outside plot (z)")
			end
			for index = 2, #plot.stages do
				local prev, cur = plot.stages[index - 1], plot.stages[index]
				T.truthy(
					cur.xMin <= prev.xMin and cur.xMax >= prev.xMax,
					"stage " .. index .. " must include the previous land"
				)
			end
		end)
	end)
end
