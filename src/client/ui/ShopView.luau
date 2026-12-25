--!strict
-- Draws a window with tabs, and a card with a picture for everything that is for sale, from plain data: the shop for
-- Robux (D55, RobuxController) and the Encore cases (D57, CaseController; ui/CaseView draws their cards). Only one of
-- them is open at a time. Keeps no state and decides nothing. Sizes are design pixels (ui/Theme).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Store = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("store"):WaitForChild("Store") :: ModuleScript
) :: any

local Gain = require(script.Parent:WaitForChild("Gain") :: ModuleScript) :: any
local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local color, px = Theme.color, Theme.px

-- Roblox's own picture of a Robux, which every client has.
local ROBUX = "rbxasset://textures/ui/common/robux@2x.png"
local W, H = 768, 500 -- at most
local HEAD, TABS = 58, 44
local GAP = 10
local KEY_H = 40
local OPEN = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local DEEP = Color3.fromHex("#141316")

export type Tab = { id: string, name: string, icon: string }
-- What stands on the key of a card: a price in Robux, or words.
-- `calm`: it does not buy anything.
export type Price = { robux: number?, text: string?, enabled: boolean, calm: boolean?, onClick: (() -> ())? }
export type Card = {
	key: string,
	name: string,
	about: string,
	face: Color3, -- behind the picture
	art: string?, -- an icon (shared/ui/IconArt), or ...
	picture: ((frame: Frame) -> ())?, -- ... whatever draws itself there
	badge: string?,
	gain: string?, -- what it brings, in large letters (ui/Gain)
	news: string?, -- instead of `about`, in the accent colour
	price: Price,
}
export type Shop = {
	name: string?, -- which window: "Shop", or "Encore"
	title: string?, -- "Shop"
	tabs: { Tab },
	tab: string,
	onTab: (id: string) -> (),
	onClose: () -> (),
	note: string?, -- a line over the cards
	cards: { Card },
	columns: number?, -- 4
	cardH: number?, -- 240
	page: string?, -- a page within the tab; then the tab can be tapped to go back
	-- Draws a card of its own kind instead of the usual one; the frame has its size already.
	draw: ((frame: Frame, card: any, w: number, h: number) -> ())?,
}

local ShopView = {}

local NAMES = { "Shop", "Encore" }

local function centred(
	parent: Instance,
	value: string,
	style: string,
	tint: Color3,
	y: number,
	w: number,
	h: number
)
	local label = Theme.textAt(parent, value, style, tint, 0, y, w, h)
	label.TextXAlignment = Enum.TextXAlignment.Center
	Theme.fit(label, style, w - 8)
	return label
end

-- Text over several lines.
function ShopView.paragraph(
	parent: Instance,
	value: string,
	style: string,
	tint: Color3,
	x: number,
	y: number,
	w: number,
	h: number
): TextLabel
	local t = Theme.textAt(parent, value, style, tint, x, y, w, h)
	t.TextWrapped = true
	t.TextTruncate = Enum.TextTruncate.None
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.LineHeight = 0.86
	return t
end

-- "[Robux] 249", in the middle of `w` design pixels.
function ShopView.robux(parent: Instance, amount: string, tint: Color3, y: number, w: number, h: number)
	local size = 17
	local wide = Theme.textWidth(amount, "number") / Theme.scale()
	local x = (w - size - 6 - wide) / 2
	local icon = Instance.new("ImageLabel")
	icon.Name = "Robux"
	icon.BackgroundTransparency = 1
	icon.Image = ROBUX
	icon.ImageColor3 = tint
	icon.Position = UDim2.fromOffset(px(x), px(y + (h - size) / 2))
	icon.Size = UDim2.fromOffset(px(size), px(size))
	icon.Parent = parent
	Theme.textAt(parent, amount, "number", tint, x + size + 6, y, wide + 6, h)
end

