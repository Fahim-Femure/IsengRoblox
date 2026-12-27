--!strict
-- What a client paid, over their head (D55), and under it how they liked it: it pops up as they leave, rises, and is gone
-- after a few seconds. This takes the place of a message on the screen. NpcController says when.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ui = script.Parent.Parent:WaitForChild("ui")
local Icons = require(ui:WaitForChild("Icons") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local messages = require(Shared:WaitForChild("config"):WaitForChild("messages") :: ModuleScript) :: any

local color, px = Theme.color, Theme.px
local GLAD: { [string]: boolean } = { great = true, regular = true, friend = true, superfan = true }
local LOW, HIGH = 1.6, 4.2 -- studs over the head: where it starts and where it ends
local SECONDS = 4
local H, WORDS_H = 34, 19 -- design pixels: the numbers, and the words under them
local FAR = 240 -- studs; nobody could read it from further away
local POP = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local RISE = TweenInfo.new(SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GO_SECONDS = 0.25
local GO = TweenInfo.new(GO_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local PayText = {}

-- `head`: what it stands over and goes with. Reputation is left out if it did not change. `remark`: clients/Satisfaction.
function PayText.show(head: BasePart, cash: number, reputation: number, remark: string?): BillboardGui
	local words = messages.remarks[remark or ""]
	local parts = { { icon = "cash", text = "+" .. Money.short(cash), tint = color.accent } }
	if reputation ~= 0 then
		table.insert(parts, {
			icon = "reputation",
			text = (if reputation > 0 then "+" else "") .. reputation,
			tint = if reputation > 0 then color.text else color.bad,
		})
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PayText"
	gui.Adornee = head
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = FAR
	gui.StudsOffsetWorldSpace = Vector3.new(0, LOW, 0)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.ResetOnSpawn = false
	gui.ClipsDescendants = false

	local w = 12
	for _, part in parts do
		w += 26 + Theme.textWidth(part.text, "number") / Theme.scale() + 12
	end
	local wordsW = if words then Theme.textWidth(words, "small") / Theme.scale() else 0
	local numbersW = w
	w = math.max(w, wordsW + 30)
	local h = H + (if words then WORDS_H else 0)
	gui.Size = UDim2.fromOffset(px(w), px(h))
	local plate = Theme.box(gui, "Plate", 0, 0, w, h, color.panel, H / 2)
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.Position = UDim2.fromScale(0.5, 0.5)
	Theme.stroke(plate, color.line)
	local x = 11 + (w - numbersW) / 2
	for _, part in parts do
		local wide = Theme.textWidth(part.text, "number") / Theme.scale()
		Icons.draw(plate, part.icon, x, (H - 21) / 2, 21)
		Theme.textAt(plate, part.text, "number", part.tint, x + 26, (H - 24) / 2, wide + 8, 24)
		x += 26 + wide + 12
	end
	if words then
		local tint = if GLAD[remark :: string] then color.good else color.warn
		local label =
			Theme.textAt(plate, words, "small", tint, (w - wordsW) / 2 - 4, H - 5, wordsW + 8, WORDS_H)
		label.TextXAlignment = Enum.TextXAlignment.Center
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = plate
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	TweenService:Create(scale, POP, { Scale = 1 }):Play()
	TweenService:Create(gui, RISE, { StudsOffsetWorldSpace = Vector3.new(0, HIGH, 0) }):Play()
	task.delay(SECONDS - GO_SECONDS, function()
		TweenService:Create(scale, GO, { Scale = 0 }):Play()
	end)
	Debris:AddItem(gui, SECONDS)
	return gui
end

return PayText
