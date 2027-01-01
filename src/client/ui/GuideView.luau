--!strict
-- The marker of the tutorial (D52), drawn over everything else: a ring that pulses around the thing to use next,
-- a bubble that says what to do with it, and dots that run along the cable to pull. It takes no taps itself, so
-- the thing below stays usable. All positions are pixels as in GuiObject.AbsolutePosition. It decides nothing:
-- GuideController says where.
local Players = game:GetService("Players")

local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local color = Theme.color
local px = Theme.px

local PAD = 5 -- design pixels between the thing and its ring
local SMALLEST = 34 -- a ring is never smaller
local PULSE_SECONDS, PULSE_REACH = 1.1, 13
local BOUNCE, BOUNCE_SPEED = 4, 6.5
local EDGE = 34 -- from the edge of the screen to the bubble of something outside it
local DOTS = 7
local SHADE, SHADE_HOLD, SHADE_FADE = 0.38, 0.9, 0.8 -- how dark the rest gets at first, and for how long

export type Rect = { x: number, y: number, w: number, h: number }
export type Side = "left" | "right" | "above" | "below"
type Ring = { frame: Frame, wave: Frame, waveStroke: UIStroke }
type Bubble = { frame: Frame, point: Frame, label: TextLabel, text: string }

local GuideView = {}

local layer: Frame? = nil
local rings: { Ring } = {}
local bubbles: { Bubble } = {}
local shades: { Frame } = {}
local dots: { Frame } = {}
local shadeSince = 0
local builtFor = 0 -- Theme scale

local function box(parent: Instance, name: string, tint: Color3?, radius: number?): Frame
	return Theme.box(parent, name, 0, 0, 10, 10, tint, radius)
end

