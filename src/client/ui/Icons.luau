--!strict
-- Line icons drawn with Path2D, so the HUD needs no uploaded images. Points are x, y pairs on a
-- 24 x 24 grid, one list per stroke (shapes: Lucide icons, ISC licence; `pick` is our own).
-- Points are stored as Scale, so an icon always fills its frame.
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local GRID = 24

local strokes: { [string]: { { number } } } = {
	check = { { 20, 6, 9, 17, 4, 12 } },
	turn = {
		{
			19.6,
			7.2,
			16.6,
			4.3,
			12.6,
			3,
			8.5,
			3.7,
			5.1,
			6.2,
			3.2,
			10,
			3.3,
			14.2,
			5.2,
			17.9,
			8.6,
			20.3,
			12.8,
			21,
			16.8,
			19.6,
			19.7,
			16.6,
			21,
			12.6,
		},
		{ 21, 3, 21, 8, 16, 8 },
	},
	lock = {
		{
			5,
			11,
			18.9,
			11,
			20.2,
			11.4,
			20.9,
			12.2,
			21,
			13,
			21,
			20.1,
			20.6,
			21.2,
			19.8,
			21.8,
			19,
			22,
			5.1,
			22,
			3.8,
			21.6,
			3.3,
			21,
			3,
			20.2,
			3,
			12.9,
			3.2,
			12.1,
			3.7,
			11.4,
			5,
			11,
		},
		{
			7,
			11,
			7,
			6.5,
			7.6,
			4.6,
			8.4,
			3.5,
			9.5,
			2.7,
			10.7,
			2.2,
			12,
			2,
			13.3,
			2.2,
			14.5,
			2.7,
			15.6,
			3.5,
			16.4,
			4.6,
			17,
			6.5,
			17,
			11,
		},
	},
	bulb = {
		{
			15,
			14,
			15.5,
			12.6,
			17,
			10.9,
			17.7,
			9.8,
			18,
			8.2,
			17.8,
			6.6,
			17.1,
			4.8,
			15.6,
			3.2,
			13.9,
			2.3,
			12,
			2,
			10.1,
			2.3,
			8.4,
			3.2,
			6.9,
			4.8,
			6.2,
			6.6,
			6,
			8.2,
			6.3,
			9.6,
			6.9,
			10.8,
			8.4,
			12.6,
			9,
			14,
		},
		{ 9, 18, 15, 18 },
		{ 10, 22, 14, 22 },
	},
	eye = {
		{
			2.1,
			12.3,
			2.1,
			11.6,
			3.1,
			9.8,
			4,
			8.5,
			5.4,
			7.3,
			6.9,
			6.3,
			8.3,
			5.6,
			9.8,
			5.2,
			11.6,
			5,
			13.5,
			5.1,
			15,
			5.4,
			16.5,
			6,
			18,
			6.9,
			19.5,
			8,
			20.5,
			9.2,
			21.5,
			10.7,
			22,
			11.9,
			21.7,
			12.9,
			20.8,
			14.5,
			19.8,
			15.7,
			18.4,
			16.9,
			16.9,
			17.8,
			15.4,
			18.4,
			12.4,
			19,
			9.3,
			18.6,
			7.8,
			18.1,
			6.2,
			17.3,
			4.7,
			16.2,
			3.7,
			15,
			2.1,
			12.3,
		},
		{
			9,
			12,
			9.2,
			10.9,
			9.9,
			9.9,
			10.9,
			9.2,
			12,
			9,
			13.1,
			9.2,
			14.1,
			9.9,
			14.8,
			10.9,
			15,
			12,
			14.8,
			13.1,
			14.1,
			14.1,
			13.1,
			14.8,
			12,
			15,
			10.9,
			14.8,
			9.9,
			14.1,
			9.2,
			13.1,
			9,
			12,
		},
	},
	cable = {
		{
			17,
			19,
			16.4,
			18.8,
			16,
			18.1,
			16,
			15.7,
			16.6,
			14.6,
			17.7,
			14,
			20,
			14,
			20.8,
			14.2,
			21.4,
			14.6,
			21.8,
			15.2,
			22,
			15.9,
			22,
			18.1,
			21.7,
			18.7,
			21.1,
			19,
			17,
			19,
		},
		{ 17, 21, 17, 19 },
		{
			19,
			14,
			18.9,
			5.6,
			18.1,
			4.1,
			17.4,
			3.5,
			16.5,
			3.1,
			15.1,
			3,
			13.9,
			3.4,
			12.8,
			4.3,
			12.2,
			5.3,
			12,
			6.5,
			12,
			18,
			11.5,
			19.3,
			10.3,
			20.5,
			8.9,
			21,
			7.5,
			20.9,
			6.3,
			20.2,
			5.4,
			19.1,
			5,
			17.7,
			5,
			10,
		},
		{ 21, 21, 21, 19 },
		{ 3, 5, 3, 3 },
		{
			4,
			10,
			2.9,
			9.7,
			2.1,
			8.7,
			2,
			6,
			2.2,
			5.4,
			3,
			5,
			7.1,
			5,
			7.6,
			5.2,
			8,
			6.1,
			8,
			8.3,
			7.6,
			9.2,
			7.1,
			9.7,
			6.4,
			10,
			4,
			10,
		},
		{ 7, 5, 7, 3 },
	},
}

