--!strict
-- The line a cable follows in the room (D35, D36): out of the plug, down to the floor, along it round
-- whatever stands in the way, and up into the other plug. Plain math in the studio's coordinates
-- (studio/Layout), so it is tested outside Roblox; the client turns the points into a tube
-- (world/CableMesh).
local FloorRoute = require("../studio/FloorRoute")
local Layout = require("../studio/Layout")

export type Point = { x: number, y: number, z: number }

local REACH = 0.9 -- studs in front of a plug where the cable meets the floor
local BOW = 0.35 -- studs a cable stays level with its plug before it drops
local KEEP_OFF = 0.3 -- studs between the gear and the first lane
local LANE = 0.2 -- studs between two lanes, so cables lie side by side
local LANES = 4
local STRAIGHT = 3 -- studs; longer straight runs swing out a little to their lane
local BEND = 1.1 -- largest radius of a bend
local BEND_STEPS = 4
local HAND_POINTS = 14
local HAND_SAG = 0.22 -- sag of a cable in the hand, as a share of its length
local HAND_SAG_MAX = 2.2

local CablePath = {}

local function point(x: number, y: number, z: number): Point
	return { x = x, y = y, z = z }
end

local function between(a: Point, b: Point, t: number): Point
	return point(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t)
end

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

-- Rounds every corner of a line without leaving its inside.
local function rounded(way: { Point }): { Point }
	local points = { way[1] }
	for i = 2, #way - 1 do
		local before, corner, after = way[i - 1], way[i], way[i + 1]
		local a, b = distance(before, corner), distance(corner, after)
		if a > 1e-3 and b > 1e-3 then
			local r = math.min(BEND, a / 2, b / 2)
			local from, to = between(corner, before, r / a), between(corner, after, r / b)
			for step = 0, BEND_STEPS do
				local t = step / BEND_STEPS
				table.insert(points, between(between(from, corner, t), between(corner, to, t), t))
			end
		end
	end
	table.insert(points, way[#way])
	return points
end

-- Where the cable meets the floor in front of a plug, inside the room.
local function landing(from: Point, dir: Point, bounds: FloorRoute.Bounds): Layout.Point
	return {
		x = math.clamp(from.x + dir.x * REACH, bounds.x0, bounds.x1),
		z = math.clamp(from.z + dir.z * REACH, bounds.z0, bounds.z1),
	}
end

-- A plugged-in cable. `a`, `b`: where it leaves its two plugs; `aDir`, `bDir`: level unit directions
-- the plugs point away from their ports; `floorY`: height of the cable's centre on the floor; `lane`:
-- any whole number, cables with different ones lie beside each other; `boxes`: the gear in the room.
function CablePath.plugged(
	a: Point,
	aDir: Point,
	b: Point,
	bDir: Point,
	floorY: number,
	lane: number,
	boxes: { Layout.Box },
	bounds: FloorRoute.Bounds
): { Point }
	local index = lane % LANES
	local start, finish = landing(a, aDir, bounds), landing(b, bDir, bounds)
	local route = FloorRoute.find(start, finish, boxes, KEEP_OFF + LANE * index, bounds)
	if #route == 2 then
		-- Nothing in the way: swing out to its own side, if there is room.
		local dx, dz = finish.x - start.x, finish.z - start.z
		local length = math.sqrt(dx * dx + dz * dz)
		if length > STRAIGHT then
			local out = (LANE + LANE * index) * (if lane % 2 == 0 then 1 else -1)
			local middle = {
				x = math.clamp((start.x + finish.x) / 2 - dz / length * out, bounds.x0, bounds.x1),
				z = math.clamp((start.z + finish.z) / 2 + dx / length * out, bounds.z0, bounds.z1),
			}
			if FloorRoute.isClear(start, middle, boxes) and FloorRoute.isClear(middle, finish, boxes) then
				table.insert(route, 2, middle)
			end
		end
	end
	local way = { a, point(a.x + aDir.x * BOW, a.y - BOW * 0.4, a.z + aDir.z * BOW) }
	for _, p in route do
		table.insert(way, point(p.x, floorY, p.z))
	end
	table.insert(way, point(b.x + bDir.x * BOW, b.y - BOW * 0.4, b.z + bDir.z * BOW))
	table.insert(way, b)
	local points = rounded(way)
	for _, p in points do
		p.y = math.max(floorY, p.y)
	end
	points[1], points[#points] = a, b -- the ends stay where they are, even below the floor line
	return points
end

-- A cable in the hand: hangs from its plug to `tip` and rests on the floor where it would go through.
function CablePath.inHand(a: Point, tip: Point, floorY: number): { Point }
	local dx, dy, dz = tip.x - a.x, tip.y - a.y, tip.z - a.z
	local sag = math.min(HAND_SAG_MAX, HAND_SAG * math.sqrt(dx * dx + dy * dy + dz * dz))
	local points = {}
	for i = 0, HAND_POINTS do
		local t = i / HAND_POINTS
		local y = a.y + dy * t - sag * 4 * t * (1 - t)
		-- The two ends stay where they are, even below the floor line.
		if i > 0 and i < HAND_POINTS then
			y = math.max(floorY, y)
		end
		table.insert(points, point(a.x + dx * t, y, a.z + dz * t))
	end
	return points
end

return CablePath
