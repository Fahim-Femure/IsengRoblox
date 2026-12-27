--!strict
-- Where gear may stand in a studio (D36): anywhere on the floor and turned any way, as long as it
-- stays inside the room, does not stand in other gear and leaves the doorway free. The server decides
-- with these rules; the client uses the same ones to colour the preview while placing.
--
-- Studio coordinates: x from the left wall as seen from the street, z from the front. `r` is the turn
-- in degrees: 0 = ports face the street, 90 = they face right as seen from the street.
local Types = require("../types")
local devices = require("../config/devices")
local visuals = require("../config/deviceVisuals")

export type Point = { x: number, z: number }
export type Spot = { x: number, z: number, r: number }
export type Placed = { defId: string, spot: Spot }
export type LayoutError = "OUT_OF_ROOM" | "BLOCKS_DOOR" | "IN_WALL" | "OVERLAP"

-- A rectangle on the floor, turned by `r` around (x, z): `half` studs to both sides, `front` studs
-- towards where it faces and `back` studs the other way.
export type Box = { x: number, z: number, r: number, half: number, front: number, back: number }

local Layout = {}

Layout.WALL = 0.6 -- thickness of a studio's walls
Layout.DOOR_WIDTH = 8
Layout.DOOR_DEPTH = 4 -- floor behind the door that stays free
Layout.TURN = 15 -- degrees per step
Layout.PORT_SIZE = 1
Layout.DESK = { 3, 1.6 } -- desk under a mixer (x, z)

local GRID = 0.05 -- positions are saved in steps of this
local PORT_GAP = 0.1 -- between a device and its row of ports
local PLUG_ROOM = 1.2 -- in front of the ports, so a plug never ends up in a wall
local TOUCH = 0.02 -- gear may touch
local SEARCH_STEP = 0.5
local WALL_FACE = 0.5 -- centre of a poster to the outside of a side wall
local BACK_FACE = 0.85 -- the back wall also carries acoustic panels
local THIN = 0.4 -- what is deeper than this, like a shelf, hangs that much further into the room

local deviceById: { [string]: Types.DeviceDef } = {}
for _, def in devices do
	deviceById[def.id] = def
end

local function visualOf(defId: string): any
	return (visuals :: any)[defId] or { size = { 2, 2, 2 }, elevation = 0 }
end

function Layout.isWallItem(defId: string): boolean
	return visualOf(defId).wall == true
end

-- Flat things (a rug) lie under everything else.
function Layout.isFlat(defId: string): boolean
	return visualOf(defId).flat == true
end

-- The row of ports in front of a device: distance between two ports, and half the row's width.
function Layout.portRow(count: number, width: number): (number, number)
	local size = Layout.PORT_SIZE
	local spacing = math.max(size * 1.05, math.min(width / count, size * 1.5))
	return spacing, count * spacing / 2 + 0.1
end