-- Closed outlines that are drawn solid.
local solids: { [string]: { number } } = {
	pick = {
		12,
		22.5,
		11.1,
		22.2,
		9.8,
		21.3,
		6.9,
		17.8,
		4.1,
		13.1,
		2.2,
		8.7,
		1.8,
		6.2,
		2.2,
		4.6,
		3.6,
		3.3,
		6,
		2.3,
		8.5,
		1.7,
		11,
		1.5,
		13.9,
		1.6,
		16.5,
		1.9,
		18.7,
		2.5,
		20.1,
		3.1,
		21.4,
		4.1,
		22,
		5.2,
		22.2,
		6.8,
		21.7,
		9,
		20.5,
		12,
		18.8,
		15.1,
		16.9,
		18.1,
		14.9,
		20.6,
		13.2,
		22.1,
	},
	star = {
		12,
		2.2,
		15,
		8.4,
		21.8,
		9.3,
		16.8,
		14,
		18.1,
		20.8,
		12,
		17.5,
		5.9,
		20.8,
		7.2,
		14,
		2.2,
		9.3,
		9,
		8.4,
	},
	triangle = { 12, 3, 22, 20.5, 2, 20.5 },
}

local Icons = {}

-- A path through x, y pairs given on a w x h grid, inside `parent`.
function Icons.path(
	parent: GuiObject,
	points: { number },
	w: number,
	h: number,
	color: Color3,
	thickness: number,
	closed: boolean?
): Path2D
	local path = Instance.new("Path2D")
	path.Color3 = color
	path.Thickness = thickness
	path.Closed = closed == true
	local list = {}
	for i = 1, #points, 2 do
		table.insert(list, Path2DControlPoint.new(UDim2.fromScale(points[i] / w, points[i + 1] / h)))
	end
	path:SetControlPoints(list)
	path.Parent = parent
	return path
end

local function holder(parent: Instance, name: string, x: number, y: number, size: number): Frame
	return Theme.box(parent, name, x, y, size, size)
end

-- Position and size in design pixels; `weight` is the stroke width on the 24-grid.
function Icons.line(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	size: number,
	color: Color3,
	weight: number?
): Frame
	local f = holder(parent, "Icon_" .. name, x, y, size)
	for _, points in strokes[name] do
		Icons.path(f, points, GRID, GRID, color, (weight or 2.4) * size / GRID * Theme.scale())
	end
	return f
end

-- Path2D has no fill: shrinking copies of the outline, each stroked wide enough to meet the next.
local RINGS = { 0.78, 0.5, 0.2 }

function Icons.solid(parent: Instance, name: string, x: number, y: number, size: number, color: Color3): Frame
	local f = holder(parent, "Icon_" .. name, x, y, size)
	local outline = solids[name]
	local cx, cy, n = 0, 0, #outline / 2
	for i = 1, #outline, 2 do
		cx += outline[i] / n
		cy += outline[i + 1] / n
	end
	for _, ring in RINGS do
		local points = {}
		for i = 1, #outline, 2 do
			table.insert(points, cx + (outline[i] - cx) * ring)
			table.insert(points, cy + (outline[i + 1] - cy) * ring)
		end
		Icons.path(f, points, GRID, GRID, color, 5 * size / GRID * Theme.scale(), true)
	end
	return f
end

-- Connector marker, same colour and shape as the marker on the device (ART.md section 4).
function Icons.port(parent: Instance, style: any, x: number, y: number, size: number): Frame
	local c = style.color
	local color = Color3.fromRGB(c[1], c[2], c[3])
	local f = holder(parent, "Port_" .. style.label, x, y, size)
	if style.shape == "wedge" then
		Icons.path(f, solids.triangle, GRID, GRID, Theme.color.text, 6 * size / GRID * Theme.scale(), true)
		Icons.solid(f, "triangle", 0, 0, size, color)
		return f
	end
	local inset = size * 0.14
	local dot = Theme.box(f, "Dot", inset, inset, size - 2 * inset, size - 2 * inset, color)
	if style.shape == "ball" or style.shape == "cylinder" then
		Theme.corner(dot, size)
	elseif style.shape == "diamond" then
		dot.Rotation = 45
	end
	local ring = Instance.new("UIStroke")
	ring.Color = Theme.color.text
	ring.Thickness = math.max(1, Theme.px(1.5))
	ring.Parent = dot
	return f
end

return Icons
