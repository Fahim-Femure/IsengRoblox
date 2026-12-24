--!strict
-- Where clients stand in a studio, and the way there from the door (D36, D42): each behind what they play
-- if there is room, else on the nearest free floor. Gear can stand anywhere, but never in the doorway, so
-- there is always a place. Studio coordinates, see studio/Layout.
local Catalog = require("../signal/Catalog")
local FloorRoute = require("../studio/FloorRoute")
local Layout = require("../studio/Layout")
local Types = require("../types")

type Point = Layout.Point
export type Standing = { x: number, z: number, r: number } -- r: the way the client looks

local BODY = { half = 1.6, depth = 0.8 } -- floor a client needs
local BEHIND = 0.5 -- studs between an instrument and the client behind it
local FRONT = 8 -- preferred distance from the front for who has no instrument
local STEP = 0.5
local KEEP_OFF = 1 -- studs from the gear while walking
local SOLO = { "mic_dynamic" } -- a client who comes alone sings

local Stage = {}

local catalog = Catalog.default()

local function free(studio: Types.StudioDef, spot: Standing, boxes: { Layout.Box }): boolean
	local body =
		{ x = spot.x, z = spot.z, r = spot.r, half = BODY.half, front = BODY.depth, back = BODY.depth }
	for _, corner in Layout.corners(body) do
		if
			corner.x < Layout.WALL
			or corner.x > studio.size[1] - Layout.WALL
			or corner.z < Layout.WALL
			or corner.z > studio.size[2] - Layout.WALL
		then
			return false
		end
	end
	for _, box in boxes do
		if Layout.overlaps(body, box) then
			return false
		end
	end
	return true
end

-- The free floor nearest to a point, looking the way `r`. Nil if there is none.
local function nearest(studio: Types.StudioDef, near: Standing, boxes: { Layout.Box }): Standing?
	local tries: { { x: number, z: number, distance: number } } = {}
	for x = 0, studio.size[1], STEP do
		for z = 0, studio.size[2], STEP do
			local dx, dz = x - near.x, z - near.z
			table.insert(tries, { x = x, z = z, distance = dx * dx + dz * dz })
		end
	end
	table.sort(tries, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.x * 1000 + a.z < b.x * 1000 + b.z
	end)
	for _, try in tries do
		local spot = { x = try.x, z = try.z, r = near.r }
		if free(studio, spot, boxes) then
			return spot
		end
	end
	return nil
end

-- A place for each of these clients, by the device they play. Nobody stands in gear or in another.
function Stage.spots(studio: Types.StudioDef, items: { Layout.Placed }, plays: { string }): { Standing }
	local boxes = Layout.obstacles(items, studio)
	local taken: { [Layout.Placed]: boolean } = {}
	local spots: { Standing } = {}
	for _, defId in plays do
		local mine: Layout.Placed? = nil
		local behind: Standing? = nil
		for _, item in items do
			local def = catalog.devices[item.defId]
			if def and Catalog.fills(def, defId) and not taken[item] and not behind then
				local _, _, back = Layout.footprint(item.defId)
				local reach = back + BEHIND + BODY.depth
				local out = Layout.facing(item.spot.r)
				local spot = {
					x = item.spot.x - out.x * reach,
					z = item.spot.z - out.z * reach,
					r = item.spot.r,
				}
				if free(studio, spot, boxes) then
					mine, behind = item, spot
				else
					mine = mine or item
				end
			end
		end
		if mine then
			taken[mine] = true
		end
		local near = if mine then mine.spot else { x = studio.size[1] / 2, z = FRONT, r = 0 }
		-- In a packed room the doorway is left, which is always free of gear.
		local spot = behind or nearest(studio, near, boxes) or { x = studio.size[1] / 2, z = 2, r = 0 }
		table.insert(spots, spot)
		table.insert(boxes, {
			x = spot.x,
			z = spot.z,
			r = spot.r,
			half = BODY.half,
			front = BODY.depth,
			back = BODY.depth,
		})
	end
	return spots
end

-- The place of a client who comes alone.
function Stage.spot(studio: Types.StudioDef, items: { Layout.Placed }): Standing
	return Stage.spots(studio, items, SOLO)[1]
end

-- From one point in the room to another, round the gear. Leave out `from` to start at the door.
function Stage.way(studio: Types.StudioDef, items: { Layout.Placed }, to: Point, from: Point?): { Point }
	local edge = Layout.WALL + BODY.depth
	return FloorRoute.find(
		from or { x = studio.size[1] / 2, z = edge },
		{ x = to.x, z = to.z },
		Layout.obstacles(items, studio),
		KEEP_OFF,
		{ x0 = edge, z0 = edge, x1 = studio.size[1] - edge, z1 = studio.size[2] - edge }
	)
end

return Stage