-- Floor space of an item: half its width, and how far it reaches forward (ports included) and back.
function Layout.footprint(defId: string): (number, number, number)
	local v = visualOf(defId)
	local w, d = v.size[1], v.size[3]
	if v.elevation > 0 and not v.wall then
		w, d = math.max(w, Layout.DESK[1]), math.max(d, Layout.DESK[2])
	end
	local half, front = w / 2, d / 2
	local def = deviceById[defId]
	if def then
		local _, row = Layout.portRow(#def.ports, v.size[1])
		half = math.max(half, row)
		front += PORT_GAP + Layout.PORT_SIZE
	end
	return half, front, d / 2
end

-- Unit vectors of a turn: where it faces, and its right-hand side as seen by someone facing it.
local function axes(r: number): (number, number, number, number)
	local a = math.rad(r)
	local s, c = math.sin(a), math.cos(a)
	return s, -c, c, s -- facing (x, z), side (x, z)
end

function Layout.facing(r: number): Point
	local fx, fz = axes(r)
	return { x = fx, z = fz }
end

function Layout.box(defId: string, spot: Spot): Box
	local half, front, back = Layout.footprint(defId)
	return { x = spot.x, z = spot.z, r = spot.r, half = half, front = front, back = back }
end

function Layout.corners(box: Box): { Point }
	local fx, fz, sx, sz = axes(box.r)
	local list = {}
	for _, c in
		{
			{ -box.half, box.front },
			{ box.half, box.front },
			{ box.half, -box.back },
			{ -box.half, -box.back },
		}
	do
		table.insert(list, { x = box.x + sx * c[1] + fx * c[2], z = box.z + sz * c[1] + fz * c[2] })
	end
	return list
end

local function shadow(points: { Point }, ax: number, az: number): (number, number)
	local low, high = math.huge, -math.huge
	for _, p in points do
		local v = p.x * ax + p.z * az
		low, high = math.min(low, v), math.max(high, v)
	end
	return low, high
end

local function radius(box: Box): number
	local deep = math.max(box.front, box.back)
	return math.sqrt(box.half * box.half + deep * deep)
end

-- Two turned rectangles share floor (separating axes; touching does not count).
function Layout.overlaps(a: Box, b: Box): boolean
	local dx, dz, reach = a.x - b.x, a.z - b.z, radius(a) + radius(b)
	if dx * dx + dz * dz > reach * reach then
		return false -- far apart, as most are
	end
	local pa, pb = Layout.corners(a), Layout.corners(b)
	for _, r in { a.r, b.r } do
		local fx, fz, sx, sz = axes(r)
		for _, axis in { { fx, fz }, { sx, sz } } do
			local a0, a1 = shadow(pa, axis[1], axis[2])
			local b0, b1 = shadow(pb, axis[1], axis[2])
			if a1 <= b0 + TOUCH or b1 <= a0 + TOUCH then
				return false
			end
		end
	end
	return true
end

local function doorway(studio: Types.StudioDef): Box
	local depth = Layout.DOOR_DEPTH
	return {
		x = studio.size[1] / 2,
		z = depth / 2,
		r = 0,
		half = Layout.DOOR_WIDTH / 2,
		front = depth / 2,
		back = depth / 2,
	}
end

-- The partition of a control room, as boxes on the floor.
function Layout.walls(studio: Types.StudioDef): { Box }
	local list = {}
	for _, w in studio.walls or {} do
		local depth = (w[4] - w[2]) / 2
		table.insert(list, {
			x = (w[1] + w[3]) / 2,
			z = (w[2] + w[4]) / 2,
			r = 0,
			half = (w[3] - w[1]) / 2,
			front = depth,
			back = depth,
		})
	end
	return list
end

local function round(value: number): number
	return math.round(value / GRID) * GRID
end

local function turned(r: number): number
	return (math.round(r / Layout.TURN) * Layout.TURN) % 360
end

-- A poster goes flat on the nearest wall that has room for it.
local function onWall(studio: Types.StudioDef, defId: string, x: number, z: number): Spot
	local w, d = studio.size[1], studio.size[2]
	local half = visualOf(defId).size[1] / 2
	local out = math.max(0, visualOf(defId).size[3] - THIN) / 2
	local low = Layout.WALL + half
	if d - z < math.min(x, w - x) then
		return { x = round(math.clamp(x, low, w - low)), z = d - BACK_FACE - out, r = 0 }
	end
	local along = round(math.clamp(z, low, d - low))
	if x < w / 2 then
		return { x = WALL_FACE + out, z = along, r = 90 }
	end
	return { x = w - WALL_FACE - out, z = along, r = 270 }
end

-- The nearest spot to `wish` that is inside the room, with position and turn on their steps.
function Layout.fit(studio: Types.StudioDef, defId: string, wish: Spot): Spot
	if Layout.isWallItem(defId) then
		return onWall(studio, defId, wish.x, wish.z)
	end
	local r = turned(wish.r)
	local box = Layout.box(defId, { x = 0, z = 0, r = r })
	box.front += if deviceById[defId] then PLUG_ROOM else 0
	local corners = Layout.corners(box)
	local x0, x1 = shadow(corners, 1, 0)
	local z0, z1 = shadow(corners, 0, 1)
	local function within(value: number, low: number, high: number): number
		if low > high then
			return (low + high) / 2 -- wider than the room
		end
		-- Rounded towards the inside, so the result never fails its own check.
		return math.clamp(
			round(value),
			math.ceil(low / GRID - 1e-6) * GRID,
			math.floor(high / GRID + 1e-6) * GRID
		)
	end
	local w, d, wall = studio.size[1], studio.size[2], Layout.WALL
	return {
		x = within(wish.x, wall - x0, w - wall - x1),
		z = within(wish.z, wall - z0, d - wall - z1),
		r = r,
	}
end

-- Whether an item may stand on `spot` among the `others` in the same studio.
function Layout.check(
	studio: Types.StudioDef,
	defId: string,
	spot: Spot,
	others: { Placed }
): (boolean, LayoutError?)
	local fitted = Layout.fit(studio, defId, spot)
	if math.abs(fitted.x - spot.x) > GRID or math.abs(fitted.z - spot.z) > GRID then
		return false, "OUT_OF_ROOM"
	end
	local wall, flat = Layout.isWallItem(defId), Layout.isFlat(defId)
	local box = Layout.box(defId, spot)
	if not wall and not flat and Layout.overlaps(box, doorway(studio)) then
		return false, "BLOCKS_DOOR"
	end
	for _, partition in if wall then {} else Layout.walls(studio) do
		if Layout.overlaps(box, partition) then
			return false, "IN_WALL"
		end
	end
	for _, other in others do
		-- Posters, rugs and gear on the floor never get in each other's way.
		if Layout.isWallItem(other.defId) == wall and Layout.isFlat(other.defId) == flat then
			if Layout.overlaps(box, Layout.box(other.defId, other.spot)) then
				return false, "OVERLAP"
			end
		end
	end
	return true, nil
end

-- The free spot nearest to `wish`, or nil if the room is full.
function Layout.nearest(studio: Types.StudioDef, defId: string, wish: Spot, others: { Placed }): Spot?
	local first = Layout.fit(studio, defId, wish)
	if Layout.check(studio, defId, first, others) then
		return first
	end
	local tries: { { spot: Spot, distance: number } } = {}
	for x = 0, studio.size[1], SEARCH_STEP do
		for z = 0, studio.size[2], SEARCH_STEP do
			local dx, dz = x - first.x, z - first.z
			table.insert(tries, { spot = { x = x, z = z, r = first.r }, distance = dx * dx + dz * dz })
		end
	end
	table.sort(tries, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.spot.x * 1000 + a.spot.z < b.spot.x * 1000 + b.spot.z
	end)
	for _, try in tries do
		local spot = Layout.fit(studio, defId, try.spot)
		if Layout.check(studio, defId, spot, others) then
			return spot
		end
	end
	return nil
end

-- Boxes of everything that stands on the floor: what cables and clients go round. With `studio`, its
-- partition as well.
function Layout.obstacles(items: { Placed }, studio: Types.StudioDef?): { Box }
	local list = if studio then Layout.walls(studio) else {}
	for _, item in items do
		if not Layout.isWallItem(item.defId) and not Layout.isFlat(item.defId) then
			table.insert(list, Layout.box(item.defId, item.spot))
		end
	end
	return list
end

return Layout
