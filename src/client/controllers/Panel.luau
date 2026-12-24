--!strict
-- A simple modal list panel (title, rows with a picture and an action button, close button), used by the
-- shop, clients and gear lists. Scale-based with size constraints and >= 44 px touch targets (GDD 3.5).
local TweenService = game:GetService("TweenService")

local ModelThumb =
	require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("ModelThumb") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any

export type Row = {
	text: string,
	sub: string?,
	model: string?, -- picture on the left (UiModels name)
	tag: { text: string, color: Color3, ink: Color3 }?, -- a pill before the text
	button: string?, -- without one the row only tells something
	enabled: boolean?,
	onClick: (() -> ())?,
	secondButton: string?,
	onSecond: (() -> ())?,
	secondCalm: boolean?, -- it does no harm: not in red
	dark: boolean?, -- the picture as a dark shape only
	mark: string?, -- a name for the button, for the tutorial (Panel.find)
}

local MIN_WIDTH = 490 -- px, so that a row has room for its text on a small phone
local BUTTON_W, SECOND_W = 106, 84
local GAP = 8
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

local function text(parent: Instance, value: string, size: UDim2, maxText: number, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Text = value
	t.TextColor3 = color
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = maxText
	c.MinTextSize = 10
	c.Parent = t
	t.Parent = parent
	return t
end

-- Opening the panel that is already open refreshes it in place: no animation, same scroll.
-- `onClosed` runs when the player closes it with the X.
function Panel.open(title: string, rows: { Row }, onClosed: (() -> ())?)
	local refresh = current ~= nil and currentTitle == title
	local scroll = if refresh and currentList then currentList.CanvasPosition else Vector2.zero
	Panel.close()
	local style = HudController.style()
	local frame = Instance.new("Frame")
	frame.Name = "Panel"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(0.62, 0.86)
	frame.BackgroundColor3 = style.panel
	frame.BackgroundTransparency = 0.05
	style.corner(frame, 16)
	local size = Instance.new("UISizeConstraint")
	size.MinSize = Vector2.new(math.min(MIN_WIDTH, HudController.gui().AbsoluteSize.X - 24), 260)
	size.MaxSize = Vector2.new(660, 560)
	size.Parent = frame
	local scale = Instance.new("UIScale")
	scale.Scale = if refresh then 1 else 0.85
	scale.Parent = frame

	text(frame, title, UDim2.new(1, -90, 0, 40), 24, style.cream).Position = UDim2.fromOffset(16, 10)
	local close = Instance.new("TextButton")
	close.Name = "PanelClose"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(48, 44)
	close.Text = "X"
	close.Font = Enum.Font.GothamBold
	close.TextScaled = true
	close.TextColor3 = style.cream
	close.BackgroundColor3 = style.bad
	style.corner(close, 10)
	close.Parent = frame
	close.Activated:Connect(function()
		Panel.close()
		if onClosed then
			onClosed()
		end
	end)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(12, 60)
	list.Size = UDim2.new(1, -24, 1, -72)
	list.BackgroundTransparency = 1
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.Parent = list
	list.Parent = frame

	if #rows == 0 then
		text(list, "Nothing here yet.", UDim2.new(1, 0, 0, 40), 18, style.cream)
	end
	for index, row in rows do
		local r = Instance.new("Frame")
		r.LayoutOrder = index
		r.Size = UDim2.new(1, -8, 0, 64)
		r.BackgroundColor3 = Color3.fromRGB(0x33, 0x2D, 0x36)
		style.corner(r, 10)
		r.Parent = list
		local left = 12
		if row.model then
			local picture = Instance.new("Frame")
			picture.Name = "PictureBox"
			picture.Position = UDim2.fromOffset(6, 6)
			picture.Size = UDim2.fromOffset(52, 52)
			picture.BackgroundColor3 = Color3.fromRGB(0xE3, 0xD3, 0xB6)
			style.corner(picture, 8)
			picture.Parent = r
			ModelThumb.new(picture, row.model, row.dark)
			left = 68
		end
		local buttons = 10
			+ (if row.button then BUTTON_W + GAP else 0)
			+ (if row.secondButton then SECOND_W + GAP else 0)
		local at = left
		local tag = row.tag
		if tag then
			local w = 9 * #tag.text + 18
			local pill = text(r, tag.text, UDim2.fromOffset(w, 20), 13, tag.ink)
			pill.Name = "Tag"
			pill.TextXAlignment = Enum.TextXAlignment.Center
			pill.Position = UDim2.fromOffset(at, 9)
			pill.BackgroundTransparency = 0
			pill.BackgroundColor3 = tag.color
			style.corner(pill, 10)
			at += w + 8
		end
		local main = text(r, row.text, UDim2.new(1, -buttons - at, 0, 26), 18, style.cream)
		main.Position = UDim2.fromOffset(at, 6)
		if row.sub then
			local label =
				text(r, row.sub, UDim2.new(1, -buttons - left, 0, 30), 14, Color3.fromRGB(0xC9, 0xC0, 0xB4))
			label.Position = UDim2.fromOffset(left, 32)
			label.Font = Enum.Font.Gotham
			label.TextWrapped = true
		end
		if not row.button then
			continue
		end
		local b = Instance.new("TextButton")
		b.Name = row.mark or "Button"
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -10, 0.5, 0)
		b.Size = UDim2.fromOffset(BUTTON_W, 46)
		b.Text = row.button
		b.Font = Enum.Font.GothamBold
		b.TextScaled = true
		b.TextColor3 = style.cream
		b.BackgroundColor3 = if row.enabled then style.good else Color3.fromRGB(0x5A, 0x55, 0x5C)
		b.AutoButtonColor = row.enabled
		style.corner(b, 10)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.Parent = b
		b.Parent = r
		local onClick = row.onClick
		if row.enabled and onClick then
			b.Activated:Connect(function()
				style.pop(b)
				onClick()
			end)
		end
		-- Optional secondary action (e.g. Decline), always enabled, to the left of the main one.
		local second = row.secondButton
		local onSecond = row.onSecond
		if second and onSecond then
			local b2 = Instance.new("TextButton")
			b2.AnchorPoint = Vector2.new(1, 0.5)
			b2.Position = UDim2.new(1, -10 - BUTTON_W - GAP, 0.5, 0)
			b2.Size = UDim2.fromOffset(SECOND_W, 46)
			b2.Text = second
			b2.Font = Enum.Font.GothamBold
			b2.TextScaled = true
			b2.TextColor3 = if row.secondCalm then style.panel else style.cream
			b2.BackgroundColor3 = if row.secondCalm then style.mid else style.bad
			style.corner(b2, 10)
			local pad2 = Instance.new("UIPadding")
			pad2.PaddingLeft = UDim.new(0, 8)
			pad2.PaddingRight = UDim.new(0, 8)
			pad2.Parent = b2
			b2.Parent = r
			b2.Activated:Connect(function()
				style.pop(b2)
				onSecond()
			end)
		end
	end

	local offer = HudController.gui():FindFirstChild("Offer") -- the card of BandGearController
	if offer then
		offer:Destroy()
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

return Panel
