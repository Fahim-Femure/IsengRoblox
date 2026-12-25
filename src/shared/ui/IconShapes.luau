--!strict
-- Turns the shapes of an icon (IconArt) into the four things Roblox draws well without an image: upright boxes,
-- discs, rings, and strokes (Path2D). Path2D has no fill, no promise about its ends and joins, and takes 50
-- points at most (create.roblox.com, class Path2D). So a filled shape becomes a few outlines inside each other,
-- each wide enough to meet the next, and every end and sharp corner gets a disc.
-- Pure: tools/icons draws the same list as client/ui/Icons.
local IconShapes = {}

IconShapes.GRID = 48
IconShapes.MAX_POINTS = 50

export type Piece = {
	kind: "box" | "disc" | "ring" | "stroke",
	color: string,
	x: number, -- box: top left; disc and ring: middle
	y: number,
	w: number, -- disc and ring: radius
	h: number,
	r: number, -- corner of a box
	weight: number, -- ring and stroke
	points: { number },
	closed: boolean,
}

local SHARP = math.cos(math.rad(28)) -- a corner that turns more than this gets a disc
local TIP, THIN = math.cos(math.rad(50)), 1.6 -- corners sharper than this get two more outlines, this wide
local LAYER = 12 -- the widest a shape may be, middle to edge, for two outlines
local OVERLAP = 0.66 -- outlines lie closer than their width, so no gap shows in a sharp corner either

local function piece(kind: any, color: string): Piece
	return {
		kind = kind,
		color = color,
		x = 0,
		y = 0,
		w = 0,
		h = 0,
		r = 0,
		weight = 0,
		points = {},
		closed = false,
	}
end

local function disc(x: number, y: number, r: number, color: string): Piece
	local p = piece("disc", color)
	p.x, p.y, p.w, p.h = x, y, r, r
	return p
end

-- A stroke, and discs on its ends and sharp corners.
local function stroke(out: { Piece }, points: { number }, weight: number, color: string, closed: boolean)
	local p = piece("stroke", color)
	p.points, p.weight, p.closed = points, weight, closed
	table.insert(out, p)
	local n = #points / 2
	for i = 1, n do
		local x, y = points[2 * i - 1], points[2 * i]
		local sharp = not closed and (i == 1 or i == n)
		if not sharp then
			local before, after = (i - 2) % n + 1, i % n + 1
			local ax, ay = x - points[2 * before - 1], y - points[2 * before]
			local bx, by = points[2 * after - 1] - x, points[2 * after] - y
			local la, lb = math.sqrt(ax * ax + ay * ay), math.sqrt(bx * bx + by * by)
			sharp = la > 0 and lb > 0 and (ax * bx + ay * by) / (la * lb) < SHARP
		end
		if sharp then
			table.insert(out, disc(x, y, weight / 2, color))
		end
	end
end

local function areaOf(points: { number }): number
	local sum, n = 0, #points / 2
	for i = 1, n do
		local j = i % n + 1
		sum += points[2 * i - 1] * points[2 * j] - points[2 * j - 1] * points[2 * i]
	end
	return sum / 2
end

-- A convex outline with every edge moved `by` inwards; nil when nothing is left.
function IconShapes.inset(points: { number }, by: number): { number }?
	local left, n = table.clone(points), #points / 2
	local side = if areaOf(points) > 0 then 1 else -1
	for i = 1, n do
		local j = i % n + 1
		local x0, y0 = points[2 * i - 1], points[2 * i]
		local dx, dy = points[2 * j - 1] - x0, points[2 * j] - y0
		local length = math.sqrt(dx * dx + dy * dy)
		if length > 1e-6 then
			local nx, ny = -dy / length * side, dx / length * side
			-- Keep what lies at least `by` inside this edge.
			local kept: { number } = {}
			local m = #left / 2
			for k = 1, m do
				local l = k % m + 1
				local ax, ay, bx, by_ = left[2 * k - 1], left[2 * k], left[2 * l - 1], left[2 * l]
				local da = (ax - x0) * nx + (ay - y0) * ny - by
				local db = (bx - x0) * nx + (by_ - y0) * ny - by
				if da >= 0 then
					table.insert(kept, ax)
					table.insert(kept, ay)
				end
				if (da >= 0) ~= (db >= 0) then
					local t = da / (da - db)
					table.insert(kept, ax + (bx - ax) * t)
					table.insert(kept, ay + (by_ - ay) * t)
				end
			end
			left = kept
			if #left < 6 then
				return nil
			end
		end
	end
	-- Points that fell together would only confuse the corners.
	local clean: { number } = {}
	local m = #left / 2
	for k = 1, m do
		local l = k % m + 1
		if math.abs(left[2 * k - 1] - left[2 * l - 1]) + math.abs(left[2 * k] - left[2 * l]) > 0.05 then
			table.insert(clean, left[2 * k - 1])
			table.insert(clean, left[2 * k])
		end
	end
	return if #clean >= 6 then clean else nil
end

-- How far the middle of a convex outline is from its nearest edge.
local function depthOf(points: { number }): number
	local low, high = 0, IconShapes.GRID
	for _ = 1, 18 do
		local middle = (low + high) / 2
		if IconShapes.inset(points, middle) then
			low = middle
		else
			high = middle
		end
	end
	return low
end