local function outline(parent: Instance, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color.accent
	s.Thickness = px(thickness)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function build(): Frame
	local old = layer
	if old and builtFor == Theme.scale() then
		return old
	end
	local gui: ScreenGui
	if old then
		gui = old.Parent :: ScreenGui
		old:Destroy()
	else
		gui = Instance.new("ScreenGui")
		gui.Name = "Guide"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 8 -- above the HUD, the lists and the store; below the curtain
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.ScreenInsets = Enum.ScreenInsets.None
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	builtFor = Theme.scale()
	local root = Instance.new("Frame")
	root.Name = "Layer"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui
	rings, bubbles, shades, dots = {}, {}, {}, {}
	for i = 1, 4 do
		local shade = box(root, "Shade" .. i, Color3.new(0, 0, 0))
		shade.ZIndex = 1
		table.insert(shades, shade)
	end
	for i = 1, DOTS do
		local dot = box(root, "Dot" .. i, color.accent, 5)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Size = UDim2.fromOffset(px(9), px(9))
		dot.ZIndex = 2
		table.insert(dots, dot)
	end
	for i = 1, 2 do
		local wave = box(root, "Wave" .. i, nil, 18)
		wave.ZIndex = 2
		local waveStroke = outline(wave, 3)
		local ring = box(root, "Ring" .. i, nil, 14)
		ring.ZIndex = 3
		outline(ring, 3)
		table.insert(rings, { frame = ring, wave = wave, waveStroke = waveStroke })

		local bubble = box(root, "Bubble" .. i, nil)
		bubble.ZIndex = 4
		local point = box(bubble, "Point", color.accent, 2)
		point.AnchorPoint = Vector2.new(0.5, 0.5)
		point.Rotation = 45
		point.Size = UDim2.fromOffset(px(12), px(12))
		local face = box(bubble, "Face", color.accent, 8)
		face.Size = UDim2.fromScale(1, 1)
		face.ZIndex = 2
		local label = Theme.text(face, "", "item", color.ink)
		label.TextXAlignment = Enum.TextXAlignment.Center
		table.insert(bubbles, { frame = bubble, point = point, label = label, text = "" })
	end
	layer = root
	return root
end

local function hideRing(ring: Ring)
	ring.frame.Visible, ring.wave.Visible = false, false
end

local function hideFrom(list: { any })
	for _, frame in list do
		frame.Visible = false
	end
end

local function drawRing(ring: Ring, x: number, y: number, w: number, h: number)
	ring.frame.Visible = true
	ring.frame.Position = UDim2.fromOffset(x, y)
	ring.frame.Size = UDim2.fromOffset(w, h)
	local part = (os.clock() % PULSE_SECONDS) / PULSE_SECONDS
	local by = px(PULSE_REACH) * part
	ring.wave.Visible = true
	ring.wave.Position = UDim2.fromOffset(x - by, y - by)
	ring.wave.Size = UDim2.fromOffset(w + 2 * by, h + 2 * by)
	ring.waveStroke.Transparency = part
end

-- A bubble beside a rectangle, its point towards it.
local function drawBubble(bubble: Bubble, text: string, r: Rect, side: Side, screen: Vector2)
	if bubble.text ~= text then
		bubble.text = text
		bubble.label.Text = Theme.say(text)
	end
	local w, h = Theme.textWidth(text, "item") + px(20), px(30)
	local gap = px(12 + BOUNCE) + px(BOUNCE) * math.sin(os.clock() * BOUNCE_SPEED)
	local x, y = r.x + (r.w - w) / 2, r.y + (r.h - h) / 2
	local point = UDim2.fromScale(0.5, 1)
	if side == "left" then
		x, point = r.x - w - gap, UDim2.fromScale(1, 0.5)
	elseif side == "right" then
		x, point = r.x + r.w + gap, UDim2.fromScale(0, 0.5)
	elseif side == "above" then
		y = r.y - h - gap
	else
		y, point = r.y + r.h + gap, UDim2.fromScale(0.5, 0)
	end
	local margin = px(4)
	x = math.clamp(x, margin, math.max(margin, screen.X - w - margin))
	y = math.clamp(y, margin, math.max(margin, screen.Y - h - margin))
	bubble.frame.Visible = true
	bubble.frame.Position = UDim2.fromOffset(x, y)
	bubble.frame.Size = UDim2.fromOffset(w, h)
	-- At the edge of the screen the bubble is pushed aside; its point stays with the thing.
	if side == "above" or side == "below" then
		local at = math.clamp(r.x + r.w / 2 - x, px(12), w - px(12))
		point = UDim2.new(0, at, if side == "above" then 1 else 0, 0)
	end
	bubble.point.Position = point
end

-- Where a bubble has the most room, unless it is told where to go.
local function sideOf(r: Rect, screen: Vector2, wish: Side?): Side
	if wish then
		return wish
	elseif (r.x + r.w / 2) / screen.X > 0.72 then
		return "left"
	end
	return if (r.y + r.h / 2) / screen.Y > 0.45 then "above" else "below"
end

local function grown(r: Rect): Rect
	local w, h = math.max(r.w, px(SMALLEST)) + 2 * px(PAD), math.max(r.h, px(SMALLEST)) + 2 * px(PAD)
	return { x = r.x + r.w / 2 - w / 2, y = r.y + r.h / 2 - h / 2, w = w, h = h }
end

-- For a moment everything but `r` is darker.
local function drawShade(r: Rect, screen: Vector2)
	local age = os.clock() - shadeSince
	local fade = math.clamp((age - SHADE_HOLD) / SHADE_FADE, 0, 1)
	if fade >= 1 then
		hideFrom(shades)
		return
	end
	local x0, y0 = math.clamp(r.x, 0, screen.X), math.clamp(r.y, 0, screen.Y)
	local x1, y1 = math.clamp(r.x + r.w, 0, screen.X), math.clamp(r.y + r.h, 0, screen.Y)
	local parts = {
		{ 0, 0, screen.X, y0 },
		{ 0, y1, screen.X, screen.Y - y1 },
		{ 0, y0, x0, y1 - y0 },
		{ x1, y0, screen.X - x1, y1 - y0 },
	}
	for i, p in parts do
		shades[i].Visible = true
		shades[i].Position = UDim2.fromOffset(p[1], p[2])
		shades[i].Size = UDim2.fromOffset(p[3], p[4])
		shades[i].BackgroundTransparency = 1 - SHADE * math.min(1, age / 0.2) * (1 - fade)
	end
end

-- The layer covers the whole screen; its own corner is where AbsolutePosition starts to count from.
local function begin(): (Vector2, Vector2)
	local root = build()
	return root.AbsolutePosition, root.AbsoluteSize
end

local function moved(r: Rect, origin: Vector2): Rect
	return { x = r.x - origin.X, y = r.y - origin.Y, w = r.w, h = r.h }
end

function GuideView.hide()
	if layer then
		for i, ring in rings do
			hideRing(ring)
			bubbles[i].frame.Visible = false
		end
		hideFrom(shades)
		hideFrom(dots)
	end
end

-- Something new is marked: the rest of the screen steps back for a moment.
function GuideView.fresh()
	shadeSince = os.clock()
end

-- One thing on the screen. `shade`: with the rest of the screen darker at first. `side`: where the bubble goes.
function GuideView.mark(r: Rect, text: string, shade: boolean, side: Side?)
	local origin, screen = begin()
	local at = grown(moved(r, origin))
	drawRing(rings[1], at.x, at.y, at.w, at.h)
	drawBubble(bubbles[1], text, at, sideOf(at, screen, side), screen)
	hideRing(rings[2])
	bubbles[2].frame.Visible = false
	hideFrom(dots)
	if shade then
		drawShade(at, screen)
	else
		hideFrom(shades)
	end
end

-- Something outside the picture, or behind the keys. `area`: the part of the screen that is free. `direction`:
-- from the middle of it, y down.
function GuideView.away(direction: Vector2, text: string, area: Rect)
	local origin, screen = begin()
	GuideView.hide()
	local d = if direction.Magnitude > 0 then direction.Unit else Vector2.new(0, 1)
	local free = moved(area, origin)
	local half = Vector2.new(free.w / 2 - px(EDGE), free.h / 2 - px(EDGE))
	local reach = math.min(half.X / math.max(1e-3, math.abs(d.X)), half.Y / math.max(1e-3, math.abs(d.Y)))
	local at = Vector2.new(free.x + free.w / 2, free.y + free.h / 2) + d * reach
	local side: Side = if math.abs(d.X) * half.Y > math.abs(d.Y) * half.X
		then (if d.X > 0 then "left" else "right")
		else (if d.Y > 0 then "above" else "below")
	drawBubble(bubbles[1], text, { x = at.X, y = at.Y, w = 0, h = 0 }, side, screen)
end

-- A cable to pull from `a` to `b`. `area`: the part of the screen the bubbles may use.
function GuideView.path(a: Vector2, b: Vector2, from: string, to: string, area: Rect)
	local origin, screen = begin()
	hideFrom(shades)
	local free = moved(area, origin)
	local ends = { a - origin, b - origin }
	-- Two sockets close to each other get smaller rings, so that they stay two.
	local size = math.clamp((b - a).Magnitude * 0.8, px(16), px(SMALLEST))
	local room = px(30 + 12 + 2 * BOUNCE) + size / 2
	for i, at in ends do
		local other = ends[3 - i]
		drawRing(rings[i], at.X - size / 2, at.Y - size / 2, size, size)
		local r = { x = at.X - size / 2, y = at.Y - size / 2, w = size, h = size }
		-- The upper one has its bubble above, the lower one below; to the outside where there is no room.
		local upper = at.Y < other.Y or (at.Y == other.Y and i == 1)
		local side: Side = if upper then "above" else "below"
		if (upper and at.Y - room < free.y) or (not upper and at.Y + room > free.y + free.h) then
			side = if at.X >= other.X then "right" else "left"
		end
		drawBubble(bubbles[i], if i == 1 then from else to, r, side, screen)
	end
	local lift = math.min(px(46), (b - a).Magnitude * 0.22)
	for i, dot in dots do
		local t = ((i - 1) / DOTS + os.clock() * 0.45) % 1
		local p = ends[1]:Lerp(ends[2], t) - Vector2.new(0, lift * math.sin(math.pi * t))
		dot.Visible = true
		dot.Position = UDim2.fromOffset(p.X, p.Y)
		dot.BackgroundTransparency = 1 - math.min(1, 6 * math.min(t, 1 - t))
	end
end

return GuideView
