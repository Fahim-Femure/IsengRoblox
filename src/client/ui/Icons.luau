--!strict
-- Draws the game's own icons (shared/ui/IconArt) with Frames and Path2D, so the HUD needs no uploaded images.
-- Everything is placed by Scale, so an icon always fills its frame. `lune run tools/icons` shows them all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared_ui = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ui")
local IconArt = require(shared_ui:WaitForChild("IconArt") :: ModuleScript) :: any
local IconShapes = require(shared_ui:WaitForChild("IconShapes") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local GRID = IconShapes.GRID
local INK = Theme.color.ink
local BRIGHT = 0.5
local TINY = 2.2 -- pixels; round ends smaller than this cannot be seen

type Look = { main: Color3, ground: Color3, edge: Color3 }

local Icons = {}

local function brightness(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end

local hexes: { [string]: Color3 } = {}

local function colorOf(name: string, look: Look): Color3
	if name == "main" then
		return look.main
	elseif name == "shade" then
		return look.main:Lerp(Color3.new(), 0.3)
	elseif name == "light" then
		return look.main:Lerp(Color3.new(1, 1, 1), 0.35)
	elseif name == "hole" then
		return look.ground
	elseif name == "edge" then
		return look.edge
	end
	local known = hexes[name]
	if not known then
		known = Color3.fromHex(name)
		hexes[name] = known
	end
	return known
end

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

local function plate(parent: Instance, x: number, y: number, w: number, h: number, round: UDim): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(x / GRID, y / GRID)
	f.Size = UDim2.fromScale(w / GRID, h / GRID)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = round
	corner.Parent = f
	f.Parent = parent
	return f
end

-- `pixels`: how large `frame` is on the screen; strokes have their width in pixels.
local function paint(frame: GuiObject, art: any, look: Look, pixels: number, edged: boolean)
	local k = pixels / GRID
	for i, p in IconShapes.pieces(art, if edged then "edge" else nil) do
		local color = colorOf(p.color, look)
		if p.kind == "stroke" then
			Icons.path(frame, p.points, GRID, GRID, color, p.weight * k, p.closed).ZIndex = i
		elseif p.kind == "ring" then
			local r = p.w - p.weight / 2
			local f = plate(frame, p.x - r, p.y - r, 2 * r, 2 * r, UDim.new(0.5, 0))
			f.BackgroundTransparency = 1
			f.ZIndex = i
			local line = Instance.new("UIStroke")
			line.Color = color
			line.Thickness = p.weight * k
			line.Parent = f
		elseif p.kind == "box" then
			local f = plate(frame, p.x, p.y, p.w, p.h, UDim.new(p.r / math.min(p.w, p.h), 0))
			f.BackgroundColor3 = color
			f.ZIndex = i
		elseif 2 * p.w * k >= TINY then
			local f = plate(frame, p.x - p.w, p.y - p.w, 2 * p.w, 2 * p.w, UDim.new(0.5, 0))
			f.BackgroundColor3 = color
			f.ZIndex = i
		end
	end
end

-- What stands behind an icon in `main` when nobody says it.
local function groundFor(main: Color3): Color3
	return if brightness(main) > BRIGHT then Theme.color.panel else Theme.color.face
end

-- Position and size in design pixels. `main` colours the icons that have one colour; the others bring their own.
-- `ground`: the colour behind the icon. It shows through the holes, and on a light one a full-colour icon gets
-- a dark edge.
function Icons.draw(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	size: number,
	main: Color3?,
	ground: Color3?
): Frame
	local f = Theme.box(parent, "Icon_" .. name, x, y, size, size)
	local ink = main or Theme.color.text
	local behind = ground or groundFor(ink)
	local look = { main = ink, ground = behind, edge = INK }
	paint(f, IconArt[name], look, size * Theme.scale(), brightness(behind) > BRIGHT)
	return f
end

-- An icon across a whole frame that is `pixels` large, for signs in the world.
function Icons.fill(frame: GuiObject, name: string, main: Color3, pixels: number)
	paint(frame, IconArt[name], { main = main, ground = groundFor(main), edge = INK }, pixels, false)
end

-- A socket seen from the front, with the ring in the colour of its connector (config/portStyles).
function Icons.port(parent: Instance, style: any, x: number, y: number, size: number): Frame
	local c = style.color
	local f =
		Theme.box(parent, "Port_" .. style.label, x, y, size, size, Color3.fromRGB(c[1], c[2], c[3]), size)
	local function round(at: { number }, share: number, color: Color3)
		local w = size * share
		Theme.box(f, "Mark", size * (0.5 + at[1]) - w / 2, size * (0.5 + at[2]) - w / 2, w, w, color, size)
	end
	if style.double then
		round({ 0, 0 }, 0.72, Theme.color.text)
	end
	round({ 0, 0 }, if style.double then 0.56 else 0.68, INK)
	for _, mark in style.marks do
		round(mark, if #style.marks > 1 then 0.17 else 0.26, Theme.color.text)
	end
	return f
end

return Icons