-- How wide the outlines are, and how far inside the edge each one runs.
local function layers(depth: number, overlap: number): (number, { number })
	local count = if depth > LAYER then 3 else 2
	local weight = depth / (1 + overlap * (count - 1)) * 1.02
	local at = {}
	for i = 1, count do
		-- The last one stays a little off the very middle, where nothing would be left of it.
		table.insert(at, math.min(weight / 2 + (i - 1) * weight * overlap, depth * 0.96))
	end
	return weight, at
end

-- Whether a corner is so sharp that wide outlines do not get into it.
local function hasTip(points: { number }): boolean
	local n = #points / 2
	for i = 1, n do
		local before, after = (i - 2) % n + 1, i % n + 1
		local x, y = points[2 * i - 1], points[2 * i]
		local ax, ay = points[2 * before - 1] - x, points[2 * before] - y
		local bx, by = points[2 * after - 1] - x, points[2 * after] - y
		local long = math.sqrt((ax * ax + ay * ay) * (bx * bx + by * by))
		if long > 0 and (ax * bx + ay * by) / long > TIP then
			return true
		end
	end
	return false
end

local function fillConvex(out: { Piece }, points: { number }, color: string)
	local depth = depthOf(points)
	local tip = hasTip(points)
	-- In a sharp corner wide outlines only meet if each begins where the one before has its middle.
	local weight, at = layers(depth, if tip then 0.5 else OVERLAP)
	if tip and weight > 2 * THIN then
		for _, by in { THIN / 2, 1.3 * THIN } do
			local ring = IconShapes.inset(points, by)
			if ring then
				stroke(out, ring, THIN, color, true)
			end
		end
	end
	for _, by in at do
		local ring = IconShapes.inset(points, by)
		if ring then
			stroke(out, ring, weight, color, true)
		end
	end
end

-- Every edge of a star is equally far from its middle, so its outlines are smaller copies of it.
local function fillStar(out: { Piece }, points: { number }, color: string)
	local cx, cy, n = 0, 0, #points / 2
	for i = 1, n do
		cx += points[2 * i - 1] / n
		cy += points[2 * i] / n
	end
	local dx, dy = points[3] - points[1], points[4] - points[2]
	local depth = math.abs((cx - points[1]) * dy - (cy - points[2]) * dx) / math.sqrt(dx * dx + dy * dy)
	local weight, at = layers(depth, OVERLAP)
	for _, by in at do
		local s = 1 - by / depth
		local ring = {}
		for i = 1, n do
			table.insert(ring, cx + (points[2 * i - 1] - cx) * s)
			table.insert(ring, cy + (points[2 * i] - cy) * s)
		end
		stroke(out, ring, weight, color, true)
	end
end

-- A box turned by some degrees, with its corners cut a little.
local function turned(x: number, y: number, w: number, h: number, r: number, turn: number): { number }
	local a, cut = math.rad(turn), math.min(r, w / 2, h / 2) * 0.6
	local cos, sin = math.cos(a), math.sin(a)
	local points = {}
	for _, p in
		{
			{ -w / 2 + cut, -h / 2 },
			{ w / 2 - cut, -h / 2 },
			{ w / 2, -h / 2 + cut },
			{ w / 2, h / 2 - cut },
			{ w / 2 - cut, h / 2 },
			{ -w / 2 + cut, h / 2 },
			{ -w / 2, h / 2 - cut },
			{ -w / 2, -h / 2 + cut },
		}
	do
		table.insert(points, x + w / 2 + p[1] * cos - p[2] * sin)
		table.insert(points, y + h / 2 + p[1] * sin + p[2] * cos)
	end
	return points
end

-- `grow` makes the shape bigger on every side, for the dark edge around an icon.
local function add(out: { Piece }, shape: any, color: string, grow: number)
	if shape.kind == "rect" then
		local x, y, w, h = shape.x - grow, shape.y - grow, shape.w + 2 * grow, shape.h + 2 * grow
		if shape.turn then
			fillConvex(out, turned(x, y, w, h, shape.r + grow, shape.turn), color)
			return
		end
		local p = piece("box", color)
		p.x, p.y, p.w, p.h, p.r = x, y, w, h, math.min(shape.r + grow, w / 2, h / 2)
		table.insert(out, p)
	elseif shape.kind == "circle" then
		table.insert(out, disc(shape.x, shape.y, shape.r + grow, color))
	elseif shape.kind == "ring" then
		local p = piece("ring", color)
		p.x, p.y, p.w, p.h, p.weight = shape.x, shape.y, shape.r, shape.r, shape.weight + 2 * grow
		table.insert(out, p)
	elseif shape.kind == "line" then
		stroke(out, shape.points, shape.weight + 2 * grow, color, false)
	else
		if grow > 0 then
			stroke(out, shape.points, 2 * grow, color, true) -- half of it lies outside
		end
		if shape.kind == "star" then
			fillStar(out, shape.points, color)
		else
			fillConvex(out, shape.points, color)
		end
	end
end

-- Everything to draw for one icon, back to front. `edge`: the colour of the dark edge, for icons that have one
-- and stand on a light ground.
function IconShapes.pieces(art: any, edge: string?): { Piece }
	local out: { Piece } = {}
	if edge and art.outline then
		for _, shape in art.shapes do
			if shape.color ~= "hole" then
				add(out, shape, edge, art.outline)
			end
		end
	end
	for _, shape in art.shapes do
		add(out, shape, shape.color, 0)
	end
	return out
end

return IconShapes
