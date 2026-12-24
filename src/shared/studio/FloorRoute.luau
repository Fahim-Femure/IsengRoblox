--!strict
-- The shortest way over a studio floor that goes round the gear (D36), for cables and for clients.
-- Works on the corners of the obstacles: the shortest path between two points only ever bends there.
local Layout = require("./Layout")

type Point = Layout.Point
type Box = Layout.Box

export type Bounds = { x0: number, z0: number, x1: number, z1: number }

local FloorRoute = {}

local EDGE = 1e-3

-- A box as its middle, the way it faces and half its size, padding included.
type Local = { halfSide: number, halfFace: number, fx: number, fz: number, cx: number, cz: number }

local function frame(box: Box, pad: number): Local
	local f = Layout.facing(box.r)
	local mid = (box.front - box.back) / 2
	return {
		halfSide = box.half + pad,
		halfFace = (box.front + box.back) / 2 + pad,
		fx = f.x,
		fz = f.z,
		cx = box.x + f.x * mid,
		cz = box.z + f.z * mid,
	}
end

-- How far a point is from the middle: along the box's side, and along the way it faces.
local function toLocal(b: Local, p: Point): (number, number)
	local dx, dz = p.x - b.cx, p.z - b.cz
	return -dx * b.fz + dz * b.fx, dx * b.fx + dz * b.fz
end

local function distance(b: Local, p: Point): number
	local s, f = toLocal(b, p)
	local ds, df = math.max(0, math.abs(s) - b.halfSide), math.max(0, math.abs(f) - b.halfFace)
	return math.sqrt(ds * ds + df * df)
end

-- The segment a-b runs through the inside of the box (touching its edge does not count).
local function crosses(b: Local, a: Point, c: Point): boolean
	local s0, f0 = toLocal(b, a)
	local s1, f1 = toLocal(b, c)
	local t0, t1 = 0, 1
	for _, axis in { { s0, s1 - s0, b.halfSide - EDGE }, { f0, f1 - f0, b.halfFace - EDGE } } do
		local from, step, half = axis[1], axis[2], axis[3]
		if math.abs(step) < 1e-9 then
			if math.abs(from) >= half then
				return false
			end
		else
			local u, v = (-half - from) / step, (half - from) / step
			t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
			if t0 >= t1 then
				return false
			end
		end
	end
	return true
end

-- The boxes as they count for a way between `a` and `b`: padded as far as the two ends allow, and
-- without the ones an end stands in.
local function wallsFor(a: Point, b: Point, boxes: { Box }, pad: number): { Local }
	local walls: { Local } = {}
	for _, box in boxes do
		local bare = frame(box, 0)
		local free = math.min(distance(bare, a), distance(bare, b))
		if free > 0 then
			table.insert(walls, frame(box, math.min(pad, free * 0.9)))
		end
	end
	return walls
end

local function clearOf(walls: { Local }, p: Point, q: Point): boolean
	for _, wall in walls do
		if crosses(wall, p, q) then
			return false
		end
	end
	return true
end

-- Nothing stands on the straight line from `a` to `b`.
function FloorRoute.isClear(a: Point, b: Point, boxes: { Box }): boolean
	return clearOf(wallsFor(a, b, boxes, 0), a, b)
end

-- Waypoints from `a` to `b`, both included, staying `pad` studs away from the boxes where the two ends
-- allow it. A box that an end stands in is ignored. Without any way through it is the straight line.
function FloorRoute.find(a: Point, b: Point, boxes: { Box }, pad: number, bounds: Bounds?): { Point }
	local walls = wallsFor(a, b, boxes, pad)
	if clearOf(walls, a, b) then
		return { a, b }
	end

	local nodes: { Point } = { a, b }
	for _, wall in walls do
		for _, sign in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			local s, f = sign[1] * wall.halfSide, sign[2] * wall.halfFace
			local p = { x = wall.cx - s * wall.fz + f * wall.fx, z = wall.cz + s * wall.fx + f * wall.fz }
			local inside = bounds == nil
				or (p.x >= bounds.x0 and p.x <= bounds.x1 and p.z >= bounds.z0 and p.z <= bounds.z1)
			for _, other in walls do
				local os, of = toLocal(other, p)
				if math.abs(os) < other.halfSide - EDGE and math.abs(of) < other.halfFace - EDGE then
					inside = false
				end
			end
			if inside then
				table.insert(nodes, p)
			end
		end
	end

	local function length(i: number, j: number): number
		local dx, dz = nodes[i].x - nodes[j].x, nodes[i].z - nodes[j].z
		return math.sqrt(dx * dx + dz * dz)
	end
	-- A*: node 1 is the start, node 2 the goal.
	local cost: { [number]: number } = { [1] = 0 }
	local from: { [number]: number } = {}
	local done: { [number]: boolean } = {}
	while true do
		local best, bestScore = nil :: number?, math.huge
		for i, c in cost do
			local score = c + length(i, 2)
			if not done[i] and score < bestScore then
				best, bestScore = i, score
			end
		end
		if best == nil then
			return { a, b }
		elseif best == 2 then
			break
		end
		done[best] = true
		for j = 2, #nodes do
			if not done[j] then
				local c = cost[best] + length(best, j)
				if c < (cost[j] or math.huge) and clearOf(walls, nodes[best], nodes[j]) then
					cost[j], from[j] = c, best
				end
			end
		end
	end
	local path: { Point } = {}
	local at: number? = 2
	while at do
		table.insert(path, 1, nodes[at])
		at = from[at]
	end
	return path
end

return FloorRoute
