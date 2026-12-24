--!strict
-- Between the world and a studio's own coordinates (shared/studio/Layout): x from the left wall as seen
-- from the street, z from the front, y above the floor. A studio's floor part gives its place.
local Room = {}

local ABOVE = 0.01 -- the floor models stand out this much from the floor part (PlotBuilder)

export type Point = { x: number, y: number, z: number }

function Room.toRoom(floor: BasePart, position: Vector3): Point
	local p = floor.CFrame:PointToObjectSpace(position)
	return { x = floor.Size.X / 2 - p.X, y = p.Y - floor.Size.Y / 2, z = p.Z + floor.Size.Z / 2 }
end

function Room.toWorld(floor: BasePart, p: Point): Vector3
	return floor.CFrame * Vector3.new(floor.Size.X / 2 - p.x, p.y + floor.Size.Y / 2, p.z - floor.Size.Z / 2)
end

-- A direction in the room's coordinates.
function Room.direction(floor: BasePart, v: Vector3): Point
	local d = floor.CFrame:VectorToObjectSpace(v)
	return { x = -d.X, y = d.Y, z = d.Z }
end

-- Base centre of an item on this spot, facing the way its ports do (as PlotBuilder places it).
function Room.itemFrame(floor: BasePart, spot: any, elevation: number): CFrame
	return floor.CFrame
		* CFrame.new(
			floor.Size.X / 2 - spot.x,
			floor.Size.Y / 2 + ABOVE + elevation,
			spot.z - floor.Size.Z / 2
		)
		* CFrame.Angles(0, math.rad(spot.r), 0)
end

-- Where a ray from the camera meets the floor, or nil if it points away from it.
function Room.under(floor: BasePart, ray: Ray): Point?
	local top = floor.Position.Y + floor.Size.Y / 2
	local down = ray.Direction.Y
	if down > -1e-3 then
		return nil
	end
	local t = (top - ray.Origin.Y) / down
	if t <= 0 then
		return nil
	end
	return Room.toRoom(floor, ray.Origin + ray.Direction * t)
end

return Room
