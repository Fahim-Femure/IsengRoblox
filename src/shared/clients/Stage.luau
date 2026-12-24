--!strict
-- Where a client stands in a studio, and the way there from the door (D36): behind the mic if there is
-- room, else on the nearest free floor. Gear can stand anywhere, but never in the doorway, so there is
-- always a place. Studio coordinates, see studio/Layout.
local FloorRoute = require("../studio/FloorRoute")
local Layout = require("../studio/Layout")
local Types = require("../types")

type Point = Layout.Point
export type Standing = { x: number, z: number, r: number } -- r: the way the client looks

local BODY = { half = 1.6, depth = 0.8 } -- floor a client needs
local BEHIND = 0.5 -- studs between a mic and the client behind it
local FRONT = 8 -- preferred distance from the front when there is no mic
local STEP = 0.5
local KEEP_OFF = 1 -- studs from the gear while walking
local SINGS_AT = { mic_dynamic = true }

local Stage = {}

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

function Stage.spot(studio: Types.StudioDef, items: { Layout.Placed }): Standing
	local boxes = Layout.obstacles(items)
	for _, item in items do
		if (SINGS_AT :: any)[item.defId] then
			local _, _, back = Layout.footprint(item.defId)
			local out = Layout.facing(item.spot.r)
			local reach = back + BEHIND + BODY.depth
			local behind = {
				x = item.spot.x - out.x * reach,
				z = item.spot.z - out.z * reach,
				r = item.spot.r,
			}
			if free(studio, behind, boxes) then
				return behind
			end
		end
	end
	local best: Standing = { x = studio.size[1] / 2, z = 2, r = 0 } -- in the doorway, which is always free
	local bestDistance = math.huge
	for x = 0, studio.size[1], STEP do
		for z = 0, studio.size[2], STEP do
			local dx, dz = x - studio.size[1] / 2, z - FRONT
			local distance = dx * dx + dz * dz
			if distance < bestDistance then
				local spot = { x = x, z = z, r = 0 }
				if free(studio, spot, boxes) then
					best, bestDistance = spot, distance
				end
			end
		end
	end
	return best
end

-- From one point in the room to another, round the gear. Leave out `from` to start at the door.
function Stage.way(studio: Types.StudioDef, items: { Layout.Placed }, to: Point, from: Point?): { Point }
	local edge = Layout.WALL + BODY.depth
	return FloorRoute.find(
		from or { x = studio.size[1] / 2, z = edge },
		{ x = to.x, z = to.z },
		Layout.obstacles(items),
		KEEP_OFF,
		{ x0 = edge, z0 = edge, x1 = studio.size[1] - edge, z1 = studio.size[2] - edge }
	)
end

return Stage