-- The key at the foot of a card.
function ShopView.priceKey(parent: Instance, price: Price, x: number, y: number, w: number): TextButton
	local on = price.enabled
	local b, face = Theme.key(
		parent,
		"Buy",
		if price.calm then color.face elseif on then color.accent else color.well,
		if price.calm then color.faceShade elseif on then color.accentShade else color.well,
		10
	)
	b.Position = UDim2.fromOffset(px(x), px(y))
	b.Size = UDim2.fromOffset(px(w), px(KEY_H))
	local tint = if on then color.ink else color.textMuted
	if price.robux then
		ShopView.robux(face, Store.withCommas(price.robux), tint, 0, w, KEY_H - 3)
	else
		centred(face, price.text or "", "item", tint, 0, w, KEY_H - 3)
	end
	local onClick = price.onClick
	if on and onClick then
		b.Activated:Connect(function()
			Theme.pop(b)
			onClick()
		end)
	else
		b.Interactable = false
	end
	return b
end

-- A few letters on a picture, at its right edge.
function ShopView.badge(parent: Instance, value: string, right: number, y: number, face: Color3, ink: Color3)
	local w = Theme.textWidth(value, "item") / Theme.scale() + 14
	local plate = Theme.box(parent, "Badge", right - w, y, w, 22, face, 11)
	plate.ZIndex = 5
	local label = centred(plate, value, "item", ink, 0, w, 22)
	label.ZIndex = 6
end

local function usual(frame: Frame, card: Card, w: number, h: number)
	local gainH = if card.gain then Gain.height("normal") + 5 else 0
	local high = h - 122 - gainH -- the text and the key need the rest
	local size = math.min(high - 12, 132)
	local plate = Theme.box(frame, "Picture", 0, 0, w, high, card.face, 12)
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))
	shade.Rotation = 90
	shade.Parent = plate
	-- A round of light behind it, like a lamp on a stage.
	local glow = Theme.box(
		frame,
		"Light",
		w / 2 - size / 2 - 5,
		high / 2 - size / 2 - 5,
		size + 10,
		size + 10,
		Color3.new(1, 1, 1),
		size
	)
	glow.BackgroundTransparency = 0.88
	if card.art then
		Icons.draw(frame, card.art, w / 2 - size / 2, high / 2 - size / 2, size)
	elseif card.picture then
		card.picture(plate)
	end
	if card.badge then
		ShopView.badge(frame, card.badge, w - 8, 8, color.face, color.ink)
	end
	Theme.fit(Theme.textAt(frame, card.name, "item", color.text, 10, high + 6, w - 20, 22), "item", w - 20)
	if card.gain then
		Gain.plate(frame, card.gain, 8, high + 30, "normal", w - 16)
	end
	local about = if card.news then card.news else card.about
	local tint = if card.news then color.accent else color.textMuted
	ShopView.paragraph(
		frame,
		about,
		"small",
		tint,
		10,
		high + gainH + 27,
		w - 20,
		h - high - gainH - 27 - KEY_H - 10
	)
	ShopView.priceKey(frame, card.price, 8, h - KEY_H - 8, w - 16)
end

-- Closes this window, or whichever is open.
function ShopView.close(gui: Instance, name: string?)
	for _, one in NAMES do
		local old = gui:FindFirstChild(one)
		if old and (name == nil or name == one) then
			old:Destroy()
		end
	end
end

function ShopView.isOpen(gui: Instance, name: string?): boolean
	return gui:FindFirstChild(name or "Shop") ~= nil
end

