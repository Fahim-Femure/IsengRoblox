-- Clients on their way (D36): the route over the plot, where they stand, and the walk itself.
local FloorRoute = require("../src/shared/studio/FloorRoute")
local Bands = require("../src/shared/clients/Bands")
local Layout = require("../src/shared/studio/Layout")
local Route = require("../src/shared/clients/Route")
local Stage = require("../src/shared/clients/Stage")
local Store = require("../src/shared/store/Store")
local Walk = require("../src/shared/clients/Walk")
local economy = require("../src/shared/config/economy")
local plot = require("../src/shared/config/plot")
local studios = require("../src/shared/config/studios")

local booth = studios[1]

local function last(list)
	return list[#list]
end

local function same(T, a, b, message)
	T.near(a.x, b.x, 1e-6, message)
	T.near(a.z, b.z, 1e-6, message)
end

-- The line from `here` along `list` never runs through a studio except by its door.
local function checkWalls(T, here, list, message)
	local before = here
	for _, p in list do
		for t = 0, 1, 0.02 do
			local x, z = before.x + (p.x - before.x) * t, before.z + (p.z - before.z) * t
			for _, studio in studios do
				local corner = plot.studios[studio.id].position
				local dx, dz = x - corner[1], z - corner[2]
				if math.abs(dz) < 0.3 and dx > 0 and dx < studio.size[1] then
					T.truthy(
						math.abs(dx - studio.size[1] / 2) < 4,
						message .. ": through the front of " .. studio.id
					)
				end
				if dz > 0.3 and dz < studio.size[2] then
					T.truthy(
						math.abs(dx) > 0.3 and math.abs(dx - studio.size[1]) > 0.3,
						message .. ": side wall"
					)
				end
			end
		end
		before = p
	end
end

return function(T)
	T.describe("Route", function()
		T.it("station to line: along the sidewalk and through the gate", function()
			for index = 0, plot.plotsPerServer - 1 do
				for side = 1, 2 do
					local way = Route.approach(index, side)
					local list = Route.toQueue(way[1], 1, way)
					T.eq(#list, #way + 4)
					T.truthy(list[#way - 1].z < 0 and list[#way].z < 0, "on the sidewalk")
					T.eq(list[#way + 1].z, plot.visitors.yard, "through the gate")
					same(T, last(list), Route.queue(1))
					checkWalls(T, way[1], list, "plot " .. index .. " side " .. side)
				end
			end
		end)

		T.it("nobody walks over the owner's spawn point", function()
			local s = plot.zones.spawn
			local cx, cz = s.position[1] + s.size[1] / 2, s.position[2] + s.size[2] / 2
			local function check(here, list, message)
				local before = here
				for _, p in list do
					for t = 0, 1, 0.02 do
						local x, z = before.x + (p.x - before.x) * t, before.z + (p.z - before.z) * t
						local distance = math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
						T.truthy(distance > 4, string.format("%s: %.1f studs", message, distance))
					end
					before = p
				end
			end
			for side = 1, 2 do
				local station = Route.approach(1, side)
				local out = station[1]
				for i = 1, #plot.lounge.places do
					check(out, Route.toQueue(out, i, station), "to place " .. i)
					check(Route.queue(i), Route.home(Route.queue(i), station), "home from place " .. i)
				end
				for _, studio in studios do
					local way = { Route.inStudio(studio.id, { x = studio.size[1] / 2, z = 12 }) }
					check(
						out,
						Route.toStudio(out, studio.id, studio.size[1], way, station),
						"to " .. studio.id
					)
					check(
						Route.queue(1),
						Route.toStudio(Route.queue(1), studio.id, studio.size[1], way, station),
						"line to " .. studio.id
					)
					local from = { studioId = studio.id, width = studio.size[1], way = {} }
					check(way[1], Route.home(way[1], station, from), "home from " .. studio.id)
				end
			end
		end)

		T.it("from anywhere on the way it goes on, never back", function()
			local gate = plot.visitors.gates[1]
			local way = Route.approach(1, 1)
			local seat = 3 -- the front of the Green Room, the aisle, the seat
			T.eq(#Route.toQueue({ x = -8, z = 5 }, 2, way), 3 + seat, "in front of the station")
			T.eq(
				#Route.toQueue({ x = -8, z = plot.visitors.sidewalk }, 2, way),
				2 + seat,
				"just on the sidewalk"
			)
			T.eq(#Route.toQueue({ x = 60, z = plot.visitors.sidewalk }, 2, way), 2 + seat, "on the sidewalk")
			T.eq(#Route.toQueue({ x = gate, z = 10 }, 2, way), 1 + seat, "in the gate")
			T.eq(#Route.toQueue(Route.queue(2), 2, way), 1, "on the seat")
		end)

		T.it("into each studio by its door, and home again", function()
			for _, studio in studios do
				local way = { Route.inStudio(studio.id, { x = 6, z = 15 }) }
				local station = Route.approach(2, 2)
				local list = Route.toStudio(Route.queue(1), studio.id, studio.size[1], way, station)
				same(T, last(list), way[1])
				checkWalls(T, Route.queue(1), list, "into " .. studio.id)
				local back =
					Route.home(way[1], station, { studioId = studio.id, width = studio.size[1], way = {} })
				same(T, last(back), station[1])
				checkWalls(T, way[1], back, "out of " .. studio.id)
			end
		end)

		T.it("turning round half-way takes the short way home", function()
			local way = Route.approach(0, 1)
			T.eq(#Route.home({ x = 40, z = plot.visitors.sidewalk }, way), 2)
			T.eq(#Route.home({ x = -8, z = 5 }, way), 1)
			T.eq(#Route.home(Route.queue(2), way), 2 + 4)
			-- Half-way out of the station behind the Music Store.
			local long = Route.approach(3, 1)
			local home = Route.home({ x = long[2].x, z = long[2].z - 5 }, long)
			T.eq(#home, 2)
			same(T, home[2], long[1])
		end)

		T.it("plots 1 and 4 share one station behind the Music Store", function()
			-- World position of a point on a plot (PlotBuilder.plotFrame).
			local w = plot.size[1]
			local halfRow = (3 * w + 2 * plot.plotGap) / 2
			local function world(index, p)
				if index < 3 then
					return -halfRow + (w - p.x), 12 + p.z
				end
				return -halfRow + w - (w - p.x), -12 - p.z
			end
			local ax, az = world(0, Route.approach(0, 2)[1])
			local bx, bz = world(3, Route.approach(3, 1)[1])
			T.near(ax, bx)
			T.near(az, bz)
			local lotX, lotZ = Store.toLot(ax, az)
			T.falsy(Store.contains(lotX, lotZ, 6), "outside the store's lot")
			for _, case in { { 0, 2 }, { 3, 1 } } do
				local before = nil
				for _, p in Route.approach(case[1], case[2]) do
					local x, z = world(case[1], p)
					if before then
						for t = 0, 1, 0.05 do
							local lx, lz =
								Store.toLot(before[1] + (x - before[1]) * t, before[2] + (z - before[2]) * t)
							T.falsy(Store.contains(lx, lz, 1.5), "keeps off the store's lot")
						end
					end
					before = { x, z }
				end
			end
		end)

		T.it("the Green Room has a seat for everyone who may be there at once", function()
			T.eq(#plot.lounge.places, economy.queue.maxSize + 1 + 1, "the line, a special band, the pass")
			for _, archetype in Bands.directory do
				T.truthy(#(archetype.members or { 1 }) <= Route.SEATS, archetype.id .. " fits one place")
			end
			local seats = {}
			for i = 1, #plot.lounge.places do
				for member = 1, Route.SEATS do
					local p, look = Route.queue(i, member)
					for _, other in seats do
						local distance = math.sqrt((p.x - other.x) ^ 2 + (p.z - other.z) ^ 2)
						T.truthy(distance > 3.1, string.format("place %d seat %d is taken", i, member))
					end
					table.insert(seats, p)
					T.eq(math.abs(look.x) + math.abs(look.z), 1)
					T.truthy(p.x > plot.lounge.x[1] and p.x < plot.lounge.x[2])
					T.truthy(p.z > plot.lounge.z[1] and p.z < plot.lounge.z[2])
				end
			end
		end)

		T.it("the Green Room stands on land the player owns from the start, clear of the rooms", function()
			local land = plot.stages[1]
			T.truthy(plot.lounge.x[1] >= land.xMin and plot.lounge.x[2] <= land.xMax)
			for _, studio in studios do
				local x = plot.studios[studio.id].position[1]
				T.truthy(plot.lounge.x[2] < x or plot.lounge.x[1] > x + studio.size[1], studio.id)
			end
			local lobby = plot.zones.lobby
			T.truthy(plot.lounge.x[1] > lobby.position[1] + lobby.size[1])
		end)

		T.it("nobody walks through a table or a sofa on the way to a seat and back", function()
			local way = Route.approach(1, 1)
			for i = 1, #plot.lounge.places do
				for member = 1, Route.SEATS do
					local seat = Route.queue(i, member)
					local function check(list, message)
						local before = nil
						for _, p in list do
							for t = 0, if before then 1 else -1, 0.05 do
								local x, z = before.x + (p.x - before.x) * t, before.z + (p.z - before.z) * t
								for j, other in plot.lounge.places do
									local tableX = other.x + other.look[1] * 2.7
									local tableZ = other.z + other.look[2] * 2.7
									local off = math.sqrt((x - tableX) ^ 2 + (z - tableZ) ^ 2)
									T.truthy(
										off > 1.5,
										string.format("%s %d/%d: table %d", message, i, member, j)
									)
									local off2 = math.sqrt((x - other.x) ^ 2 + (z - other.z) ^ 2)
									T.truthy(
										off2 > 1.5,
										string.format("%s %d/%d: sofa %d", message, i, member, j)
									)
								end
							end
							before = p
						end
					end
					check(Route.toQueue({ x = 146, z = 27 }, i, way, member), "to")
					check(Route.home(seat, way), "from")
				end
			end
		end)
	end)

	T.describe("Stage", function()
		local mic = { defId = "mic_dynamic", spot = { x = 8, z = 12, r = 0 } }

		T.it("stands behind the mic, looking the same way", function()
			local s = Stage.spot(booth, { mic })
			T.near(s.x, 8)
			T.truthy(s.z > 13 and s.z < 15)
			T.eq(s.r, 0)
			local turned = Stage.spot(booth, { { defId = "mic_dynamic", spot = { x = 12, z = 12, r = 90 } } })
			T.truthy(turned.x < 11, "to the left of a mic that faces right")
		end)

		T.it("finds another place when the mic has its back to something", function()
			local amp = { defId = "amp_basic", spot = { x = 8, z = 15.5, r = 0 } }
			local s = Stage.spot(booth, { mic, amp })
			local body = { x = s.x, z = s.z, r = s.r, half = 1.6, front = 0.8, back = 0.8 }
			for _, box in Layout.obstacles({ mic, amp }) do
				T.falsy(Layout.overlaps(body, box))
			end
		end)

		T.it("a packed room still has the doorway", function()
			local placed = {}
			while true do
				local s = Layout.nearest(booth, "speaker_small", { x = 12, z = 12, r = 0 }, placed)
				if not s then
					break
				end
				table.insert(placed, { defId = "speaker_small", spot = s })
			end
			local s = Stage.spot(booth, placed)
			local body = { x = s.x, z = s.z, r = s.r, half = 1.6, front = 0.8, back = 0.8 }
			for _, box in Layout.obstacles(placed) do
				T.falsy(Layout.overlaps(body, box), "not in the gear")
			end
			local way = Stage.way(booth, placed, s)
			same(T, last(way), s)
		end)

		T.it("walks round the gear from the door", function()
			local amp = { defId = "amp_basic", spot = { x = 12, z = 8, r = 0 } }
			local to = { x = 12, z = 14 }
			local way = Stage.way(booth, { amp }, to)
			T.truthy(#way > 2)
			for i = 2, #way do
				T.truthy(FloorRoute.isClear(way[i - 1], way[i], Layout.obstacles({ amp })))
			end
		end)
	end)

	T.describe("Walk", function()
		local line = { { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 }, { x = 10, y = 0.5, z = 5 } }

		T.it("moves at a steady pace and stops at the end", function()
			local w = Walk.new(line)
			local p, dir = Walk.at(w, 4)
			T.near(p.x, 4)
			T.eq(dir.x, 1)
			local q, turn = Walk.at(w, 12)
			T.near(q.x, 10)
			T.truthy(q.z > 1.9 and turn.z == 1)
			T.near(Walk.at(w, 999).z, 5)
			T.near(Walk.at(w, -3).x, 0)
		end)

		T.it("survives a trip through an attribute", function()
			local w = Walk.decode(Walk.encode(line))
			T.near(w.length, Walk.new(line).length, 0.01)
			T.eq(Walk.decode("1,2;x"), nil)
			T.eq(Walk.decode(""), nil)
			T.near(Walk.at(Walk.decode("-1.50,0.40,2.00"), 3).x, -1.5)
		end)

		T.it("the same point twice is no step", function()
			local w = Walk.new({ line[1], line[1], line[2] })
			T.eq(#w.points, 2)
			T.eq(select(2, Walk.at(Walk.new({ line[1], line[1] }), 1)), nil)
		end)
	end)

	T.describe("Pace", function()
		T.it("a client is at the line within 18 seconds", function()
			for index = 0, plot.plotsPerServer - 1 do
				for side = 1, 2 do
					local way = Route.approach(index, side)
					local points = { { x = way[1].x, y = 0, z = way[1].z } }
					for _, p in Route.toQueue(way[1], 1, way) do
						table.insert(points, { x = p.x, y = 0, z = p.z })
					end
					local seconds = Walk.new(points).length / plot.visitors.speed
					T.truthy(seconds < 18, string.format("plot %d side %d: %.1f", index, side, seconds))
				end
			end
		end)
	end)
end
