--!strict
-- The way of a client on a plot (D36): out of a station beside the plot, along the sidewalk, through the
-- gate to a seat in the Green Room (D53), into a studio, and back. Plot coordinates (config/plot): x from the left as
-- seen from the street, z away from the street; the street itself has z below 0. Studios stand wherever their
-- owner put them (plot/Site), so on the plot the way leads round them.
--
-- A way only depends on where the client is now, so it can change its mind anywhere.
local Layout = require("../studio/Layout")
local Site = require("../plot/Site")
local plot = require("../config/plot")

export type Point = { x: number, z: number }

local v = plot.visitors
local lounge = plot.lounge

local Route = {}

local function point(x: number, z: number): Point
	return { x = x, z = z }
end

export type Way = { Point }
export type Blocks = { Layout.Box } -- Site.blocks of the plot

-- The way from a station to the sidewalk, for a plot (0-based) and a side: 1 = left, 2 = right. Its
-- first point is out of sight.
function Route.approach(plotIndex: number, side: number): Way
	local special = (v.besideStore :: any)[plotIndex]
	local points = if special and special.side == side then special.way else v.approaches[side]
	local list = {}
	for _, p in points do
		table.insert(list, point(p[1], p[2]))
	end
	return list
end

-- On the way out of the station: the number of the next point on it. Nil once on the sidewalk.
local function nextOn(way: Way, here: Point): number?
	for i = 1, #way - 1 do
		local a, b = way[i], way[i + 1]
		local dx, dz = b.x - a.x, b.z - a.z
		local t = math.clamp(((here.x - a.x) * dx + (here.z - a.z) * dz) / (dx * dx + dz * dz), 0, 1)
		local off = math.sqrt((a.x + dx * t - here.x) ^ 2 + (a.z + dz * t - here.z) ^ 2)
		if off < 0.3 and (t < 1 or i < #way - 1) then
			return if t < 1 then i + 1 else i + 2
		end
	end
	return nil
end

-- In front of the Green Room.
Route.lounge = point(lounge.aisle, lounge.front)

Route.SEATS = 4 -- of one place in the Green Room: two on the sofa, a stool at either end

local ALONG = { -0.5, 0.5, -1.5, 1.5 } -- where a member sits, in seats from the middle of the sofa

-- A seat at place `index` of the Green Room, and the way somebody on it looks. `member`: which of a band,
-- 1 = the first.
function Route.queue(index: number, member: number?): (Point, Point)
	local spot = lounge.places[math.clamp(index, 1, #lounge.places)]
	local look = point(spot.look[1], spot.look[2])
	local along = ALONG[math.clamp(member or 1, 1, Route.SEATS)] * lounge.seat
	return point(spot.x - look.z * along, spot.z + look.x * along), look
end

local function inLounge(p: Point): boolean
	return p.z > lounge.z[1] and p.z < lounge.z[2] and p.x > lounge.x[1] and p.x < lounge.x[2]
end

-- From in front of the Green Room to a point in it: up the aisle, then straight to the seat. Without the point
-- itself.
local function intoLounge(p: Point): { Point }
	local list = { point(lounge.aisle, lounge.front) }
	if p.z > lounge.cross then -- at the back they turn before the table
		table.insert(list, point(lounge.aisle, lounge.cross))
		table.insert(list, point(p.x, lounge.cross))
	else
		table.insert(list, point(lounge.aisle, p.z))
	end
	return list
end

-- Out of the Green Room, if `here` is in it.
local function outOfLounge(here: Point): { Point }
	if not inLounge(here) then
		return {}
	end
	local way, list = intoLounge(here), {}
	for i = #way, 1, -1 do
		table.insert(list, way[i])
	end
	return list
end

-- On over the plot to `goal`, round everything that stands there. `here`: where the way begins if `list` is
-- still empty.
local function walkTo(list: { Point }, here: Point, goal: Point, blocks: Blocks)
	local from = list[#list] or here
	for _, p in Site.way(from, goal, blocks) do
		table.insert(list, p)
	end
end

type Zone = "sidewalk" | "gate" | "yard"

local FRONT = 4 -- the strip of a plot along the sidewalk, reached from there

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
	if p.z >= 0 and p.z < v.yard - 0.5 and math.abs(p.x - gateNear(p.x)) < 1 then
		return "gate"
	end
	return if p.z < FRONT then "sidewalk" else "yard"
end

-- From `here`, outside the studios, into the yard, by the path nearest to `goal`. `way`: the one the
-- client came by. Without `here` itself.
local function inwards(here: Point, goal: Point, way: Way): { Point }
	local list = outOfLounge(here)
	if #list > 0 then
		return list
	end
	local at = nextOn(way, here)
	for i = at or #way + 1, #way do
		table.insert(list, way[i])
	end
	local zone: Zone = if at then "sidewalk" else zoneOf(here)
	local gate = gateNear(if zone == "gate" then here.x else goal.x)
	if zone == "sidewalk" then
		table.insert(list, point(gate, v.sidewalk))
	end
	if zone ~= "yard" then
		table.insert(list, point(gate, v.yard))
	end
	return list
end

-- To a place in the waiting line.
function Route.toQueue(here: Point, index: number, way: Way, blocks: Blocks, member: number?): { Point }
	local goal = Route.queue(index, member)
	if math.abs(goal.x - here.x) + math.abs(goal.z - here.z) < 0.1 then
		return { goal }
	end
	local front = point(lounge.aisle, lounge.front)
	local list = inwards(here, front, way)
	local inside = intoLounge(goal)
	-- Coming from another seat, the way out ends where the way in begins.
	if not inLounge(here) then
		walkTo(list, here, front, blocks)
	end
	for i = 2, #inside do
		table.insert(list, inside[i])
	end
	table.insert(list, goal)
	return list
end

-- To any point outside the houses: somebody who only looks on (clients/Fans).
function Route.toPoint(here: Point, goal: Point, way: Way, blocks: Blocks): { Point }
	local from = zoneOf(here)
	if goal.z >= FRONT then
		local list = inwards(here, goal, way)
		walkTo(list, here, goal, blocks)
		return list
	end
	-- Beside the sidewalk: along it, then a step aside.
	local list = {}
	local at = nextOn(way, here)
	for i = at or #way + 1, #way do
		table.insert(list, way[i])
	end
	if not at and from ~= "sidewalk" then
		local gate = gateNear(if from == "gate" then here.x else goal.x)
		if from == "yard" then
			walkTo(list, here, point(gate, v.yard), blocks)
		end
		table.insert(list, point(gate, v.sidewalk))
	end
	table.insert(list, point(goal.x, v.sidewalk))
	table.insert(list, point(goal.x, goal.z))
	return list
end

-- Into a studio. `rest` leads from the door to where the client will stand, in plot coordinates.
function Route.toStudio(here: Point, site: Site.Site, rest: { Point }, way: Way, blocks: Blocks): { Point }
	local outside = Site.outside(site)
	local list = inwards(here, outside, way)
	walkTo(list, here, outside, blocks)
	table.insert(list, Site.inside(site))
	for _, p in rest do
		table.insert(list, p)
	end
	return list
end

-- Home, by the way it came. A client in a studio first follows `inStudio.way` from where it stands to
-- the door.
function Route.home(
	here: Point,
	way: Way,
	blocks: Blocks,
	inStudio: { site: Site.Site, way: { Point } }?
): { Point }
	local list = {}
	local at = if inStudio then nil else nextOn(way, here)
	if at then
		for i = at - 1, 1, -1 do
			table.insert(list, way[i])
		end
		return list
	end
	local zone = zoneOf(here)
	local gate = gateNear(here.x)
	if inStudio then
		for _, p in inStudio.way do
			table.insert(list, p)
		end
		local outside = Site.outside(inStudio.site)
		table.insert(list, Site.inside(inStudio.site))
		table.insert(list, outside)
		zone, gate = "yard", gateNear(outside.x)
	else
		list = outOfLounge(here)
	end
	if zone == "yard" then
		walkTo(list, here, point(gate, v.yard), blocks)
	end
	if zone == "yard" or zone == "gate" then
		table.insert(list, point(gate, v.sidewalk))
	end
	for i = #way, 1, -1 do
		table.insert(list, way[i])
	end
	return list
end

return Route
