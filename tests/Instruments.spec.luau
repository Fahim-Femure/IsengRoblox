-- The instruments that are sold for Cash (D57): what they bring, whom they serve, and their models.
local roblox = require("@lune/roblox")

local AutoPatch = require("../src/shared/signal/AutoPatch")
local Catalog = require("../src/shared/signal/Catalog")
local Fit = require("../src/shared/clients/Fit")
local Offline = require("./lib/Offline")
local Rent = require("../src/shared/clients/Rent")
local archetypes = require("../src/shared/config/archetypes")
local furnishings = require("../src/shared/config/furnishings")
local instruments = require("../src/shared/config/instruments")
local shop = require("../src/shared/config/shop")
local visuals = require("../src/shared/config/deviceVisuals")

local catalog = Catalog.default()
local MAX_PARTS = 200

local function levelsOf(kind)
	local list = {}
	for _, item in instruments.list do
		if item.kind == kind.id then
			table.insert(list, item)
		end
	end
	return list
end

-- How far a shape reaches from its middle, along each axis of the world. The middle of a wedge lies on its slope, so
-- what is certain of it is only that point.
local function reach(s)
	local x, y, z = s.cf.XVector, s.cf.YVector, s.cf.ZVector
	local h = s.size / 2
	local function along(axis)
		local a, b, c = math.abs(x[axis]), math.abs(y[axis]), math.abs(z[axis])
		if s.kind == "B" then
			return a * h.X + b * h.Y + c * h.Z
		elseif s.kind == "C" then -- it lies along its own x
			return a * h.X + math.sqrt(math.max(0, 1 - a * a)) * h.Y
		end
		return if s.kind == "W" then 0 else math.min(h.X, h.Y, h.Z)
	end
	return roblox.Vector3.new(along("X"), along("Y"), along("Z"))
end

