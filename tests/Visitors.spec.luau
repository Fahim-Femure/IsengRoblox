-- Clients on their way (D36): the route over the plot, where they stand, and the walk itself.
local FloorRoute = require("../src/shared/studio/FloorRoute")
local Layout = require("../src/shared/studio/Layout")
local Route = require("../src/shared/clients/Route")
local Stage = require("../src/shared/clients/Stage")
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
			for side = 1, 2 do
				local here = Route.station(side)
				local list = Route.toQueue(here, 1)
				T.eq(#list, 4)
				T.truthy(list[1].z < 0 and list[2].z < 0, "on the sidewalk")
				same(T, last(list), Route.queue(1))
				checkWalls(T, here, list, "side " .. side)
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
				local out = Route.station(side)
				for i = 1, economy.queue.maxSize do
					check(out, Route.toQueue(out, i), "to place " .. i)
					check(Route.queue(i), Route.home(Route.queue(i), side), "home from place " .. i)
				end
				for _, studio in studios do
					local way = { Route.inStudio(studio.id, { x = studio.size[1] / 2, z = 12 }) }
					check(out, Route.toStudio(out, studio.id, studio.size[1], way), "to " .. studio.id)
					check(
						Route.queue(1),
						Route.toStudio(Route.queue(1), studio.id, studio.size[1], way),
						"line to " .. studio.id
					)
					local from = { studioId = studio.id, width = studio.size[1], way = {} }
					check(way[1], Route.home(way[1], side, from), "home from " .. studio.id)
				end
			end
		end)

		T.it("from anywhere on the way it goes on, never back", function()
			local gate = plot.visitors.gates[1]
			T.eq(#Route.toQueue({ x = 60, z = plot.visitors.sidewalk }, 2), 3, "on the sidewalk")
			T.eq(#Route.toQueue({ x = gate, z = 10 }, 2), 2, "in the gate")
			T.eq(#Route.toQueue(Route.queue(3), 2), 1, "in the line")
		end)

		T.it("into each studio by its door, and home again", function()
			for _, studio in studios do
				local way = { Route.inStudio(studio.id, { x = 6, z = 15 }) }
				local list = Route.toStudio(Route.queue(1), studio.id, studio.size[1], way)
				same(T, last(list), way[1])
				checkWalls(T, Route.queue(1), list, "into " .. studio.id)
				local back = Route.home(way[1], 2, { studioId = studio.id, width = studio.size[1], way = {} })
				same(T, last(back), Route.station(2))
				checkWalls(T, way[1], back, "out of " .. studio.id)
			end
		end)

		T.it("turning round half-way takes the short way home", function()
			local home = Route.home({ x = 40, z = plot.visitors.sidewalk }, 1)
			T.eq(#home, 2)
			T.eq(#Route.home(Route.station(1), 1), 1)
			T.eq(#Route.home(Route.queue(2), 1), 4)
		end)

		T.it("the line has a place for everyone, off the door and the spawn point", function()
			T.truthy(#plot.visitors.queue >= economy.queue.maxSize)
			for i = 1, economy.queue.maxSize do
				local p = Route.queue(i)
				T.truthy(p.z > 20 and p.z < 44, "on the promenade")
				local doorX = plot.studios.garage_booth.position[1] + booth.size[1] / 2
				T.truthy(math.abs(p.x - doorX) > 5, "beside the door")
				local s = plot.zones.spawn
				T.truthy(
					p.x < s.position[1] - 1 or p.x > s.position[1] + s.size[1] + 1,
					"beside the spawn point"
				)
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
		T.it("a client is at the line within 16 seconds", function()
			for side = 1, 2 do
				local here = Route.station(side)
				local points = { { x = here.x, y = 0, z = here.z } }
				for _, p in Route.toQueue(here, 1) do
					table.insert(points, { x = p.x, y = 0, z = p.z })
				end
				local seconds = Walk.new(points).length / plot.visitors.speed
				T.truthy(seconds < 16, "side " .. side .. ": " .. seconds)
			end
		end)
	end)
end
