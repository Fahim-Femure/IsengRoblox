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
local Site = env.require("shared/plot/Site")
local plot = env.require("shared/config/plot")
local ctx = Actions.context()

local PLOT_PARTS = 2850 -- a plot with all five kinds of studio full of gear, without imported models
local SHELL_PARTS = 300 -- one studio, without gear

local function folder()
	return roblox.Instance.new("Folder")
end

local function plotWith(rooms, perks, index)
	local data = Schema.template()
	Actions.claim(data, ctx, index or 1)
	for _ = 1, rooms do
		Admin.openRooms(data, ctx, false)
	end
	Admin.furnish(data, ctx)
	local world = folder()
	local owner = { Name = "Owner", DisplayName = "Owner", UserId = 1 }
	PlotBuilder.build(owner, index or 1, data, ctx, world, perks or {})
	return Offline.parts(world), world, data, owner
end

-- World position of a plot point.
local function worldOf(index, p)
	local at = PlotBuilder.plotFrame(index) * roblox.Vector3.new(plot.size[1] - p.x, 0, p.z)
	return at.X, at.Z
end

return function(T)
	T.describe("Building a plot", function()
		T.it("works at every stage, with passes and without, within its parts", function()
			for rooms = 0, 5 do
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
			local parts, _, data = plotWith(2, { slot = true })
			local way = Route.approach(1, 1)
			for place = 1, #plot.lounge.places do
				local before = nil
				local list = Route.toQueue(way[1], place, way, Site.blocks(Site.list(data.studios)))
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

		T.it("studios stand where plot/Site says, doors and all", function()
			for index = 0, 5, 5 do
				local frame = PlotBuilder.plotFrame(index)
				for r = 0, 270, 90 do
					local site = Site.of("band_room", { x = 80, z = 100, r = r })
					local sframe = PlotBuilder.studioFrame(frame, site)
					for _, p in { { x = 0, z = 0 }, { x = 30, z = 4 } } do
						local on = Site.toPlot(site, p)
						local x, z = worldOf(index, on)
						local at = sframe * roblox.Vector3.new(site.w - p.x, 0, p.z)
						T.near(at.X, x, 1e-3)
						T.near(at.Z, z, 1e-3)
					end
					local out = Site.outside(site)
					local x, z = worldOf(index, out)
					local step = PlotBuilder.doorstep(index, site)
					T.near(step.X, x, 1e-3)
					T.near(step.Z, z, 1e-3)
				end
			end
		end)

		T.it(
			"every kind of studio is a house: walls that hold, a way in, and nothing in the way of gear",
			function()
				local Shells = env.require("server/lib/Shells")
				local Studios = env.require("shared/studio/Studios")
				for _, kind in Studios.types do
					local w, d = kind.size[1], kind.size[2]
					local root = folder()
					Shells.build(roblox.CFrame.new(-w, 0, 0), Studios.def(kind.id), root)
					local parts = Offline.parts(root)
					T.truthy(#parts > 60 and #parts < SHELL_PARTS, kind.id .. ": " .. #parts .. " parts")
					for _, name in { "Walls", "Front", "Roof", "Inside" } do
						T.truthy(#root:FindFirstChild(name):GetChildren() > 0, kind.id .. " " .. name)
					end
					T.truthy(root:FindFirstChild("StudioFloor").Size.X == w)
					-- Every point of the floor where gear may stand, and the door, at the height of a player.
					local blocked = {}
					for _, p in parts do
						local cf = roblox.CFrame.new(table.unpack(p.at))
						local half = roblox.Vector3.new(p.size[1] / 2, p.size[2] / 2, p.size[3] / 2)
						local reach = half.Magnitude
						for x = 0.65, w - 0.65, 1.5 do
							for z = 0.65, d - 0.65, 1.5 do
								for _, y in { 1.2, 3.2, 5.2 } do
									local at = roblox.Vector3.new(x - w, y, z)
									-- The bass traps hang in the corners, over everything that stands there.
									local corner = y > 4 and z > d - 2 and math.abs(x - w / 2) > w / 2 - 2
									if
										(at - cf.Position).Magnitude < reach
										and p.name ~= "ControlGlass"
										and not corner
									then
										local on = cf:PointToObjectSpace(at)
										if
											math.abs(on.X) < half.X
											and math.abs(on.Y) < half.Y
											and math.abs(on.Z) < half.Z
										then
											blocked[p.name] = string.format("%.1f %.1f %.1f", x, y, z)
										end
									end
								end
							end
						end
					end
					blocked.ControlWall, blocked.ControlSill, blocked.ControlPost = nil, nil, nil
					T.eq(next(blocked), nil, kind.id .. ": something stands in the room")
					-- Nobody walks through a wall, and everybody through the door.
					local function isSolid(x, z)
						for _, p in parts do
							local on = roblox.CFrame
								.new(table.unpack(p.at))
								:PointToObjectSpace(roblox.Vector3.new(x - w, 2, z))
							if
								p.solid
								and math.abs(on.X) <= p.size[1] / 2
								and math.abs(on.Y) <= p.size[2] / 2
								and math.abs(on.Z) <= p.size[3] / 2
							then
								return true
							end
						end
						return false
					end
					for x = 0.3, w - 0.3, 0.7 do
						T.truthy(isSolid(x, d - 0.1), kind.id .. ": a hole at the back")
						local off = math.abs(x - w / 2)
						if off < 3.4 or off > 4.2 then
							T.eq(isSolid(x, 0.32), off > 4.2, kind.id .. " front at " .. x)
						end
					end
					for z = 0.3, d - 0.3, 0.7 do
						T.truthy(isSolid(0.1, z) and isSolid(w - 0.1, z), kind.id .. ": a hole at the side")
					end
				end
			end
		)

		T.it("every studio is lit from one end to the other, without a dark corner", function()
			local Shells = env.require("server/lib/Shells")
			local Studios = env.require("shared/studio/Studios")
			for _, kind in Studios.types do
				local w, d = kind.size[1], kind.size[2]
				local root = folder()
				Shells.build(roblox.CFrame.new(-w, 0, 0), Studios.def(kind.id), root)
				local lamps = {}
				for _, inst in root:FindFirstChild("Roof"):GetDescendants() do
					if inst:IsA("PointLight") then
						T.truthy(inst.Range <= 60, "Roblox has no more")
						table.insert(lamps, inst)
					end
				end
				T.truthy(#lamps <= 8, kind.id .. ": " .. #lamps .. " lamps")
				-- Roughly what arrives at the height of a player's chest: less with every stud.
				local low, high = math.huge, 0
				for x = 1.5, w - 1.5, 3 do
					for z = 1.5, d - 1.5, 3 do
						local sum = 0
						for _, lamp in lamps do
							local away = (lamp.Parent.CFrame.Position - roblox.Vector3.new(x - w, 3, z)).Magnitude
							sum += lamp.Brightness * math.max(0, 1 - away / lamp.Range)
						end
						low, high = math.min(low, sum), math.max(high, sum)
					end
				end
				local words = string.format("%s: %.2f to %.2f", kind.id, low, high)
				T.truthy(low > 1, words)
				T.truthy(high < low * 2.4, words)
			end
		end)

		T.it("only builds again what has changed, and says what is new", function()
			local _, world, data, owner = plotWith(2)
			local plotFolder = world:FindFirstChild("1")
			local studios = plotFolder:FindFirstChild("Studios")
			local function mark()
				for _, inst in plotFolder:GetDescendants() do
					inst:SetAttribute("Seen", true)
				end
			end
			-- Every new instance, by the first folder of it that is new.
			local function new()
				local list = {}
				for _, inst in plotFolder:GetDescendants() do
					if not inst:GetAttribute("Seen") and inst.Parent:GetAttribute("Seen") then
						table.insert(list, inst.Name)
						T.truthy(inst:GetAttribute("Born"), inst.Name .. " is announced")
					end
				end
				table.sort(list)
				return table.concat(list, " ")
			end
			local function build()
				PlotBuilder.build(owner, 1, data, ctx, world, {})
			end
			mark()
			build()
			T.eq(new(), "", "nothing changed")
			data.cash = 1e9
			local built = Actions.build(data, ctx, "garage_booth", { x = 60, z = 110, r = 90 })
			build()
			T.contains(string.split(new(), " "), built.studioId)
			T.falsy(string.find(new(), "GreenRoom") or string.find(new(), "Ground"), new())
			mark()
			-- A piece of gear that moves is still the same piece.
			local itemId, item = next(data.inventory.items)
			local model =
				studios:FindFirstChild(item.spot.studio):FindFirstChild("Items"):FindFirstChild(itemId)
			local body = model:FindFirstChild("Body")
			local before = body.CFrame.Position
			item.spot.x += 1
			build()
			T.eq(new(), "")
			T.near((body.CFrame.Position - before).Magnitude, 1, 1e-3)
			-- New gear is announced, also in a studio that was announced itself; what is put away does not vanish.
			local extra = Actions.buy(data, ctx, "buy_poster_band").itemId
			T.truthy(Actions.place(data, ctx, extra, built.studioId, 12, 23, 0))
			build()
			T.eq(new(), extra)
			mark()
			Actions.unplace(data, ctx, extra)
			build()
			T.truthy(world:FindFirstChild("Leaving"):FindFirstChild(extra))
			-- A studio that moves is put up again where it stands now; the others are left alone.
			T.truthy(Actions.relocate(data, built.studioId, { x = 100, z = 110, r = 0 }, false))
			build()
			T.contains(string.split(new(), " "), built.studioId)
			T.falsy(string.find(new(), "practice_room") == 1, new())
			Actions.sell(data, built.studioId, false)
			build()
			T.eq(studios:FindFirstChild(built.studioId), nil)
			T.eq(plotFolder:FindFirstChild("Lawn"):FindFirstChild("Path_" .. built.studioId), nil)
			-- What was taken down is not just gone: every screen sees it go, without its gear.
			local leaving = world:FindFirstChild("Leaving")
			local gone = leaving:FindFirstChild(built.studioId)
			T.truthy(gone:FindFirstChild("Walls"))
			T.eq(gone:FindFirstChild("Items"), nil)
		end)

		T.it("whoever comes back finds the plot as it was; a new player sees it grow", function()
			local function sections(rooms)
				local _, world = plotWith(rooms)
				return world:FindFirstChild("1")
			end
			for _, inst in sections(2):GetDescendants() do
				T.eq(inst:GetAttribute("Born"), nil, inst.Name)
			end
			T.truthy(sections(0):FindFirstChild("GreenRoom"):GetAttribute("Born"))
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
			-- More of them since the street got its new style (D58), but without textures, and with no more shadows than
			-- before. If it is too much, config/town says how far apart the seams, tiles and level marks lie.
			T.truthy(#parts > 500)
			T.truthy(#parts < 16500, #parts .. " parts")
			local shadows = 0
			for _, inst in world:GetDescendants() do
				if inst:IsA("BasePart") and inst.CastShadow then
					shadows += 1
				end
			end
			T.truthy(shadows < 6800, shadows .. " shadows")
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

		-- What a player can stand on near the ground.
		local floors = {}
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
		local function over(list, x, z)
			for _, f in list do
				local at = f.cf:PointToObjectSpace(roblox.Vector3.new(x, f.cf.Y, z))
				if
					math.abs(at.X) <= f.size[1] / 2
					and math.abs(at.Y) <= f.size[2] / 2
					and math.abs(at.Z) <= f.size[3] / 2
				then
					return f.name or true
				end
			end
			return false
		end

		T.it("has ground everywhere inside the wall", function()
			for x = edge.x0 + 5, edge.x1 - 5, 5.3 do
				-- The stripes of the lawns are many: only those at this x.
				local here = {}
				for _, f in floors do
					if math.abs(f.cf.X - x) <= math.max(f.size[1], f.size[3]) then
						table.insert(here, f)
					end
				end
				for z = edge.z0 + 5, edge.z1 - 5, 5.3 do
					T.truthy(over(here, x, z), string.format("a hole at %.0f, %.0f", x, z))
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
