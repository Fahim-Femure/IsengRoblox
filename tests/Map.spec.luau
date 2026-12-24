-- The builders of the server, run on Roblox's own types without Roblox (tests/lib/Offline): every plot at every
-- stage, the town and the store. Catches wrong properties and types, and keeps an eye on the number of parts.
local roblox = require("@lune/roblox")

local Offline = require("./lib/Offline")

local env = Offline.new()
local Actions = env.require("shared/game/Actions")
local Admin = env.require("shared/admin/Admin")
local PlotBuilder = env.require("server/lib/PlotBuilder")
local Route = env.require("shared/clients/Route")
local Schema = env.require("shared/save/Schema")
local plot = env.require("shared/config/plot")
local ctx = Actions.context()

local PLOT_PARTS = 1500 -- a plot with all five rooms full of gear, without imported models

local function folder()
	return roblox.Instance.new("Folder")
end

local function plotWith(rooms, perks, index)
	local data = Schema.template()
	Actions.claim(data, ctx, index or 1)
	for _ = 2, rooms do
		Admin.openRooms(data, ctx, false)
	end
	Admin.furnish(data, ctx)
	local world = folder()
	local owner = { Name = "Owner", DisplayName = "Owner", UserId = 1 }
	PlotBuilder.build(owner, index or 1, data, ctx, world, perks or {})
	return Offline.parts(world), world
end

-- World position of a plot point.
local function worldOf(index, p)
	local at = PlotBuilder.plotFrame(index) * roblox.Vector3.new(plot.size[1] - p.x, 0, p.z)
	return at.X, at.Z
end

