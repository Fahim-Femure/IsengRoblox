-- Cross-checks every M1 config file against the others, so a typo in data fails a test instead
-- of breaking the game at runtime.
local Catalog = require("../src/shared/signal/Catalog")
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

		T.it("studios: unique, first studio free and big enough", function()
			assertUniqueIds(T, studios, "studio")
			for _, s in studios do
				T.truthy(s.size[1] >= 20 and s.size[2] >= 20, s.id .. " size")
			end
			T.eq(studiosById.garage_booth.price, 0)
			T.eq(studiosById.garage_booth.stage, 1)
		end)

		T.it("shop: unique ids, real refs, no growth on unlocks", function()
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
				else
					T.truthy(false, item.id .. " unknown kind " .. tostring(item.kind))
				end
			end
		end)

		T.it("economy: the first gear and cables exist, numbers ordered", function()
			for _, defId in economy.firstGear do
				T.truthy(catalog.devices[defId], "first gear " .. defId)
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

		T.it("studios: another one costs more than the one before, and fits the 2-stud grid", function()
			for _, s in studios do
				T.truthy(s.again > s.price and s.growth > 1, s.id .. " price")
				T.eq(s.size[1] % 4, 0, s.id .. " width")
				T.eq(s.size[2] % 4, 0, s.id .. " depth")
				T.truthy(plot.studios[s.id], "colours of " .. s.id)
				T.truthy(plot.usual[s.id], "a usual place for " .. s.id)
			end
		end)
	end)
end
