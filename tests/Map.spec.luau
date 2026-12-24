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

	T.describe("Building the town", function()
		T.it("works, store included", function()
			local world = folder()
			env.require("server/lib/Scenery").build(world)
			env.require("server/lib/StoreBuilder").build(world)
			T.truthy(#Offline.parts(world) > 500)
		end)
	end)
end
