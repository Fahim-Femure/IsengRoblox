-- The people who take pictures of a special band (D54): there before it, beside its way and never on it.
local Fans = require("../src/shared/clients/Fans")
local FloorRoute = require("../src/shared/studio/FloorRoute")
local Offline = require("./lib/Offline")
local Route = require("../src/shared/clients/Route")
local Site = require("../src/shared/plot/Site")
local Studios = require("../src/shared/studio/Studios")
local bands = require("../src/shared/config/bands")
local plot = require("../src/shared/config/plot")

local SITES = {}
for _, kind in Studios.types do
	table.insert(SITES, Site.of(kind.id, plot.usual[kind.id]))
end
local BLOCKS = Site.blocks(SITES)

local function between(p, a, b)
	local dx, dz = b.x - a.x, b.z - a.z
	local long = dx * dx + dz * dz
	local t = if long > 0 then math.clamp(((p.x - a.x) * dx + (p.z - a.z) * dz) / long, 0, 1) else 0
	return math.sqrt((a.x + dx * t - p.x) ^ 2 + (a.z + dz * t - p.z) ^ 2)
end

-- From a station to the Green Room, and from a seat in it to a studio's door.
local function toRoom(index, side)
	local station = Route.approach(index, side)
	local way = Route.toPoint(station[1], Route.lounge, station, BLOCKS)
	table.insert(way, 1, station[1])
	return way, station
end
local function toDoor(site)
	local seat = Route.queue(1)
	local way = Route.toStudio(seat, site, {}, {}, BLOCKS)
	table.insert(way, 1, seat)
	table.remove(way)
	return way
end

return function(T)
	T.describe("Fans", function()
		local function check(way, count, message)
			local spots = Fans.spots(way, count, BLOCKS)
			for i, spot in spots do
				T.truthy(
					spot.x > 0 and spot.x < plot.size[1] and spot.z > 0 and spot.z < plot.size[2],
					message
				)
				local nearest = math.huge
				for j = 2, #way do
					nearest = math.min(nearest, between(spot, way[j - 1], way[j]))
				end
				T.truthy(nearest > 3, message .. ": in the way of the band")
				T.truthy(nearest < 9, message .. ": too far away for a picture")
				for _, site in SITES do
					T.falsy(Site.contains(site, spot), message .. ": in " .. site.id)
				end
				for j = 1, i - 1 do
					local dx, dz = spots[j].x - spot.x, spots[j].z - spot.z
					T.truthy(dx * dx + dz * dz > 7, message .. ": two on one spot")
				end
				T.near(spot.look.x ^ 2 + spot.look.z ^ 2, 1, 1e-6)
			end
			return #spots
		end

		T.it("the rarer the band, the more of them", function()
			local before = 0
			for _, grade in bands.grades do
				local n = Fans.count(grade.id)
				T.truthy(n > before, grade.id)
				before = n
			end
			T.eq(Fans.count("common"), 0)
		end)

		T.it("line the way from every station to the Green Room", function()
			for index = 0, plot.plotsPerServer - 1 do
				for side = 1, 2 do
					local way = toRoom(index, side)
					for _, grade in bands.grades do
						local wanted = Fans.count(grade.id)
						local n = check(way, wanted, string.format("plot %d side %d", index, side))
						T.truthy(n >= wanted - 1, n .. " of " .. wanted .. " find a place")
					end
				end
			end
		end)

		T.it("and the way from there to every studio", function()
			for _, site in SITES do
				local n = check(toDoor(site), 10, site.id)
				T.truthy(n >= 5, site.id .. ": " .. n)
			end
		end)

		T.it("walk round the houses, and home again from anywhere", function()
			local way, station = toRoom(1, 1)
			local spots = Fans.spots(way, 10, BLOCKS)
			local door = Fans.spots(toDoor(SITES[5]), 10, BLOCKS)
			local function clear(from, list, message)
				for _, p in list do
					for _, site in SITES do
						T.truthy(
							FloorRoute.isClear(from, p, { Site.box(site, -0.2) }),
							message .. " " .. site.id
						)
					end
					from = p
				end
			end
			for i, spot in spots do
				clear(station[1], Route.toPoint(station[1], spot, station, BLOCKS), "to a spot")
				local on = door[(i - 1) % #door + 1]
				clear(spot, Route.toPoint(spot, on, station, BLOCKS), "on to the studio")
				local back = Route.home(on, station, BLOCKS)
				clear(on, back, "home")
				T.near(back[#back].x, station[1].x)
			end
		end)

		T.it("hold the phone upright before their face, and only then", function()
			local roblox = require("@lune/roblox")
			local Pose = Offline.new().require("client/world/Pose")
			local rest = roblox.CFrame.new(0.75, 1.7, 0) * roblox.CFrame.Angles(0.64, 0, 0)
			local down = Pose.at(0, 0, 3, false, nil, nil, 0).Phone * rest
			T.truthy(down.Y < 2.2, "at their side")
			local up = Pose.at(0, 0, 3, false, nil, nil, 1).Phone * rest
			T.truthy(up.Y > 3.9 and up.Y < 5, "at the height of the face: " .. up.Y)
			T.truthy(up.Z < -1 and math.abs(up.X) < 0.6, "in front of it: " .. up.X .. " " .. up.Z)
			T.truthy(math.abs(up.UpVector.Y) > 0.97, "upright")
			T.truthy(math.abs(up.LookVector.Z) > 0.85, "towards the band")
		end)

		T.it("are in their places before the band comes by", function()
			local env = Offline.new()
			env.services.Workspace = require("@lune/roblox").Instance.new("Folder")
			local Crowd = env.require("server/lib/FanCrowd")
			local Figures = env.require("server/lib/ClientFigures")
			local npcs = env.require("shared/config/npcs")
			for side = 1, 2 do
				local way = toRoom(1, side)
				local star = Figures.new(1, npcs[1], side)
				local crowd = Crowd.new(1, "mythical", npcs, star, side, way, BLOCKS)
				T.truthy(crowd.count >= 9)
				local speed = plot.visitors.speed
				for i, figure in crowd.figures do
					local last = figure.walk.points[#figure.walk.points]
					-- When the band passes the point of its way that is nearest to this one.
					local gone, when, nearest = 0, 0, math.huge
					for j = 2, #way do
						local a, b = way[j - 1], way[j]
						local long = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
						local d = between(last, a, b)
						if d < nearest then
							nearest = d
							local t = ((last.x - a.x) * (b.x - a.x) + (last.z - a.z) * (b.z - a.z))
								/ (long * long)
							when = gone + math.clamp(t, 0, 1) * long
						end
						gone += long
					end
					local passes = 1000 + Crowd.AHEAD + when / speed
					T.truthy(
						Figures.arrivesAt(figure) < passes,
						string.format(
							"side %d, number %d: %.1f after %.1f",
							side,
							i,
							Figures.arrivesAt(figure),
							passes
						)
					)
					T.eq(figure.watches, star.id)
				end
				Crowd.leave(crowd, BLOCKS)
				T.eq(#crowd.figures, 0)
			end
		end)
	end)
end
