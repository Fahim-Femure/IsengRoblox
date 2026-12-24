--!strict
-- The short blackout while a player is moved between the studio and the Music Store (D37): the name of
-- the place on tape, between two amber lines. Takes every tap and click while it is up.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local CLOSE_SECONDS, OPEN_SECONDS = 0.2, 0.3
local BARS = { 5, 9, 14, 10, 6, 4, 3 } -- heights of the little meter below the name

local Curtain = {}

local gui: ScreenGui? = nil
local cloth: CanvasGroup? = nil
local pulse: RBXScriptConnection? = nil

-- Yields until the screen is covered.
function Curtain.close(place: string)
	Curtain.remove()
	local color, px = Theme.color, Theme.px
	local screen = Instance.new("ScreenGui")
	screen.Name = "Curtain"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 50
	local group = Instance.new("CanvasGroup")
	group.BackgroundColor3 = color.panel
	group.BorderSizePixel = 0
	group.Size = UDim2.fromScale(1, 1)
	group.GroupTransparency = 1
	group.Active = true
	local sink = Instance.new("TextButton") -- keeps taps from reaching the game
	sink.Name = "Sink"
	sink.Text = ""
	sink.AutoButtonColor = false
	sink.BackgroundTransparency = 1
	sink.Size = UDim2.fromScale(1, 1)
	sink.Modal = true
	sink.Parent = group
	for _, y in { -54, 51 } do
		local line = Theme.box(group, "Line", 0, 0, 10, 3, color.accent)
		line.Position = UDim2.new(0, 0, 0.5, px(y))
		line.Size = UDim2.new(1, 0, 0, px(3))
	end
	local textW = Theme.textWidth(place, "banner") / Theme.scale()
	local tape = Theme.box(group, "Tape", 0, 0, textW + 26, 52, color.tape, 2)
	tape.AnchorPoint = Vector2.new(0.5, 0.5)
	tape.Position = UDim2.new(0.5, 0, 0.5, px(-8))
	tape.Rotation = -2
	local label = Theme.text(tape, place, "banner", color.ink)
	label.TextXAlignment = Enum.TextXAlignment.Center
	local bars: { Frame } = {}
	for i, h in BARS do
		local bar = Theme.box(group, "Bar", 0, 0, 6, h, if i <= 4 then color.accent else color.line, 2)
		bar.AnchorPoint = Vector2.new(0, 1)
		bar.Position = UDim2.new(0.5, px(-45 + (i - 1) * 14), 0.5, px(38))
		table.insert(bars, bar)
	end
	group.Parent = screen
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui, cloth = screen, group
	pulse = RunService.RenderStepped:Connect(function()
		for i, bar in bars do
			local swing = math.abs(math.sin(os.clock() * 7 + i * 0.9))
			bar.Size = UDim2.fromOffset(px(6), px(3 + BARS[i] * swing))
		end
	end)
	local tween = TweenService:Create(
		group,
		TweenInfo.new(CLOSE_SECONDS, Enum.EasingStyle.Quad),
		{ GroupTransparency = 0 }
	)
	tween:Play()
	tween.Completed:Wait()
end

function Curtain.remove()
	if pulse then
		pulse:Disconnect()
		pulse = nil
	end
	if gui then
		gui:Destroy()
		gui, cloth = nil, nil
	end
end

function Curtain.open()
	local group = cloth
	if not group then
		return
	end
	local tween = TweenService:Create(
		group,
		TweenInfo.new(OPEN_SECONDS, Enum.EasingStyle.Quad),
		{ GroupTransparency = 1 }
	)
	tween:Play()
	tween.Completed:Wait()
	if cloth == group then
		Curtain.remove()
	end
end

return Curtain
