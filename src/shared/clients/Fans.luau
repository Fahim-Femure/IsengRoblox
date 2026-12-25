--!strict
-- People who come to see a special band (D54): how many, and where they stand along its way, close enough for a
-- photo and never in the way. Pure; lib/FanCrowd sends them there. Plot coordinates, see clients/Route.
local Layout = require("../studio/Layout")
local bands = require("../config/bands")
local plot = require("../config/plot")

export type Point = { x: number, z: number }
export type Spot = { x: number, z: number, look: Point }

local Fans = {}

local OUT_OF_STATION = 13 -- studs of the way that nobody lines: the door of the station
local BESIDE = { 4.4, 5.6, 3.6, 6.8 } -- studs beside the way, the first that is free
local CLEAR = 3.1 -- studs to the way itself, anywhere on it
local APART = 2.7 -- between two of them
local ALONG, TRIES = 2.5, 15 -- how far along the way the next try is, and how many of them
local KEEP_OFF = 1.3 -- from walls
local FRONT = 1.3 -- the plot begins here; before it is the sidewalk
local STREET = -5 -- and before that the street

local function distance(p: Point, a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	local long = dx * dx + dz * dz
	local t = if long > 0 then math.clamp(((p.x - a.x) * dx + (p.z - a.z) * dz) / long, 0, 1) else 0
	return math.sqrt((a.x + dx * t - p.x) ^ 2 + (a.z + dz * t - p.z) ^ 2)
end

-- How many come for a band of this grade.
function Fans.count(gradeId: string): number
	return (bands.fans :: any)[gradeId] or 0
end

local function inside(p: Point, box: Layout.Box): boolean
	return Layout.overlaps({ x = p.x, z = p.z, r = 0, half = 0.01, front = 0.01, back = 0.01 }, box)
end

-- Places for `count` people along `way`, which starts at the station. `blocks`: what stands on the plot. Fewer if
-- there is no room for all of them. The first ones are nearest to where the way begins.
function Fans.spots(way: { Point }, count: number, blocks: { Layout.Box }): { Spot }
	local total = 0
	for i = 2, #way do
		total += math.sqrt((way[i].x - way[i - 1].x) ^ 2 + (way[i].z - way[i - 1].z) ^ 2)
	end
	local function at(s: number): (Point, Point)
		for i = 2, #way do
			local a, b = way[i - 1], way[i]
			local long = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
			if (s <= long or i == #way) and long > 0 then
				local t = math.clamp(s / long, 0, 1)
				return { x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t }, {
					x = (b.x - a.x) / long,
					z = (b.z - a.z) / long,
				}
			end
			s -= long
		end
		return way[#way], { x = 1, z = 0 }
	end
	local wide: { Layout.Box } = {}
	for _, b in blocks do
		table.insert(wide, {
			x = b.x,
			z = b.z,
			r = b.r,
			half = b.half + KEEP_OFF,
			front = b.front + KEEP_OFF,
			back = b.back + KEEP_OFF,
		})
	end
	local spots: { Spot } = {}
	local function isFree(p: Point): boolean
		if p.x < 2 or p.x > plot.size[1] - 2 or p.z < FRONT or p.z > plot.size[2] - 2 then
			return false
		end
		for i = 2, #way do
			if distance(p, way[i - 1], way[i]) < CLEAR then
				return false
			end
		end
		for _, other in spots do
			if (other.x - p.x) ^ 2 + (other.z - p.z) ^ 2 < APART * APART then
				return false
			end
		end
		for _, box in wide do
			if inside(p, box) then
				return false
			end
		end
		return true
	end
	-- Nobody stands on the boulevard: a way that comes over it is lined from the sidewalk on.
	local arrives = 0
	while arrives < total and at(arrives).z < STREET do
		arrives += 2
	end
	local first = math.max(math.min(OUT_OF_STATION, total / 4), if arrives < total then arrives else 0)
	for i = 1, count do
		local s = first + (total - first) * (i - 0.5) / count
		for try = 0, 8 * TRIES - 1 do
			-- Further along, or back, if there is no room beside this point.
			local step = try // 8
			local on, dir =
				at(math.clamp(s + (step + 1) // 2 * ALONG * (if step % 2 == 0 then 1 else -1), first, total))
			local side = if (i + try) % 2 == 0 then 1 else -1
			local off = BESIDE[try % 8 // 2 + 1] * side
			local p = { x = on.x - dir.z * off, z = on.z + dir.x * off }
			if isFree(p) then
				local long = math.max(0.1, math.sqrt((on.x - p.x) ^ 2 + (on.z - p.z) ^ 2))
				table.insert(spots, {
					x = p.x,
					z = p.z,
					look = { x = (on.x - p.x) / long, z = (on.z - p.z) / long },
				})
				break
			end
		end
	end
	return spots
end

return Fans
