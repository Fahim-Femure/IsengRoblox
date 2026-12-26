--!strict
-- The ride between the studio, the Music Store and other cities (D37, D53): the doors of a train of the City
-- Station close, lights pass the windows, a dot moves along the line above, and the doors open somewhere else.
-- Takes every tap and click while it is up.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local hex = Color3.fromHex
local color, px = Theme.color, Theme.px

local SHUT = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
local OPEN = TweenInfo.new(0.65, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
local HEAD = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RIDE_SECONDS = 1.15 -- at least, however quickly the other place is there
local BRAKE_SECONDS = 0.4
local SPEED = 1500 -- design pixels per second, past the windows
local HEAD_H = 66 -- of the panel with the line, in design pixels
local LINE_W = 340

local METAL, METAL_DARK, RUBBER = hex("#D9D2C5"), hex("#BDB5A6"), hex("#242327")
local TUNNEL, STATION = hex("#26242B"), hex("#8FC3D6")
local POSTERS = { hex("#DE5A3E"), hex("#2E8C86"), hex("#6B4A8A") }

local Curtain = {}

type Passing = { frame: Frame, at: number, span: number, window: number } -- at: along the tunnel
type Ride = {
	gui: ScreenGui,
	left: Frame,
	right: Frame,
	head: Frame,
	train: Frame,
	sign: Frame,
	glass: { Frame },
	passing: { Passing },
	loop: RBXScriptConnection?,
	speed: number, -- 0..1
	wish: number,
	direction: number,
	stopsAt: number, -- os.clock
	calm: boolean, -- the player asked their device for less motion
}

local ride: Ride? = nil

local function tween(target: Instance, info: TweenInfo, goal: { [string]: any }): Tween
	local t = TweenService:Create(target, info, goal)
	t:Play()
	return t
end

-- One door leaf: metal, a window, a stripe, and rubber where the two meet.
local function leaf(parent: Instance, name: string, size: Vector2, inner: number): (Frame, Frame)
	local door = Instance.new("Frame")
	door.Name = name
	door.BorderSizePixel = 0
	door.BackgroundColor3 = METAL
	door.Size = UDim2.fromOffset(size.X, size.Y)
	door.Parent = parent
	local w, h = size.X / Theme.scale(), size.Y / Theme.scale()
	local top = HEAD_H + 20
	local bottom = math.max(top + 90, h * 0.66)
	local side = math.max(26, w * 0.13)
	local glass = Theme.box(door, "Window", side, top, w - 2 * side, bottom - top, TUNNEL)
	glass.ClipsDescendants = true
	-- Round corners do not clip what passes behind them, so the frame of the window covers them.
	local rim = Theme.box(door, "WindowRim", side, top, w - 2 * side, bottom - top, nil, 20)
	rim.ZIndex = 2
	local metal = Instance.new("UIStroke")
	metal.Color = METAL_DARK
	metal.Thickness = px(9)
	metal.Parent = rim
	Theme.box(door, "Stripe", 0, bottom + 34, w, 12, color.accent)
	Theme.box(door, "StripeThin", 0, bottom + 50, w, 4, hex("#2E8C86"))
	local rubber = if inner > 0 then w - 7 else 0
	Theme.box(door, "Rubber", rubber, 0, 7, h, RUBBER)
	Theme.box(door, "Groove", if inner > 0 then w - 17 else 13, 0, 3, h, METAL_DARK)
	-- A handle nobody needs, on each leaf.
	Theme.box(door, "Handle", if inner > 0 then w - 40 else 32, bottom + 72, 8, 46, METAL_DARK, 4)
	return door, glass
end

-- What goes by outside: lamps, ribs of the tunnel, posters. The same thing passes one window after the other.
local function outside(r: Ride, screenW: number)
	local span = screenW / Theme.scale() + 260
	local function add(window: number, x: number, make: (parent: Frame) -> Frame)
		table.insert(r.passing, { frame = make(r.glass[window]), at = x, span = span, window = window })
	end
	for window = 1, 2 do
		local h = r.glass[window].Size.Y.Offset / Theme.scale()
		for i = 0, 5 do
			add(window, span * i / 6, function(parent)
				return Theme.box(parent, "Rib", 0, 0, 10, h, hex("#1C1A20"))
			end)
		end
		for i = 0, 2 do
			add(window, span * (i + 0.45) / 3, function(parent)
				return Theme.box(parent, "Lamp", 0, h * 0.14, 86, 9, hex("#FFE3B0"), 4)
			end)
			add(window, span * (i + 0.86) / 3, function(parent)
				local poster =
					Theme.box(parent, "Poster", 0, h * 0.36, 54, math.min(74, h * 0.5), POSTERS[i + 1], 4)
				Icons.draw(
					poster,
					({ "guitar", "drums", "mic" })[i + 1],
					10,
					12,
					34,
					color.text,
					POSTERS[i + 1]
				)
				return poster
			end)
		end
	end
end

local function step(r: Ride, dt: number)
	r.speed += (r.wish - r.speed) * (1 - math.exp(-7 * dt))
	local moved = r.direction * SPEED * r.speed * dt
	local shake = if r.calm then 0 else math.sin(os.clock() * 23) * 1.1 * r.speed
	for _, p in r.passing do
		p.at = (p.at + moved) % p.span
		local glass = r.glass[p.window]
		-- Where this window is on the screen, so that things go behind the wall between the two.
		local offset = glass.Position.X.Offset + (if p.window == 2 then r.left.Size.X.Offset else 0)
		p.frame.Position = UDim2.fromOffset(px(p.at - 130) - offset, p.frame.Position.Y.Offset)
	end
	for _, glass in r.glass do
		glass.BackgroundColor3 = TUNNEL:Lerp(STATION, math.clamp(1 - r.speed * 1.4, 0, 1))
	end
	r.train.Rotation = shake * 0.6
end

-- The line with its two stops, and what moves along it.
local function map(head: Frame, screenW: number, from: string, to: string): Frame
	local w = screenW / Theme.scale()
	local lineW = math.min(LINE_W, w - 220)
	local x0, y = (w - lineW) / 2, 40
	Theme.box(head, "Line", x0, y - 2, lineW, 4, color.accent, 2)
	for i = 1, 4 do
		Theme.box(head, "Tick", x0 + lineW * i / 5 - 2, y - 4, 4, 8, color.accent, 2)
	end
	for i, name in { from, to } do
		local x = if i == 1 then x0 else x0 + lineW
		local stop = Theme.box(head, "Stop", x - 8, y - 8, 16, 16, color.panel, 8)
		local rim = Instance.new("UIStroke")
		rim.Color = if i == 2 then color.accent else color.textMuted
		rim.Thickness = px(3)
		rim.Parent = stop
		local label = Theme.textAt(
			head,
			name,
			"small",
			if i == 2 then color.text else color.textMuted,
			x - 80,
			9,
			160,
			18
		)
		label.TextXAlignment = Enum.TextXAlignment.Center
	end
	local train = Theme.box(head, "Train", x0 - 17, y - 9, 34, 18, hex("#DE5A3E"), 6)
	train.ZIndex = 3
	for i = 0, 2 do
		Theme.box(train, "Pane", 5 + i * 9, 4, 6, 6, hex("#FFE3B0"), 1)
	end
	train:SetAttribute("Goal", px(x0 + lineW - 17))
	return train
end

-- Yields until the screen is covered. `from` and `to`: the names of the two places.
function Curtain.close(from: string, to: string)
	Curtain.remove()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Curtain"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 50
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local size = screen.AbsoluteSize
	if size.X < 1 then
		local camera = Workspace.CurrentCamera
		size = if camera then camera.ViewportSize else Vector2.new(844, 390)
	end

	local sink = Instance.new("TextButton") -- keeps taps from reaching the game
	sink.Name = "Sink"
	sink:SetAttribute("Quiet", true)
	sink.Text = ""
	sink.AutoButtonColor = false
	sink.BackgroundTransparency = 1
	sink.Size = UDim2.fromScale(1, 1)
	sink.Modal = true
	sink.Parent = screen

	-- A pixel more on either side, so no line of the world shows between them.
	local half = Vector2.new(math.ceil(size.X / 2) + 1, size.Y + 2)
	local left, leftGlass = leaf(screen, "LeftDoor", half, 1)
	local right, rightGlass = leaf(screen, "RightDoor", half, -1)
	left.ZIndex, right.ZIndex = 2, 2
	local head = Theme.box(screen, "Head", 0, 0, 0, HEAD_H, color.panel)
	head.Size = UDim2.new(1, 0, 0, px(HEAD_H))
	head.ZIndex = 3
	local edge = Theme.box(head, "Edge", 0, HEAD_H - 3, 0, 3, RUBBER)
	edge.Size = UDim2.new(1, 0, 0, px(3))

	-- Across the gap between the windows, where everybody looks.
	local signW = Theme.textWidth(to, "banner") / Theme.scale() + 34
	local sign = Theme.box(screen, "Sign", 0, 0, signW, 86)
	sign.AnchorPoint = Vector2.new(0.5, 0.5)
	sign.Position = UDim2.new(0.5, 0, 0, leftGlass.Position.Y.Offset + leftGlass.Size.Y.Offset / 2)
	sign.ZIndex = 4
	local plate = Theme.box(sign, "Plate", 0, 28, signW, 54, color.banner, 10)
	local above = Theme.textWidth("Next stop", "small") / Theme.scale() + 22
	local tag = Theme.box(sign, "NextStop", (signW - above) / 2, 0, above, 24, color.panel, 12)
	tag.ZIndex = 2
	local next_ = Theme.text(tag, "Next stop", "small", color.text)
	next_.TextXAlignment = Enum.TextXAlignment.Center
	local label = Theme.text(plate, to, "banner", color.ink)
	label.TextXAlignment = Enum.TextXAlignment.Center
	local grow = Instance.new("UIScale")
	grow.Scale = 0
	grow.Parent = sign

	local r: Ride = {
		gui = screen,
		left = left,
		right = right,
		head = head,
		train = map(head, size.X, from, to),
		sign = sign,
		glass = { leftGlass, rightGlass },
		passing = {},
		loop = nil,
		speed = 0,
		wish = 0,
		direction = if from == "Music Store" or to == "Your studio" then -1 else 1,
		stopsAt = 0,
		calm = GuiService.ReducedMotionEnabled,
	}
	ride = r
	outside(r, size.X)
	step(r, 0)
	r.loop = RunService.RenderStepped:Connect(function(dt)
		step(r, dt)
	end)

	head.Position = UDim2.fromOffset(0, -px(HEAD_H))
	left.Position = UDim2.fromOffset(-half.X, -1)
	right.Position = UDim2.fromOffset(size.X, -1)
	tween(head, HEAD, { Position = UDim2.new() })
	tween(right, SHUT, { Position = UDim2.fromOffset(size.X - half.X, -1) })
	tween(left, SHUT, { Position = UDim2.fromOffset(0, -1) }).Completed:Wait()
	if ride ~= r then
		return
	end
	r.wish = if r.calm then 0 else 1
	r.stopsAt = os.clock() + RIDE_SECONDS
	tween(grow, POP, { Scale = 1 })
	tween(
		r.train,
		TweenInfo.new(RIDE_SECONDS + BRAKE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ Position = UDim2.fromOffset(r.train:GetAttribute("Goal") :: number, r.train.Position.Y.Offset) }
	)
end

function Curtain.remove()
	local r = ride
	ride = nil
	if r then
		if r.loop then
			r.loop:Disconnect()
		end
		r.gui:Destroy()
	end
end

-- The train stops, the doors open. Yields until the screen is free.
function Curtain.open()
	local r = ride
	if not r then
		return
	end
	local left = r.stopsAt - os.clock()
	if left > 0 then
		task.wait(left)
	end
	r.wish = 0
	task.wait(BRAKE_SECONDS)
	if ride ~= r then
		return
	end
	local grow = r.sign:FindFirstChildOfClass("UIScale")
	if grow then
		tween(grow, FADE, { Scale = 0 })
	end
	tween(r.head, HEAD, { Position = UDim2.fromOffset(0, -px(HEAD_H) - 4) })
	tween(r.right, OPEN, { Position = UDim2.fromOffset(r.gui.AbsoluteSize.X + 2, -1) })
	tween(r.left, OPEN, { Position = UDim2.fromOffset(-r.left.Size.X.Offset - 2, -1) }).Completed:Wait()
	if ride == r then
		Curtain.remove()
	end
end

return Curtain
