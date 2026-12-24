--!strict
-- The VU meter: a cream face with a scale, a green zone from the client's goal to 100, and a needle
-- that swings to the signal score.
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local WIDTH, HEIGHT = 140, 64 -- the scale's part of the face, design pixels
local PIVOT_X, PIVOT_Y, RADIUS = 70, 86, 62
local NEEDLE_FROM = 37 -- the needle starts here, so it never leaves the face
local SWING = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

export type Meter = { set: (score: number, goal: number, animate: boolean?) -> () }

local SignalMeter = {}

-- 0..100 -> a point on the dial, -50..50 degrees from straight up.
local function at(score: number, radius: number): (number, number)
	local a = math.rad(score - 50)
	return PIVOT_X + radius * math.sin(a), PIVOT_Y - radius * math.cos(a)
end

local function arc(from: number, to: number, radius: number): { number }
	local points = {}
	for i = 0, 12 do
		local x, y = at(from + (to - from) * i / 12, radius)
		table.insert(points, x)
		table.insert(points, y)
	end
	return points
end

-- `room`: what the room does for the signal, 1 = nothing.
function SignalMeter.new(parent: Instance, x: number, y: number, w: number, room: number?): Meter
	local color = Theme.color
	local face = Theme.box(parent, "SignalMeter", x, y, w, HEIGHT, color.face, 8)
	local dial = Theme.box(face, "Dial", 0, 0, WIDTH, HEIGHT)
	local function line(points: { number }, tint: Color3, thickness: number): Path2D
		return Icons.path(dial, points, WIDTH, HEIGHT, tint, thickness * Theme.scale())
	end
	line(arc(0, 100, RADIUS), color.ink, 1.5)
	for score = 0, 100, 10 do
		local major = score % 50 == 0
		local x1, y1 = at(score, RADIUS)
		local x2, y2 = at(score, RADIUS - (if major then 9 else 5))
		line({ x1, y1, x2, y2 }, color.ink, if major then 2 else 1.2)
	end
	local zone: Path2D? = nil
	local zoneFrom = -1
	local needle = line({ PIVOT_X, 40, PIVOT_X, 24 }, color.badInk, 2.5)
	needle.ZIndex = 3

	local number = Theme.textAt(face, "0", "big", color.ink, WIDTH - 4, 4, w - WIDTH + 4, 34)
	number.TextTruncate = Enum.TextTruncate.None
	local goalText = Theme.textAt(face, "", "small", color.inkMuted, WIDTH - 4, 38, w - WIDTH + 4, 16)

	if room and room > 1.001 then
		local text = string.format("Room +%d%%", math.floor((room - 1) * 100 + 0.5))
		local label = Theme.textAt(face, text, "small", color.goodInk, 0, HEIGHT - 17, WIDTH, 16)
		label.TextXAlignment = Enum.TextXAlignment.Center
	end

	local shown = Instance.new("NumberValue")
	shown.Parent = face
	local function draw(score: number)
		local s = math.clamp(score, -3, 103)
		local x1, y1 = at(s, NEEDLE_FROM)
		local x2, y2 = at(s, RADIUS + 1)
		needle:SetControlPoints({
			Path2DControlPoint.new(UDim2.fromScale(x1 / WIDTH, y1 / HEIGHT)),
			Path2DControlPoint.new(UDim2.fromScale(x2 / WIDTH, y2 / HEIGHT)),
		})
	end
	shown.Changed:Connect(draw)
	draw(0)

	local running: Tween? = nil
	return {
		set = function(score: number, goal: number, animate: boolean?)
			local s = math.clamp(score, 0, 100)
			local rounded = math.floor(s + 0.5)
			number.Text = tostring(rounded)
			number.TextColor3 = if s >= goal then color.goodInk else color.ink
			goalText.Text = string.format("Goal %d", goal)
			if zoneFrom ~= goal then
				if zone then
					zone:Destroy()
				end
				zone = line(arc(goal, 100, RADIUS + 5), color.goodInk, 5)
				zoneFrom = goal
			end
			if running then
				running:Cancel()
			end
			if animate == false then
				shown.Value = s
				draw(s)
				return
			end
			local tween = TweenService:Create(shown, SWING, { Value = s })
			running = tween
			tween:Play()
		end,
	}
end

return SignalMeter
