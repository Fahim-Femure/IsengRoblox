--!strict
-- The way of a client on a plot (D36): out of a station beside the plot, along the sidewalk, through the
-- gate to the waiting line, into a studio, and back. Plot coordinates (config/plot): x from the left as
-- seen from the street, z away from the street; the street itself has z below 0.
--
-- A way only depends on where the client is now, so it can change its mind anywhere.
local plot = require("../config/plot")

export type Point = { x: number, z: number }

local v = plot.visitors

local Route = {}

local INSIDE = 1 -- studs past the front of a studio
local OUTSIDE = 3 -- studs in front of its door

local function point(x: number, z: number): Point
	return { x = x, z = z }
end

-- In the station beside the plot: 1 = left, 2 = right. Out of sight.
function Route.station(side: number): Point
	return point(v.stations[side], v.stationInside)
end

-- Place `index` in the waiting line; 1 is served first.
function Route.queue(index: number): Point
	local spot = v.queue[math.clamp(index, 1, #v.queue)]
	return point(spot[1], spot[2])
end

-- From studio coordinates (studio/Layout) to plot coordinates.
function Route.inStudio(studioId: string, p: Point): Point
	local corner = (plot.studios :: any)[studioId].position
	return point(corner[1] + p.x, corner[2] + p.z)
end

-- The two sides of a studio's door.
local function door(studioId: string, width: number): (Point, Point)
	local corner = (plot.studios :: any)[studioId].position
	local x = corner[1] + width / 2
	return point(x, corner[2] - OUTSIDE), point(x, corner[2] + INSIDE)
end

type Zone = "station" | "sidewalk" | "gate" | "yard"

-- The path nearest to `x`.
local function gateNear(x: number): number
	local best = v.gates[1]
	for _, gate in v.gates do
		if math.abs(gate - x) < math.abs(best - x) then
			best = gate
		end
	end
	return best
end

local function zoneOf(p: Point): Zone
	if p.x < 0 or p.x > plot.size[1] then
		return if p.z > v.sidewalk + 0.5 then "station" else "sidewalk"
	elseif p.z < 0 then
		return "sidewalk"
	elseif p.z < v.yard - 0.5 and math.abs(p.x - gateNear(p.x)) < 1 then
		return "gate"
	end
	return "yard"
end

-- From `here`, outside the studios, into the yard, by the path nearest to `goal`. Without `here` itself.
local function inwards(here: Point, goal: Point): { Point }
	local zone = zoneOf(here)
	local gate = gateNear(if zone == "gate" then here.x else goal.x)
	local list = {}
	if zone == "station" then
		table.insert(list, point(here.x, v.sidewalk))
	end
	if zone == "station" or zone == "sidewalk" then
		table.insert(list, point(gate, v.sidewalk))
	end
	if zone ~= "yard" then
		table.insert(list, point(gate, v.yard))
	end
	return list
end

-- To a place in the waiting line.
function Route.toQueue(here: Point, index: number): { Point }
	local goal = Route.queue(index)
	local list = inwards(here, goal)
	table.insert(list, goal)
	return list
end

-- Into a studio of this width. `way` is the rest, from the door to where the client will stand, in
-- plot coordinates.
function Route.toStudio(here: Point, studioId: string, width: number, way: { Point }): { Point }
	local outside, inside = door(studioId, width)
	local list = inwards(here, outside)
	table.insert(list, outside)
	table.insert(list, inside)
	for _, p in way do
		table.insert(list, p)
	end
	return list
end

-- Home. A client in a studio first follows `way` from where it stands to the door.
function Route.home(
	here: Point,
	side: number,
	inStudio: { studioId: string, width: number, way: { Point } }?
): { Point }
	local list = {}
	local zone = zoneOf(here)
	local gate = gateNear(here.x)
	if inStudio then
		for _, p in inStudio.way do
			table.insert(list, p)
		end
		local outside, inside = door(inStudio.studioId, inStudio.width)
		table.insert(list, inside)
		table.insert(list, outside)
		zone, gate = "yard", gateNear(outside.x)
	end
	if zone == "yard" then
		table.insert(list, point(gate, v.yard))
	end
	if zone == "yard" or zone == "gate" then
		table.insert(list, point(gate, v.sidewalk))
	end
	local home = Route.station(side)
	if zone ~= "station" then
		table.insert(list, point(home.x, v.sidewalk))
	end
	table.insert(list, home)
	return list
end

return Route
