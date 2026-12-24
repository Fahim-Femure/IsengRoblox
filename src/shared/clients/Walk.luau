--!strict
-- A walk along a line at a steady pace (D36). The server sends the line and when it began, as text in
-- an attribute; every screen works out by itself where the walker is, so nothing is sent on the way.
export type Point = { x: number, y: number, z: number }

export type Walk = {
	points: { Point },
	length: number, -- studs
	ends: { number }, -- distance from the start at each point
}

local Walk = {}

function Walk.new(points: { Point }): Walk
	local kept: { Point } = {}
	local ends: { number } = {}
	local length = 0
	for _, p in points do
		local last = kept[#kept]
		local step = if last
			then math.sqrt((p.x - last.x) ^ 2 + (p.y - last.y) ^ 2 + (p.z - last.z) ^ 2)
			else 0
		if not last or step > 1e-3 then
			length += step
			table.insert(kept, p)
			table.insert(ends, length)
		end
	end
	return { points = kept, length = length, ends = ends }
end

-- Position after `distance` studs and the level direction walked there (nil on a line without length).
function Walk.at(w: Walk, distance: number): (Point, Point?)
	local points = w.points
	if #points < 2 then
		return points[1], nil
	end
	local d = math.clamp(distance, 0, w.length)
	local i = 2
	while i < #points and w.ends[i] < d do
		i += 1
	end
	local a, b = points[i - 1], points[i]
	local t = (d - w.ends[i - 1]) / (w.ends[i] - w.ends[i - 1])
	local dx, dz = b.x - a.x, b.z - a.z
	local level = math.sqrt(dx * dx + dz * dz)
	return { x = a.x + dx * t, y = a.y + (b.y - a.y) * t, z = a.z + dz * t },
		if level > 1e-6 then { x = dx / level, y = 0, z = dz / level } else nil
end

function Walk.encode(points: { Point }): string
	local list = {}
	for _, p in points do
		table.insert(list, string.format("%.2f,%.2f,%.2f", p.x, p.y, p.z))
	end
	return table.concat(list, ";")
end

-- Nil if the text is not a line.
function Walk.decode(text: string): Walk?
	local points: { Point } = {}
	for _, part in string.split(text, ";") do
		local x, y, z = string.match(part, "^(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)$")
		local px, py, pz = tonumber(x), tonumber(y), tonumber(z)
		if not (px and py and pz) then
			return nil
		end
		table.insert(points, { x = px, y = py, z = pz })
	end
	return Walk.new(points)
end

return Walk
