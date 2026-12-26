--!strict
-- A simple modal list panel in the look of the HUD (ui/Theme): its title at the top, rows with a picture,
-- what they bring in, and one or two keys. Used by the clients, gear, quest, staff, city and shop lists. Touch
-- targets stay >= 44 px (GDD 3.5).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Money = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("economy"):WaitForChild("Money") :: ModuleScript
) :: any
local ui = script.Parent.Parent:WaitForChild("ui")
local Gain = require(ui:WaitForChild("Gain") :: ModuleScript) :: any
local Icons = require(ui:WaitForChild("Icons") :: ModuleScript) :: any
local ModelThumb = require(ui:WaitForChild("ModelThumb") :: ModuleScript) :: any
local Pictures = require(ui:WaitForChild("Pictures") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any
local Windows = require(ui:WaitForChild("Windows") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any

local color = Theme.color
local px = Theme.px

export type Row = {
	text: string,
	sub: string?,
	model: string?, -- picture on the left (UiModels name)
	icon: string?, -- or an icon (shared/ui/IconArt)
	tag: { text: string, color: Color3, ink: Color3 }?, -- a pill before the text
	cash: number?, -- what it brings in, in gold
	reputation: number?,
	gain: string?, -- what it brings, on a bright plate in large letters (ui/Gain)
	aside: string?, -- a few words behind that
	hurry: boolean?, -- in red
	progress: number?, -- 0..1, a bar along the bottom
	button: string?, -- without one the row only tells something
	buttonIcon: string?, -- a symbol before the word
	secondIcon: string?,
	cost: number?, -- a price under the word on the button
	enabled: boolean?,
	onClick: (() -> ())?,
	secondButton: string?,
	onSecond: (() -> ())?,
	secondCalm: boolean?, -- it does no harm: not in red
	dark: boolean?, -- the picture as a dark shape only
	mark: string?, -- a name for the button, for the tutorial (Panel.find)
}

-- All in design pixels (ui/Theme).
local MIN_W, MAX_W, MIN_H, MAX_H = 490, 660, 210, 560 -- a row has room for its text on a small phone
local HEAD_H, ROW_GAP = 72, 7
local BUTTON_W, SECOND_W, BUTTON_H = 106, 84, 48
local GAP = 8
local ROW_H, PILL_ROW_H = 66, 95
local GOLD_FACE = Color3.fromHex("#4A3617") -- behind what a client pays
local GOLD_TEXT = Color3.fromHex("#FFD27A")
local OPEN = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local Panel = {}

local current: Frame? = nil
local currentTitle: string? = nil
local currentList: ScrollingFrame? = nil

-- The grade of a special band (config/bands) as the pill of a row.
function Panel.gradeTag(grade: any): any
	return {
		text = grade.displayName,
		color = Color3.fromHex(grade.color),
		ink = Color3.fromHex(grade.ink),
	}
end

function Panel.close()
	if current then
		current:Destroy()
		current = nil
		currentTitle = nil
		currentList = nil
	end
end

-- Text that gets smaller until it fits. `right`: design pixels to keep free on the right of `parent`.
local function fitted(
	parent: Instance,
	value: string,
	style: string,
	tint: Color3,
	x: number,
	y: number,
	right: number,
	h: number
): TextLabel
	local t = Theme.text(parent, value, style, tint)
	t.Position = UDim2.fromOffset(px(x), px(y))
	t.Size = UDim2.new(1, -px(x + right), 0, px(h))
	t.TextTruncate = Enum.TextTruncate.None
	t.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = Theme.textSize(style)
	limit.MinTextSize = 8
	limit.Parent = t
	return t
end

-- "[gold pick] 1,250" on a plate. Returns where it ends.
local function pill(
	parent: Instance,
	icon: string,
	value: string,
	x: number,
	y: number,
	face: Color3,
	rim: Color3,
	tint: Color3
): number
	local textW = Theme.textWidth(value, "number") / Theme.scale()
	local w = textW + 41
	local plate = Theme.box(parent, "Pill_" .. icon, x, y, w, 28, face, 14)
	Theme.stroke(plate, rim)
	Icons.draw(plate, icon, 5, 3, 22)
	Theme.textAt(plate, value, "number", tint, 31, 0, textW + 4, 28)
	return x + w + 8
end

local function word(face: Instance, value: string, tint: Color3, y: number, h: number)
	local label = Theme.textAt(face, value, "item", tint, 0, y, 0, h)
	label.Size = UDim2.new(1, 0, 0, px(h))
	label.TextXAlignment = Enum.TextXAlignment.Center
	return label
end

-- A key at the right end of a row, `right` design pixels from its edge.
local function rowKey(
	parent: Frame,
	name: string,
	right: number,
	w: number,
	value: string,
	look: any
): TextButton
	local b, face = Theme.key(parent, name, look.face, look.lip, 10)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -px(right), 0.5, 0)
	b.Size = UDim2.fromOffset(px(w), px(BUTTON_H))
	if look.stroke then
		Theme.stroke(b, look.stroke)
	end
	if look.cost then
		Theme.fit(word(face, value, look.ink, 4, 19), "item", w - 12)
		local price = Money.short(look.cost)
		local priceW = math.min(Theme.textWidth(price, "item") / Theme.scale(), w - 30)
		local at = (w - priceW - 19) / 2
		Icons.draw(face, "cash", at, 23, 16, nil, look.face)
		local label = Theme.textAt(face, price, "item", look.ink, at + 19, 21, priceW, 20)
		Theme.fit(label, "item", priceW)
	elseif look.icon then
		local wide = math.min(Theme.textWidth(value, "item") / Theme.scale(), w - 36)
		local at = (w - wide - 21) / 2
		Icons.draw(face, look.icon, at, (BUTTON_H - 19) / 2, 16, look.ink, look.face)
		Theme.fit(
			Theme.textAt(face, value, "item", look.ink, at + 21, 0, wide + 3, BUTTON_H - 3),
			"item",
			wide
		)
	else
		Theme.fit(word(face, value, look.ink, 0, BUTTON_H - 3), "item", w - 12)
	end
	return b
end

-- The pills and plates of a row need a line of their own.
local function hasPills(row: Row): boolean
	return row.cash ~= nil or row.reputation ~= nil or row.gain ~= nil
end

-- `wide`: of the panel, in design pixels. `kept`: the pictures of the list this one takes the place of.
local function addRow(list: ScrollingFrame, index: number, row: Row, wide: number, kept: any)
	local pills = hasPills(row)
	local h = if pills then PILL_ROW_H else ROW_H
	local r = Theme.box(list, "Row" .. index, 0, 0, 0, h, color.raised, 10)
	r.LayoutOrder = index
	r.Size = UDim2.new(1, -px(10), 0, px(h))
	local left = 12
	if row.model or row.icon then
		local size = if pills then 62 else 52
		local picture = Theme.box(r, "PictureBox", 7, (h - size) / 2, size, size, color.faceShade, 8)
		if row.model then
			Pictures.put(kept, row.model .. (if row.dark then "/dark" else ""), picture, function()
				return ModelThumb.new(picture, row.model, row.dark)
			end)
		else
			local room = if Icons.isSticker(row.icon) then 2 else 8
			Icons.draw(picture, row.icon, room, room, size - 2 * room, color.ink, color.faceShade)
		end
		left = size + 17
	end
	local right = 10
		+ (if row.button then BUTTON_W + GAP else 0)
		+ (if row.secondButton then SECOND_W + GAP else 0)
	local at = left
	local tag = row.tag
	if tag then
		local w = Theme.textWidth(tag.text, "small") / Theme.scale() + 16
		local plate = Theme.box(r, "Tag", at, 8, w, 19, tag.color, 9.5)
		local label = Theme.text(plate, tag.text, "small", tag.ink)
		label.TextXAlignment = Enum.TextXAlignment.Center
		at += w + 7
	end
	fitted(r, row.text, "item", color.text, at, 7, right, 21)
	if pills then
		local x = left
		if row.gain then
			local room = math.max(120, wide - left - right - 30)
			local _, w = Gain.plate(r, row.gain, x, 31, "normal", room)
			x += w + 8
		end
		if row.cash then
			x = pill(r, "cash", Money.short(row.cash), x, 30, GOLD_FACE, color.accent, GOLD_TEXT)
		end
		if row.reputation then
			x = pill(r, "reputation", "+" .. row.reputation, x, 30, color.panel, color.line, color.text)
		end
		if row.aside then
			fitted(r, row.aside, "small", if row.hurry then color.bad else color.text, x, 35, right, 18)
		end
	end
	if row.sub then
		local label = fitted(r, row.sub, "small", color.textMuted, left, if pills then 61 else 28, right, 31)
		label.TextWrapped = true
		label.TextYAlignment = if pills then Enum.TextYAlignment.Center else Enum.TextYAlignment.Top
	end
	if row.progress then
		local track = Theme.box(r, "Track", left, h - 6, 0, 3, color.well, 1.5)
		track.Size = UDim2.new(1, -px(left + right), 0, px(3))
		local bar = Theme.box(track, "Bar", 0, 0, 0, 3, color.accent, 1.5)
		bar.Size = UDim2.fromScale(math.clamp(row.progress, 0, 1), 1)
	end
	if not row.button then
		return
	end
	local on = row.enabled == true
	local b = rowKey(r, row.mark or "Button", 10, BUTTON_W, row.button, {
		face = if on then color.accent else color.well,
		lip = if on then color.accentShade else color.well,
		ink = if on then color.ink else color.textMuted,
		cost = row.cost,
		icon = row.buttonIcon,
	})
	local onClick = row.onClick
	if on and onClick then
		b.Activated:Connect(function()
			Theme.pop(b)
			onClick()
		end)
	else
		b.Interactable = false
	end
	-- Optional secondary action (e.g. Decline), always enabled, to the left of the main one.
	local second, onSecond = row.secondButton, row.onSecond
	if second and onSecond then
		local b2 = rowKey(r, "Second", 10 + BUTTON_W + GAP, SECOND_W, second, {
			face = color.panel,
			lip = color.well,
			ink = if row.secondCalm then color.accent else color.bad,
			stroke = color.line,
			icon = row.secondIcon,
		})
		b2.Activated:Connect(function()
			Theme.pop(b2)
			onSecond()
		end)
	end
end

-- Opening the panel that is already open refreshes it in place: no animation, same scroll.
-- `onClosed` runs when the player closes it with the X. `keep`: the window it is about, which stays behind it
-- (ui/Windows).
function Panel.open(title: string, rows: { Row }, onClosed: (() -> ())?, keep: string?)
	Windows.opening("Panel", keep)
	local refresh = current ~= nil and currentTitle == title
	local scroll = if refresh and currentList then currentList.CanvasPosition else Vector2.zero
	local before = if refresh then current else nil
	if not refresh then
		Panel.close()
	end
	local kept = Pictures.of(before)
	local frame = Theme.box(nil, "Panel", 0, 0, 0, 0, color.panel, 16)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	-- As high as its rows, up to most of the screen; then they can be pushed.
	local high = HEAD_H + 6
	for _, row in rows do
		high += (if hasPills(row) then PILL_ROW_H else ROW_H) + ROW_GAP
	end
	local most = math.min(px(MAX_H), 0.86 * HudController.gui().AbsoluteSize.Y)
	frame.Size = UDim2.new(0.62, 0, 0, math.clamp(px(high), math.min(px(MIN_H), most), most))
	Theme.stroke(frame, color.line)
	local size = Instance.new("UISizeConstraint")
	size.MinSize = Vector2.new(math.min(px(MIN_W), HudController.gui().AbsoluteSize.X - 24), 0)
	size.MaxSize = Vector2.new(px(MAX_W), math.huge)
	size.Parent = frame
	local scale = Instance.new("UIScale")
	scale.Scale = if refresh then 1 else 0.85
	scale.Parent = frame

	Theme.title(frame, title, 14, 18, MIN_W - 90)
	local close, closeFace = Theme.key(frame, "PanelClose", color.raised, color.well, 10)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -px(10), 0, px(8))
	close.Size = UDim2.fromOffset(px(48), px(46))
	Theme.stroke(close, color.line)
	Icons.draw(closeFace, "close", 15, 13, 18, color.text, color.raised)
	close.Activated:Connect(function()
		Panel.close()
		if onClosed then
			onClosed()
		end
	end)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(px(12), px(62))
	list.Size = UDim2.new(1, -px(20), 1, -px(HEAD_H))
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = px(5)
	list.ScrollBarImageColor3 = color.line
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, px(ROW_GAP))
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	list.Parent = frame

	if #rows == 0 then
		fitted(list, "Nothing here yet.", "item", color.textMuted, 4, 0, 10, 40)
	end
	local wide = math.clamp(0.62 * HudController.gui().AbsoluteSize.X / Theme.scale(), MIN_W, MAX_W)
	if refresh then
		frame.Parent = HudController.gui() -- before its pictures move in
	end
	for index, row in rows do
		addRow(list, index, row, wide, kept)
	end
	if before then
		before:Destroy()
	end
	frame.Parent = HudController.gui()
	if refresh then
		list.CanvasPosition = scroll
	else
		TweenService:Create(scale, OPEN, { Scale = 1 }):Play()
	end
	current = frame
	currentTitle = title
	currentList = list
end

-- A button of the open list by its `mark`; "PanelClose" is the X.
function Panel.find(mark: string): GuiObject?
	local found = current and current:FindFirstChild(mark, true)
	return if found and found:IsA("GuiObject") then found else nil
end

-- `title` (optional): only if it is this one.
function Panel.isOpen(title: string?): boolean
	return current ~= nil and (title == nil or currentTitle == title)
end

Windows.register("Panel", {
	close = Panel.close,
	isOpen = function()
		return current ~= nil
	end,
})

return Panel
