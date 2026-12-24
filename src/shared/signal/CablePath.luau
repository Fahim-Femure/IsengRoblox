--!strict
-- The line a cable follows in the room (D35): out of the plug, down to the floor, along it past the
-- device it comes from, and up into the other plug. Plain math on plain points, so it is tested
-- outside Roblox; the client turns the points into a tube (world/CableMesh).
export type Point = { x: number, y: number, z: number }

local REACH = 0.9 -- studs in front of a plug where the cable meets the floor
local BOW = 0.35 -- studs a cable stays level with its plug before it drops
local PASS_SIDE = 1.9 -- studs beside a device, to go round it instead of through it
local PASS_BACK = 1.4
local STEPS = 5 -- points per stretch between two waypoints
local HAND_POINTS = 14
local HAND_SAG = 0.22 -- sag of a cable in the hand, as a share of its length
local HAND_SAG_MAX = 2.2

local CablePath = {}

local function point(x: number, y: number, z: number): Point
	return { x = x, y = y, z = z }
end

-- `from` moved `out` studs forward and `side` studs sideways, at height `y`.
local function offset(from: Point, dir: Point, out: number, side: number, y: number): Point
	return point(from.x + dir.x * out - dir.z * side, y, from.z + dir.z * out + dir.x * side)
end

-- Floor waypoints from a plug towards `other`: straight ahead, then round the device if `other` lies
-- behind it. `lean` picks the side when the other end is straight behind.
local function leave(from: Point, dir: Point, other: Point, floorY: number, lean: number): { Point }
	local list = { offset(from, dir, REACH, 0, floorY) }
	local dx, dz = other.x - from.x, other.z - from.z
	if dx * dir.x + dz * dir.z < 0 then
		local across = -dx * dir.z + dz * dir.x
		local side = PASS_SIDE * (if math.abs(across) > 0.5 then math.sign(across) else lean)
		table.insert(list, offset(from, dir, REACH * 0.4, side, floorY))
		table.insert(list, offset(from, dir, -PASS_BACK, side, floorY))
	end
	return list
end

-- Catmull-Rom through the waypoints, never below the floor.
local function smooth(way: { Point }, floorY: number): { Point }
	local points = { way[1] }
	for i = 1, #way - 1 do
		local p0, p1, p2, p3 = way[math.max(i - 1, 1)], way[i], way[i + 1], way[math.min(i + 2, #way)]
		for step = 1, STEPS do
			local t = step / STEPS
			local function axis(a: number, b: number, c: number, d: number): number
				return 0.5
					* (
						2 * b
						+ (c - a) * t
						+ (2 * a - 5 * b + 4 * c - d) * t * t
						+ (3 * b - a - 3 * c + d) * t * t * t
					)
			end
			table.insert(
				points,
				point(
					axis(p0.x, p1.x, p2.x, p3.x),
					math.max(floorY, axis(p0.y, p1.y, p2.y, p3.y)),
					axis(p0.z, p1.z, p2.z, p3.z)
				)
			)
		end
	end
	return points
end

-- A plugged-in cable. `a`, `b`: where it leaves its two plugs; `aDir`, `bDir`: level unit directions
-- the plugs point away from their ports; `floorY`: height of the cable's centre on the floor;
-- `slack`: how far it wanders sideways on the floor (sign = side), so cables do not lie in one line.
function CablePath.plugged(
	a: Point,
	aDir: Point,
	b: Point,
	bDir: Point,
	floorY: number,
	slack: number
): { Point }
	local lean = if slack < 0 then -1 else 1
	local way = { a, offset(a, aDir, BOW, 0, a.y - BOW * 0.4) }
	local fromA = leave(a, aDir, b, floorY, lean)
	local fromB = leave(b, bDir, a, floorY, -lean)
	for _, p in fromA do
		table.insert(way, p)
	end
	local last, first = fromA[#fromA], fromB[#fromB]
	local dx, dz = first.x - last.x, first.z - last.z
	local length = math.sqrt(dx * dx + dz * dz)
	if length > 0.5 then
		table.insert(
			way,
			point(
				(last.x + first.x) / 2 - dz / length * slack,
				floorY,
				(last.z + first.z) / 2 + dx / length * slack
			)
		)
	end
	for i = #fromB, 1, -1 do
		table.insert(way, fromB[i])
	end
	table.insert(way, offset(b, bDir, BOW, 0, b.y - BOW * 0.4))
	table.insert(way, b)
	return smooth(way, floorY)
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