-- Opening the shop while it is open refreshes it in place.
function ShopView.open(gui: ScreenGui, shop: Shop): Frame
	local windowName = shop.name or "Shop"
	for _, other in NAMES do
		if other ~= windowName then
			ShopView.close(gui, other)
		end
	end
	local old = gui:FindFirstChild(windowName)
	local scroll = Vector2.zero
	if old then
		local list = old:FindFirstChild("Cards", true)
		if
			old:GetAttribute("Tab") == shop.tab .. (shop.page or "")
			and list
			and list:IsA("ScrollingFrame")
		then
			scroll = list.CanvasPosition
		end
		old:Destroy()
	end
	local screen = gui.AbsoluteSize / Theme.scale()
	local w, h = math.min(W, screen.X - 24), math.min(H, screen.Y - 16)
	local frame = Theme.box(nil, windowName, 0, 0, w, h, color.panel, 16)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Active = true
	frame:SetAttribute("Tab", shop.tab .. (shop.page or ""))
	Theme.stroke(frame, color.line)

	local title = shop.title or "Shop"
	Theme.title(frame, title, 14, 17, 200)
	local close, closeFace = Theme.key(frame, "PanelClose", color.raised, color.well, 10)
	close.Position = UDim2.fromOffset(px(w - 58), px(7))
	close.Size = UDim2.fromOffset(px(48), px(46))
	Theme.stroke(close, color.line)
	Icons.draw(closeFace, "close", 15, 13, 18, color.text, color.raised)
	close.Activated:Connect(shop.onClose)

	-- The tabs, between the title and the close key.
	local x = math.max(96, 44 + Theme.textWidth(title, "title") / Theme.scale())
	local each = math.min(132, (w - 58 - 10 - x) / #shop.tabs - 6)
	for _, tab in shop.tabs do
		local here = tab.id == shop.tab
		local b, face = Theme.key(
			frame,
			"Tab_" .. tab.id,
			if here then color.face else color.raised,
			if here then color.faceShade else color.well,
			10
		)
		b.Position = UDim2.fromOffset(px(x), px(9))
		b.Size = UDim2.fromOffset(px(each), px(TABS))
		local tint = if here then color.ink else color.text
		local size = 32
		local wide = math.min(Theme.textWidth(tab.name, "item") / Theme.scale(), each - size - 18)
		local at = (each - size - 6 - wide) / 2
		Icons.draw(
			face,
			tab.icon,
			at,
			(TABS - 3 - size) / 2,
			size,
			tint,
			if here then color.face else color.raised
		)
		Theme.fit(
			Theme.textAt(face, tab.name, "item", tint, at + size + 6, 0, wide + 4, TABS - 3),
			"item",
			wide
		)
		if not here or shop.page then
			b.Activated:Connect(function()
				shop.onTab(tab.id)
			end)
		end
		x += each + 6
	end

	local top = HEAD + 4
	if shop.note then
		ShopView.paragraph(frame, shop.note, "small", color.textMuted, 16, top, w - 32, 30)
		top += if Theme.textWidth(shop.note, "small") / Theme.scale() > w - 40 then 32 else 19
	end
	local list = Instance.new("ScrollingFrame")
	list.Name = "Cards"
	list.Position = UDim2.fromOffset(px(12), px(top))
	list.Size = UDim2.fromOffset(px(w - 18), px(h - top - 8))
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = px(5)
	list.ScrollBarImageColor3 = color.line
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	local columns = shop.columns or 4
	local cardW = (w - 24 - 8 - (columns - 1) * GAP) / columns
	local rows = math.ceil(#shop.cards / columns)
	local cardH = shop.cardH or 240
	if rows == 1 then -- a single row uses the room there is
		cardH = math.clamp(h - top - 16, cardH, 1.4 * cardH)
	end
	for i, card in shop.cards do
		local column, row = (i - 1) % columns, (i - 1) // columns
		local one = Theme.box(
			list,
			"Card_" .. card.key,
			column * (cardW + GAP),
			row * (cardH + GAP),
			cardW,
			cardH,
			color.raised,
			12
		)
		one.ClipsDescendants = true
		if shop.draw then
			shop.draw(one, card, cardW, cardH)
		else
			usual(one, card, cardW, cardH)
		end
	end
	list.CanvasSize = UDim2.fromOffset(0, px(rows * (cardH + GAP)))
	list.CanvasPosition = scroll
	list.Parent = frame

	if not old then
		local scale = Instance.new("UIScale")
		scale.Scale = 0.88
		scale.Parent = frame
		TweenService:Create(scale, OPEN, { Scale = 1 }):Play()
	end
	frame.Parent = gui
	return frame
end

ShopView.DEEP = DEEP
ShopView.KEY_H = KEY_H

return ShopView