return function(T)
	T.describe("Building a plot", function()
		T.it("works at every stage, with passes and without, within its parts", function()
			for rooms = 1, 5 do
				for _, perks in { {}, { vip = true, slot = true } } do
					local parts = plotWith(rooms, perks)
					T.truthy(#parts > 100)
					T.truthy(#parts < PLOT_PARTS, rooms .. " rooms: " .. #parts .. " parts")
				end
			end
		end)

		T.it("there is something to sit on under every seat of the Green Room", function()
			for index = 0, 5 do
				local parts = plotWith(1, { slot = true }, index)
				for place = 1, #plot.lounge.places do
					for member = 1, Route.SEATS do
						local x, z = worldOf(index, (Route.queue(place, member)))
						local found = false
						for _, p in parts do
							if p.name == "SofaCushion" or p.name == "StoolSkin" then
								local dx, dz = p.at[1] - x, p.at[3] - z
								found = found or math.sqrt(dx * dx + dz * dz) < 0.4
							end
						end
						T.truthy(found, string.format("plot %d, place %d, seat %d", index, place, member))
					end
				end
			end
		end)

		T.it("nothing solid stands where clients walk to their seats", function()
			local parts = plotWith(2, { slot = true })
			local way = Route.approach(1, 1)
			for place = 1, #plot.lounge.places do
				local before = nil
				local list = Route.toQueue(way[1], place, way)
				for i = 1, #list - 1 do
					local p = list[i]
					for t = 0, if before then 1 else -1, 0.1 do
						local x, z = worldOf(
							1,
							{ x = before.x + (p.x - before.x) * t, z = before.z + (p.z - before.z) * t }
						)
						for _, part in parts do
							local high = part.at[2] + part.size[2] / 2
							if part.solid and high > 1 and part.at[2] - part.size[2] / 2 < 4 then
								-- Good enough for what stands square: half of the longer side.
								local off = math.max(math.abs(part.at[1] - x), math.abs(part.at[3] - z))
								local size = math.min(part.size[1], part.size[3]) / 2
								T.truthy(off > size, "place " .. place .. ": " .. part.name)
							end
						end
					end
					before = p
				end
			end
		end)

		T.it("a free plot has its sign", function()
			for index = 0, 5 do
				local world = folder()
				PlotBuilder.buildVacant(index, world)
				local vacant = world:FindFirstChild("Vacant_" .. index)
				T.truthy(vacant:FindFirstChild("Sign"))
				T.eq(vacant:GetAttribute("Index"), index)
			end
		end)
	end)

	T.describe("The landmarks", function()
		T.it("are all different, none is in anybody's way, and none is too much for a phone", function()
			local Landmarks = env.require("server/lib/Landmarks")
			local world = folder()
			Landmarks.build(-400, 400, 170, world)
			local seen, total = {}, 0
			for _, landmark in world:GetChildren() do
				local parts = Offline.parts(landmark)
				T.truthy(#parts >= 15 and #parts <= 110, landmark.Name .. ": " .. #parts .. " parts")
				total += #parts
				T.falsy(seen[landmark.Name], landmark.Name)
				seen[landmark.Name] = true
				local top = 0
				for _, p in parts do
					T.falsy(p.solid, landmark.Name)
					top = math.max(top, p.at[2] + p.size[2] / 2)
				end
				T.truthy(top > 20, landmark.Name .. " can be seen over the trees")
			end
			T.eq(#world:GetChildren(), Landmarks.COUNT)
			T.truthy(Landmarks.COUNT >= 24)
			T.truthy(total < 1400, total .. " parts")
		end)
	end)

	T.describe("The town", function()
		local world = folder()
		env.require("server/lib/Scenery").build(world)
		env.require("server/lib/StoreBuilder").build(world)
		for index = 0, 5 do
			PlotBuilder.buildVacant(index, world)
		end
		local parts = Offline.parts(world)

		local edge = { x0 = math.huge, x1 = -math.huge, z0 = math.huge, z1 = -math.huge }
		local walls = {}
		for _, p in parts do
			if p.name == "Boundary" then
				table.insert(walls, p)
			end
		end

		T.it("is not more than a phone can take", function()
			T.truthy(#parts > 500)
			T.truthy(#parts < 7000, #parts .. " parts")
		end)

		T.it("has a wall on every side that nobody jumps over, without a gap at the corners", function()
			T.eq(#walls, 4)
			for _, p in walls do
				T.truthy(p.solid and p.clear == 1)
				T.truthy(p.at[2] + p.size[2] / 2 > 100, "too high")
				T.truthy(p.at[2] - p.size[2] / 2 < 0, "from below the ground")
				if p.size[1] > p.size[3] then
					edge.z0, edge.z1 = math.min(edge.z0, p.at[3]), math.max(edge.z1, p.at[3])
				else
					edge.x0, edge.x1 = math.min(edge.x0, p.at[1]), math.max(edge.x1, p.at[1])
				end
			end
			for _, p in walls do
				if p.size[1] > p.size[3] then
					T.truthy(p.at[1] - p.size[1] / 2 <= edge.x0 and p.at[1] + p.size[1] / 2 >= edge.x1)
				else
					T.truthy(p.at[3] - p.size[3] / 2 <= edge.z0 and p.at[3] + p.size[3] / 2 >= edge.z1)
				end
			end
		end)

		-- What a player can stand on near the ground: solid parts and terrain.
		local floors, holes = {}, {}
		for _, p in parts do
			local top = p.at[2] + p.size[2] / 2
			if
				p.solid
				and p.name ~= "Boundary"
				and top > -0.6
				and top < 1.6
				and p.size[1] * p.size[3] > 12
			then
				table.insert(floors, { cf = roblox.CFrame.new(table.unpack(p.at)), size = p.size })
			end
		end
		for _, t in env.terrain do
			if t.shape == "Block" then
				local size = { t.size.X, t.size.Y, t.size.Z }
				table.insert(
					if t.material == "Air" then holes else floors,
					{ cf = t.cf, size = size, terrain = true }
				)
			end
		end
		local function over(list, x, z, terrain)
			for _, f in list do
				if terrain == nil or f.terrain ~= terrain then
					local at = f.cf:PointToObjectSpace(roblox.Vector3.new(x, f.cf.Y, z))
					if
						math.abs(at.X) <= f.size[1] / 2
						and math.abs(at.Y) <= f.size[2] / 2
						and math.abs(at.Z) <= f.size[3] / 2
					then
						return f.name or true
					end
				end
			end
			return false
		end

		T.it("has ground everywhere inside the wall", function()
			for x = edge.x0 + 5, edge.x1 - 5, 5.3 do
				for z = edge.z0 + 5, edge.z1 - 5, 5.3 do
					-- Terrain that was taken out again does not carry anybody.
					local carried = if over(holes, x, z) then over(floors, x, z, true) else over(floors, x, z)
					T.truthy(carried, string.format("a hole at %.0f, %.0f", x, z))
				end
			end
		end)

		T.it("nothing solid stands on the way from a station to the plots", function()
			local solid = {}
			for _, p in parts do
				local low, high = p.at[2] - p.size[2] / 2, p.at[2] + p.size[2] / 2
				if
					p.solid
					and p.name ~= "Boundary"
					and high > 1.5
					and low < 4
					and p.name ~= "StationDark"
				then
					table.insert(
						solid,
						{ cf = roblox.CFrame.new(table.unpack(p.at)), size = p.size, name = p.name }
					)
				end
			end
			for index = 0, 5 do
				for side = 1, 2 do
					local way = Route.approach(index, side)
					for i = 2, #way do
						for t = 0, 1, 0.05 do
							local a, b = way[i - 1], way[i]
							local x, z =
								worldOf(index, { x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t })
							T.falsy(
								over(solid, x, z),
								string.format("plot %d side %d: %s", index, side, tostring(over(solid, x, z)))
							)
						end
					end
				end
			end
		end)

		T.it("a rented plot takes the place of its park", function()
			local rented = folder()
			local data = Schema.template()
			Actions.claim(data, ctx, 2)
			local owner = { Name = "Owner", DisplayName = "Owner", UserId = 1 }
			PlotBuilder.build(owner, 2, data, ctx, rented, {})
			for _, p in Offline.parts(rented) do
				T.falsy(p.group == "Park", "no park on it")
			end
		end)
	end)
end
