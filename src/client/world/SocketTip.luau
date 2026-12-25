--!strict
-- The words that float up over a socket when the player points at it (D54): what it is, what it is for, and what
-- happens with the cable in their hand. On a phone they come with the finger that drags a cable.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("Theme") :: ModuleScript) :: any

local color, px = Theme.color, Theme.px
local UP = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local W = 236 -- design pixels, at most
local LOW, HIGH = 0.7, 1.25 -- studs over the socket: where it starts and where it stays

-- `note`: about the cable in hand; `good`: whether that is good news.
export type Tip = {
	title: string,
	kind: string,
	about: string,
	tint: Color3,
	note: string?,
	good: boolean?,
}

local SocketTip = {}

local shown: { [string]: { gui: BillboardGui, part: BasePart, key: string } } = {}

local function keyOf(tip: Tip): string
	return tip.title .. "|" .. (tip.note or "")
end

local function draw(tip: Tip, part: BasePart): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "SocketTip"
	gui.Adornee = part
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.StudsOffsetWorldSpace = Vector3.new(0, LOW, 0)
	gui.SizeOffset = Vector2.new(0, 0.5) -- it stands on its point
	gui.ClipsDescendants = false

	local text = {
		{ tip.title, "item", color.text },
		{ tip.kind, "small", tip.tint },
		{ tip.about, "small", color.textMuted },
	}
	if tip.note then
		table.insert(text, { tip.note, "small", if tip.good then color.good else color.bad })
	end
	local w, h = 0, 8
	local lines = {}
	for i, line in text do
		if line[1] ~= "" then
			local wide = math.min(W - 34, Theme.textWidth(line[1], line[2]) / Theme.scale())
			w = math.max(w, wide)
			table.insert(
				lines,
				{ value = line[1], style = line[2], tint = line[3], y = h, h = if i == 1 then 20 else 16 }
			)
			h += if i == 1 then 20 else 16
		end
	end
	w += 34
	h += 8
	gui.Size = UDim2.fromOffset(px(w), px(h + 8))
	local plate = Theme.box(gui, "Plate", 0, 0, w, h, color.panel, 10)
	Theme.stroke(plate, color.line)
	Theme.box(plate, "Connector", 9, 10, 5, h - 20, tip.tint, 2.5)
	for _, line in lines do
		local label = Theme.textAt(plate, line.value, line.style, line.tint, 22, line.y, w - 30, line.h)
		Theme.fit(label, line.style, w - 30)
	end
	local point = Theme.box(gui, "Point", w / 2 - 5, h - 5, 10, 10, color.panel)
	point.Rotation = 45
	point.ZIndex = 0
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

-- Shows a tip over a socket, or takes it away. `slot`: several can be up at once, one for each name.
function SocketTip.show(slot: string, part: BasePart?, tip: Tip?)
	local now = shown[slot]
	if now and (not (part and tip) or now.part ~= part or now.key ~= keyOf(tip) or not part.Parent) then
		now.gui:Destroy()
		shown[slot] = nil
		now = nil
	end
	if part and tip and not now then
		local gui = draw(tip, part)
		shown[slot] = { gui = gui, part = part, key = keyOf(tip) }
		TweenService:Create(gui, UP, { StudsOffsetWorldSpace = Vector3.new(0, HIGH, 0) }):Play()
	end
end

function SocketTip.clear()
	for slot in shown do
		SocketTip.show(slot, nil, nil)
	end
end

return SocketTip
