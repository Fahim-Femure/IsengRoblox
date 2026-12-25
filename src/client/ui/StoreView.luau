--!strict
-- Draws the Music Store's screens (D37) from plain data: the card of one item, the panel of a section
-- with its tabs, the Browse key and the price tags. Keeps no state and decides nothing. Design: Figma
-- page "Music Store", sheets 5; sizes are design pixels, see Theme.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local StoreProps = require(Shared:WaitForChild("ui"):WaitForChild("StoreProps") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local store = require(Shared:WaitForChild("config"):WaitForChild("store") :: ModuleScript) :: any

local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local ModelThumb = require(script.Parent:WaitForChild("ModelThumb") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local color = Theme.color
local px = Theme.px

local GOOD_FACE, GOOD_LIP = Color3.fromHex("#2F4A36"), Color3.fromHex("#243A2A")
local KEY_H = 44
local WIDE_CARD, TALL_CARD = Vector2.new(456, 136), Vector2.new(264, 376)

export type Look = { state: string, player: any } -- Store.ItemState and Store.Player

local StoreView = {}

local function widthOf(value: string, style: string): number
	return Theme.textWidth(value, style) / Theme.scale()
end

local function paragraph(
	parent: Instance,
	value: string,
	style: string,
	tint: Color3,
	x: number,
	y: number,
	w: number,
	h: number
)
	local t = Theme.textAt(parent, value, style, tint, x, y, w, h)
	t.TextWrapped = true
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.LineHeight = 0.82
end

-- The model of an item, new every time: the card turns it.
local function modelOf(item: any): Model?
	local folder = ReplicatedStorage:FindFirstChild(UiModels.FOLDER)
	local function copy(name: string?): Model?
		local source = folder and name and folder:FindFirstChild(name)
		return if source and source:IsA("Model") then source:Clone() else nil
	end
	if item.prop then
		local prop = StoreProps.build(item.prop)
		local plug = copy(UiModels.plugOf(item.ref or ""))
		if plug then
			plug:ScaleTo(1.4)
			plug:PivotTo(CFrame.identity)
			plug.Parent = prop
		end
		return prop
	end
	return copy(UiModels.device(item.ref, 2))
end

-- `aside`: width on the left kept free for a badge.
local function picture(
	parent: Instance,
	item: any,
	x: number,
	y: number,
	w: number,
	h: number,
	spin: boolean,
	aside: number?
)
	local soon = item.shop == nil
	local box = Theme.box(parent, "PictureBox", x, y, w, h, if soon then color.faceShade else color.face, 8)
	box.ClipsDescendants = true
	if spin then
		-- The turntable it stands on.
		local plate = Theme.box(box, "Turntable", w * 0.18, h - 25, w * 0.64, 16, color.faceShade, 8)
		if soon then
			plate.BackgroundColor3 = color.faceLine
		end
		Icons.draw(box, "turn", w - 22, h - 22, 14, color.inkMuted)
	end
	local model = modelOf(item)
	if model then
		local left = 6 + (aside or 0)
		local stage = if spin
			then Theme.box(box, "Stage", left, 5, w - left - 6, h - 18)
			else Theme.box(box, "Stage", left, 2, w - left - 6, h - 4)
		ModelThumb.show(stage, model, spin)
	end
end

local BADGE: { [string]: { icon: string, text: string, face: Color3, tint: Color3 } } = {
	needed = { icon = "alert", text = "Needed", face = color.accent, tint = color.ink },
	locked = { icon = "lock", text = "Locked", face = color.panel, tint = color.warn },
	owned = { icon = "check", text = "Owned", face = GOOD_FACE, tint = color.good },
	bought = { icon = "check", text = "Bought", face = GOOD_FACE, tint = color.good },
	soon = { icon = "clock", text = "Coming soon", face = color.panel, tint = color.textMuted },
}

local function badge(parent: Instance, x: number, y: number, state: string)
	local b = BADGE[state]
	if not b then
		return
	end
	local w = widthOf(b.text, "badge") + 29
	local frame = Theme.box(parent, "Badge", x, y, w, 19, b.face, 9.5)
	frame.ZIndex = 4
	Icons.draw(frame, b.icon, 6, 3.5, 12, b.tint, b.face)
	Theme.textAt(frame, b.text, "badge", b.tint, 22, 0, w - 24, 19)
end

-- The button of a card: buys, or says why not.
local function action(parent: Instance, x: number, y: number, w: number, item: any, look: Look, buy: () -> ())
	local state, player = look.state, look.player
	if state == "buy" or state == "needed" then
		local b, face = Theme.key(parent, "Buy", color.accent, color.accentShade, 8)
		b.Position = UDim2.fromOffset(px(x), px(y))
		b.Size = UDim2.fromOffset(px(w), px(KEY_H))
		local price = Money.short(Store.price(item, player))
		local wordW, priceW = widthOf("Buy", "item"), widthOf(price, "item")
		local at = (w - wordW - priceW - 27) / 2
		Theme.textAt(face, "Buy", "item", color.ink, at, 0, wordW, KEY_H - 3)
		Icons.draw(face, "cash", at + wordW + 5, 11, 19, nil, color.accent)
		Theme.textAt(face, price, "item", color.ink, at + wordW + 26, 0, priceW, KEY_H - 3)
		b.Activated:Connect(function()
			Theme.pop(b)
			buy()
		end)
		return
	end
	local good = state == "owned" or state == "bought"
	local text, icon = "Coming soon", "clock"
	if state == "short" then
		text = string.format("Need %s more", Money.short(Store.price(item, player) - player.cash))
		icon = "alert"
	elseif state == "locked" then
		text = string.format("Reputation %d/%d", player.reputation, Store.minReputation(item))
		icon = "lock"
	elseif good then
		text, icon = if state == "owned" then "Owned" else "Bought", "check"
	end
	local tint = if good then color.good else color.textMuted
	local frame = Theme.box(parent, "Action", x, y, w, KEY_H, if good then GOOD_FACE else color.well, 8)
	Theme.stroke(frame, if good then GOOD_LIP else color.line)
	local style = if widthOf(text, "item") + 26 > w - 14 then "body" else "item"
	local textW = widthOf(text, style)
	local at = math.max(6, (w - textW - 24) / 2)
	Icons.draw(frame, icon, at, 14, 16, tint, frame.BackgroundColor3)
	local label = Theme.textAt(frame, text, style, tint, at + 23, 0, w - at - 25, KEY_H)
	Theme.fit(label, style, w - at - 27)
end

local SMALLEST = 0.8 -- how far the note may shrink to fit
local NOTE_COLOR: { [string]: Color3 } = { needed = color.accent, short = color.bad, bought = color.good }

-- The line under the description. Left out where it would have to shrink too far to be read; the badge
-- and the button tell the most important part of it.
local function note(parent: Instance, item: any, look: Look, style: string, x: number, y: number, w: number)
	local text = Store.note(item, look.player, look.state)
	if widthOf(text, style) * SMALLEST > w then
		return
	end
	local label = Theme.textAt(parent, text, style, NOTE_COLOR[look.state] or color.textMuted, x, y, w, 18)
	Theme.fit(label, style, w - 1)
end

local function closeKey(parent: Instance, x: number, y: number, close: () -> ())
	local b, face = Theme.key(parent, "Close", color.raised, color.well, 8)
	b.Position = UDim2.fromOffset(px(x), px(y))
	b.Size = UDim2.fromOffset(px(KEY_H), px(KEY_H))
	b.ZIndex = 5
	Icons.draw(face, "close", 13, 11, 18, color.text, color.raised)
	b.Activated:Connect(close)
end

-- One item, big: lying on a phone, standing on larger screens. `room`: the width there is, at most.
function StoreView.card(
	parent: Instance,
	item: any,
	look: Look,
	short: boolean,
	room: number,
	buy: () -> (),
	close: () -> ()
): Frame
	if short then
		local w, h = math.min(WIDE_CARD.X, room), WIDE_CARD.Y
		local pictureW = if w < 420 then 104 else 138
		local frame = Theme.box(parent, "ItemCard", 0, 0, w, h, color.panel, 12)
		Theme.stroke(frame, color.line)
		picture(frame, item, 8, 8, pictureW, h - 16, true)
		badge(frame, 13, 13, look.state)
		local x = pictureW + 20
		local name = Theme.textAt(frame, item.name, "number", color.text, x, 8, w - x - 58, 24)
		Theme.fit(name, "number", w - x - 60)
		paragraph(frame, item.use, "body", color.textMuted, x, 34, w - x - 58, 40)
		-- On the narrowest phones the price needs less room than a reason not to sell.
		local sells = look.state == "buy" or look.state == "needed"
		local actionW = if sells and w < 360 then 116 else 150
		note(frame, item, look, "body", x, h - 41, w - x - actionW - 14)
		closeKey(frame, w - 50, 6, close)
		action(frame, w - actionW - 8, h - 52, actionW, item, look, buy)
		return frame
	end
	local w, h = TALL_CARD.X, TALL_CARD.Y
	local frame = Theme.box(parent, "ItemCard", 0, 0, w, h, color.panel, 12)
	Theme.stroke(frame, color.line)
	picture(frame, item, 10, 10, w - 20, 186, true)
	badge(frame, 16, 16, look.state)
	closeKey(frame, w - 58, 14, close)
	local name = Theme.textAt(frame, item.name, "number", color.text, 14, 204, w - 28, 26)
	Theme.fit(name, "number", w - 30)
	paragraph(frame, item.use, "body", color.textMuted, 14, 232, w - 28, 42)
	note(frame, item, look, "body", 14, 286, w - 28)
	action(frame, 10, h - 54, w - 20, item, look, buy)
	return frame
end

-- One item in a section's grid. Tall ones turn and say what the item is for.
local function gridCard(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	item: any,
	look: Look,
	buy: () -> ()
)
	local tall = h > 200
	local frame = Theme.box(parent, item.id, x, y, w, h, color.raised, 10)
	if look.state == "needed" then
		Theme.stroke(frame, color.accent)
		local rim = frame:FindFirstChildOfClass("UIStroke") :: UIStroke
		rim.Thickness = 2
	end
	local pictureH = if tall then h - 158 else h - 95
	-- On the flat cards of a phone the badge would cover the item: it moves to the right.
	local aside = if tall or not BADGE[look.state] then 0 else 44
	picture(frame, item, 6, 6, w - 12, pictureH, tall, aside)
	badge(frame, 10, 10, look.state)
	local at = pictureH + 9
	local name = Theme.textAt(frame, item.brief or item.name, "name", color.text, 8, at, w - 16, 18)
	Theme.fit(name, "name", w - 17)
	if tall then
		paragraph(frame, item.use, "note", color.textMuted, 8, at + 19, w - 16, 38)
		at += 40
	end
	note(frame, item, look, "note", 8, at + 16, w - 16)
	action(frame, 6, h - 50, w - 12, item, look, buy)
end

-- A tab: the icon of its section, its name if there is room, and its colour under the open one.
local function tab(
	parent: Instance,
	section: any,
	on: boolean,
	x: number,
	y: number,
	w: number,
	h: number,
	named: boolean,
	open: () -> ()
)
	local b = Instance.new("TextButton")
	b.Name = section.id
	b.Text = ""
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.BackgroundColor3 = if on then color.face else color.well
	b.Position = UDim2.fromOffset(px(x), px(y))
	b.Size = UDim2.fromOffset(px(w), px(h))
	Theme.corner(b, 8)
	b.Parent = parent
	local tint = if on then color.ink else color.textMuted
	if named then
		Icons.draw(b, section.icon, 7, (h - 19) / 2, 19, tint, b.BackgroundColor3)
		local label = Theme.textAt(b, section.name, "small", tint, 30, 0, w - 34, h)
		label.FontFace = Theme.font.bold
	else
		Icons.draw(b, section.icon, (w - 23) / 2, (h - 23) / 2, 23, tint, b.BackgroundColor3)
	end
	if on then
		local accent = Color3.fromHex(section.accent)
		if named then
			Theme.box(b, "Accent", 8, h - 5, w - 16, 3, accent, 1.5)
		else
			Theme.box(b, "Accent", 0, 8, 4, h - 16, accent, 2)
		end
	end
	b.Activated:Connect(open)
end

export type PanelCalls = {
	open: (sectionId: string) -> (),
	buy: (item: any) -> (),
	close: () -> (),
}

-- A whole section. `size`: the screen in design pixels. Returns the frame, placed on the screen.
function StoreView.panel(
	parent: Instance,
	section: any,
	lookOf: (item: any) -> Look,
	player: any,
	short: boolean,
	size: Vector2,
	calls: PanelCalls,
	left: number,
	right: number
): Frame
	if short then
		local w, h = math.min(482, size.X - left - right), math.min(370, size.Y - 8)
		local x = math.clamp((size.X - w) / 2, left, math.max(left, size.X - w - right))
		local frame = Theme.box(parent, "Panel", x, (size.Y - h) / 2, w, h, color.panel, 12)
		Theme.stroke(frame, color.line)
		local n = #store.sections
		local tabH = math.min(48, math.floor((h - 12 - 2 * (n - 1)) / n))
		local top = (h - n * tabH - 2 * (n - 1)) / 2
		for i, other in store.sections do
			tab(
				frame,
				other,
				other.id == section.id,
				8,
				top + (i - 1) * (tabH + 2),
				44,
				tabH,
				false,
				function()
					calls.open(other.id)
				end
			)
		end
		local title = Theme.textAt(frame, section.name, "number", color.text, 62, 8, 170, 44)
		closeKey(frame, w - 52, 8, calls.close)
		-- The panel covers the wallet, so it shows Cash and Reputation itself.
		local cash, reputation = Money.short(player.cash), Money.short(player.reputation)
		local cashW, repW = widthOf(cash, "item"), widthOf(reputation, "item")
		local wallet =
			Theme.box(frame, "Wallet", w - 60 - cashW - repW - 74, 8, cashW + repW + 74, 44, color.well, 8)
		Icons.draw(wallet, "cash", 8, 12, 20)
		Theme.textAt(wallet, cash, "item", color.text, 31, 0, cashW, 44)
		Icons.draw(wallet, "reputation", 31 + cashW + 7, 12, 20)
		Theme.textAt(wallet, reputation, "item", color.text, 31 + cashW + 30, 0, repW, 44)
		Theme.fit(title, "number", w - 60 - cashW - repW - 74 - 70)
		local cw = (w - 60 - 8 - 12) / 3
		local ch = (h - 58 - 6 - 6) / 2
		for i, item in section.items do
			local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
			gridCard(frame, 60 + col * (cw + 6), 58 + row * (ch + 6), cw, ch, item, lookOf(item), function()
				calls.buy(item)
			end)
		end
		return frame
	end

	-- Larger screens: named tabs on top, up to six turning cards in a row.
	local pad, gap = 8, 8
	local across = math.max(4, #section.items)
	local tabs, tabsW = {}, pad
	for _, other in store.sections do
		local w = widthOf(other.name, "small") * 1.06 + 38
		table.insert(tabs, { section = other, x = tabsW, w = w })
		tabsW += w + 4
	end
	local w = math.max(760, tabsW + 44 + pad, across * 150)
	local cw = (w - 2 * pad - (across - 1) * gap) / across
	local h = pad + 44 + pad + 262 + pad
	local x = math.max(8, (size.X - 116 - w) / 2 + 8)
	local frame = Theme.box(parent, "Panel", x, math.max(8, (size.Y - h) / 2 + 20), w, h, color.panel, 12)
	Theme.stroke(frame, color.line)
	for _, t in tabs do
		tab(frame, t.section, t.section.id == section.id, t.x, pad, t.w, 44, true, function()
			calls.open(t.section.id)
		end)
	end
	closeKey(frame, w - pad - 44, pad, calls.close)
	for i, item in section.items do
		gridCard(frame, pad + (i - 1) * (cw + gap), 2 * pad + 44, cw, 262, item, lookOf(item), function()
			calls.buy(item)
		end)
	end
	return frame
end

-- "Browse Guitars" at the bottom of the screen: opens the section the player stands in.
function StoreView.browse(parent: Instance, section: any, open: () -> ()): TextButton
	local text = "Browse " .. section.name
	local textW = widthOf(text, "item")
	local w = textW + 62
	local b, face = Theme.key(parent, "Browse", color.raised, color.well, 10)
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Position = UDim2.new(0.5, 0, 1, -px(12))
	b.Size = UDim2.fromOffset(px(w), px(46))
	Theme.stroke(b, color.line)
	Icons.draw(face, section.icon, 16, 11, 21, color.accent, color.raised)
	Theme.textAt(face, text, "item", color.text, 44, 0, textW + 4, 43)
	b.Activated:Connect(function()
		Theme.pop(b)
		open()
	end)
	return b
end

-- A price tag over an item in the world: its name, and the price or what stands in the way.
function StoreView.tag(gui: BillboardGui, item: any, look: Look)
	gui:ClearAllChildren()
	local state, player = look.state, look.player
	local second, icon, tint = Money.short(Store.price(item, player)), nil :: string?, color.text
	if state == "soon" then
		second, icon, tint = "Coming soon", "clock", color.textMuted
	elseif state == "owned" then
		second, icon, tint = "Owned", "check", color.good
	elseif state == "locked" then
		second, icon, tint = "Reputation " .. Store.minReputation(item), "lock", color.warn
	end
	local title = item.short or item.name
	local nameW, secondW = widthOf(title, "small") * 1.05, widthOf(second, "small") * 1.05 + 17
	local w = math.max(nameW, secondW) + 18
	gui.Size = UDim2.fromOffset(px(w), px(40))
	local fade = Instance.new("CanvasGroup")
	fade.Name = "Fade"
	fade.BackgroundColor3 = color.panel
	fade.Size = UDim2.fromScale(1, 1)
	Theme.corner(fade, 7)
	Theme.stroke(fade, color.line)
	fade.Parent = gui
	local name = Theme.textAt(fade, title, "small", color.text, 0, 2, w, 18)
	name.TextXAlignment = Enum.TextXAlignment.Center
	name.FontFace = Theme.font.bold
	local at = (w - secondW) / 2
	if icon then
		Icons.draw(fade, icon, at, 22, 12, tint)
	else
		Icons.draw(fade, "cash", at - 1, 21, 15)
	end
	local label = Theme.textAt(fade, second, "small", tint, at + 17, 19, secondW, 18)
	label.FontFace = Theme.font.bold
end

return StoreView