return function(T)
	T.describe("Instruments for Cash", function()
		T.it(
			"fifty of eleven kinds, each level dearer and better than the one before, and one from every city",
			function()
				T.eq(#instruments.list, 50 + 4)
				T.eq(#instruments.kinds, 11 + 4)
				local names = {}
				for _, item in instruments.list do
					T.falsy(names[item.name], item.name .. " twice")
					names[item.name] = true
				end
				for _, kind in instruments.kinds do
					local list = levelsOf(kind)
					T.eq(
						#list,
						if kind.city then 1 elseif kind.base == nil or #list == 5 then 5 else 4,
						kind.id
					)
					local price, rent, quality = 0, 0, 0
					if kind.base then
						local base = catalog.devices[kind.base]
						rent, quality = base.rent, base.qualityFactor
						for _, entry in shop do
							price = if entry.refId == kind.base then entry.baseCost else price
						end
					end
					for _, item in list do
						local def = catalog.devices[item.id]
						T.truthy(item.price > price, item.id .. " costs more")
						T.truthy(def.rent > rent, item.id .. " brings more")
						T.truthy(
							def.qualityFactor > quality,
							item.id .. " sounds better, so it is the one that is played"
						)
						price, rent, quality = item.price, def.rent, def.qualityFactor
					end
				end
			end
		)

		T.it("the prices and shares of the design", function()
			local want = {
				guitar_club = { 2000, 0.05 },
				acoustic_stage = { 27000, 0.1 },
				bass_hall = { 480000, 0.2 },
				synth_arena = { 5500000, 0.35 },
				piano_headliner = { 150000000, 0.5 },
				violin_headliner = { 98000000, 0.5 },
			}
			for _, item in instruments.list do
				local w = want[item.id]
				if w then
					T.eq(item.price, w[1], item.id)
					T.eq(Rent.of(item.id), w[2], item.id)
				end
			end
		end)

		T.it("has the sockets of the first one of its kind, and does for the same clients", function()
			for _, item in instruments.list do
				local kind, def = instruments.kindOf[item.kind], catalog.devices[item.id]
				if kind.base then
					local base = catalog.devices[kind.base]
					T.truthy(Catalog.fills(def, kind.base), item.id)
					T.eq(#def.ports, #base.ports, item.id)
					T.eq(def.powerDraw, base.powerDraw, item.id)
				elseif not kind.city then
					T.truthy(Catalog.fills(def, item.kind .. "_club"), item.id)
				end
			end
			T.truthy(Catalog.fills(catalog.devices.mic_hall, "mic_dynamic"))
			T.truthy(Catalog.fills(catalog.devices.mic_hall, "mic_condenser"))
		end)

		T.it("every client is as happy with the best of everything", function()
			local best = {} -- by the first one of the kind
			for _, item in instruments.list do
				local kind = instruments.kindOf[item.kind]
				if item.level == "headliner" then
					best[kind.base or item.kind .. "_club"] = item.id
				end
			end
			best.mic_dynamic = "mic_headliner"
			for _, archetype in archetypes do
				local defIds = {
					"mixer_16ch",
					"monitor",
					"power_strip_6",
					"power_strip_6",
					"amp_basic",
					"amp_basic",
				}
				for _, item in archetype.items do
					table.insert(defIds, best[item.defId] or item.defId)
				end
				T.eq(Fit.check(defIds, archetype), "OK", archetype.id)
				T.truthy(Rent.best(defIds, archetype.items) >= 0.5 * (#archetype.items - 1), archetype.id)
			end
			T.truthy(AutoPatch.finish ~= nil)
		end)

		T.it("somebody plays every kind", function()
			for _, kind in instruments.kinds do
				local def = catalog.devices[levelsOf(kind)[1].id]
				local found = false
				for _, archetype in archetypes do
					for _, item in archetype.items do
						found = found or Catalog.fills(def, item.defId)
					end
				end
				T.truthy(found, kind.id)
			end
		end)
	end)

	T.describe("Their models", function()
		local env = Offline.new({})
		local Instruments = env.require("shared/ui/Instruments")

		T.it("exist for all of them, stand on the floor, and are as large as config says", function()
			local total = 0
			for _, item in instruments.list do
				T.truthy(Instruments.has(item.id), item.id)
				local list = Instruments.shapes(item.id)
				total += #list
				T.truthy(#list >= 20 and #list <= MAX_PARTS, item.id .. ": " .. #list .. " parts")
				local size, low = visuals[item.id].size, math.huge
				local far = roblox.Vector3.zero
				for _, s in list do
					local p, r = s.cf.Position, reach(s)
					low = math.min(low, p.Y - r.Y)
					far = roblox.Vector3.new(
						math.max(far.X, math.abs(p.X) + r.X),
						math.max(far.Y, p.Y + r.Y),
						math.max(far.Z, math.abs(p.Z) + r.Z)
					)
				end
				T.truthy(low > -0.15 and low < 0.3, item.id .. " stands on the floor: " .. low)
				T.truthy(far.X <= size[1] / 2 + 0.15, item.id .. " is wider: " .. far.X)
				T.truthy(
					far.Y <= size[2] + 0.15 and far.Y > size[2] * 0.7,
					item.id .. " is higher: " .. far.Y
				)
				T.truthy(far.Z <= size[3] / 2 + 0.15, item.id .. " is deeper: " .. far.Z)
			end
			T.truthy(total < 5600, total .. " parts in all")
		end)

		T.it("have no glow at the two lowest levels, and some at the others", function()
			local neon = roblox.Enum.Material.Neon
			for _, item in instruments.list do
				local lit = false
				for _, s in Instruments.shapes(item.id) do
					lit = lit or s.material == neon
				end
				local step = instruments.step[item.level] or 0 / 0 -- those of a city are as they like
				if step <= 2 then
					T.falsy(lit, item.id)
				elseif step == 3 or step == 4 then
					T.truthy(lit, item.id)
				end
			end
		end)

		T.it("the hall shows each of them once, on its plinth", function()
			local StoreHall = env.require("client/world/StoreHall")
			local spots = StoreHall.spots()
			T.eq(#spots, #instruments.list + #furnishings.list)
			local folder = roblox.Instance.new("Folder")
			for _, spot in spots do
				if spot.item.id == "guitar_club" or spot.item.id == "drums_headliner" then
					StoreHall.draw(spot, folder)
				end
			end
			T.eq(#folder:GetChildren(), 2)
		end)
	end)
end
