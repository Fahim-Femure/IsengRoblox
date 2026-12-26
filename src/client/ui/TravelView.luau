--!strict
-- Draws the list of the Teleport key (D57): a card with a picture for every place. Keeps no state and decides nothing
-- (TravelController). Sizes are design pixels (ui/Theme).
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local color, px = Theme.color, Theme.px
local NAME = "Teleport"
local W, H, HEAD, GAP = 760, 300, 58, 10
local KEY_H = 46
local OPEN = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

export type Card = { id: string, name: string, about: string, here: boolean }

local TravelView = {}

local FACE = { home = "#E9C9A0", cases = "#7A2A4A", trade = "#D9C48E", store = "#BFD3D8" }

function TravelView.close(gui: Instance)
	local old = gui:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
end

function TravelView.isOpen(gui: Instance): boolean
	return gui:FindFirstChild(NAME) ~= nil
end

-- "close", or the key of a place.
function TravelView.find(gui: Instance, id: string): GuiObject?
	local frame = gui:FindFirstChild(NAME)
	local key = frame and frame:FindFirstChild(if id == "close" then "Close" else "Go_" .. id, true)
	return if key and key:IsA("GuiObject") then key else nil
end

function TravelView.open(gui: ScreenGui, cards: { Card }, go: (id: string) -> (), close: () -> ()): Frame
	TravelView.close(gui)
	local screen = gui.AbsoluteSize / Theme.scale()
	local w, h = math.min(W, screen.X - 24), math.min(H, screen.Y - 16)
	local frame = Theme.box(nil, NAME, 0, 0, w, h, color.panel, 16)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Active = true
	Theme.stroke(frame, color.line)
	Theme.title(frame, "Teleport", 14, 17, 200)
	local shut, shutFace = Theme.key(frame, "Close", color.raised, color.well, 10)
	shut.Position = UDim2.fromOffset(px(w - 58), px(7))
	shut.Size = UDim2.fromOffset(px(48), px(46))
	Theme.stroke(shut, color.line)
	Icons.draw(shutFace, "close", 15, 13, 18, color.text, color.raised)
	shut.Activated:Connect(close)

	local cardW, cardH = (w - 24 - (#cards - 1) * GAP) / #cards, h - HEAD - 16
	for i, card in cards do
		local one = Theme.box(
			frame,
			"Card_" .. card.id,
			12 + (i - 1) * (cardW + GAP),
			HEAD + 4,
			cardW,
			cardH,
			color.raised,
			12
		)
		one.ClipsDescendants = true
		local high = cardH - KEY_H - 64
		local plate =
			Theme.box(one, "PictureBox", 0, 0, cardW, high, Color3.fromHex((FACE :: any)[card.id]), 12)
		Icons.draw(plate, card.id, (cardW - high + 8) / 2, 4, high - 8, nil, plate.BackgroundColor3)
		local name = Theme.textAt(one, card.name, "number", color.text, 10, high + 6, cardW - 20, 24)
		Theme.fit(name, "number", cardW - 20)
		local about = Theme.textAt(one, card.about, "small", color.textMuted, 10, high + 30, cardW - 20, 20)
		Theme.fit(about, "small", cardW - 20)
		local b, face = Theme.key(
			one,
			"Go_" .. card.id,
			if card.here then color.well else color.accent,
			if card.here then color.well else color.accentShade,
			10
		)
		b.Position = UDim2.fromOffset(px(8), px(cardH - KEY_H - 8))
		b.Size = UDim2.fromOffset(px(cardW - 16), px(KEY_H))
		local label = Theme.textAt(
			face,
			if card.here then "You are here" else "Go",
			"item",
			if card.here then color.textMuted else color.ink,
			0,
			0,
			cardW - 16,
			KEY_H - 3
		)
		label.TextXAlignment = Enum.TextXAlignment.Center
		if card.here then
			b.Interactable = false
		else
			b.Activated:Connect(function()
				Theme.pop(b)
				go(card.id)
			end)
		end
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 0.88
	scale.Parent = frame
	TweenService:Create(scale, OPEN, { Scale = 1 }):Play()
	frame.Parent = gui
	return frame
end

return TravelView
