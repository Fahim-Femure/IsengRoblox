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
local instruments = require(Shared:WaitForChild("config"):WaitForChild("instruments") :: ModuleScript) :: any

local Gain = require(script.Parent:WaitForChild("Gain") :: ModuleScript) :: any
local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local ModelThumb = require(script.Parent:WaitForChild("ModelThumb") :: ModuleScript) :: any
local Pictures = require(script.Parent:WaitForChild("Pictures") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any
local economy = require(Shared:WaitForChild("config"):WaitForChild("economy") :: ModuleScript) :: any

local color = Theme.color
local px = Theme.px

local GOOD_FACE, GOOD_LIP = Color3.fromHex("#2F4A36"), Color3.fromHex("#243A2A")
local KEY_H = 44
local WIDE_CARD, TALL_CARD = Vector2.new(470, 168), Vector2.new(272, 404)
local STEPPER_W = 122

-- Store.ItemState and Store.Player; how many the player wants (1).
export type Look = { state: string, player: any, count: number? }

local StoreView = {}

local function widthOf(value: string, style: string): number
	return Theme.textWidth(value, style) / Theme.scale()
end

local paragraph = Theme.paragraph

-- The model of an item, new every time: the card turns it.
local function modelOf(item: any): Model?
	local function copy(name: string?): Model?
		local source = if name then ModelThumb.source(name) else nil
		return if source then source:Clone() else nil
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

-- `aside`: width on the left kept free for a badge. `kept`: the pictures of the card or panel this one takes the place of.
local function picture(
	parent: Instance,
	item: any,
	x: number,
	y: number,
	w: number,
	h: number,
	spin: boolean,
	aside: number?,
	kept: any
)
	local soon = item.shop == nil
	local box = Theme.box(parent, "PictureBox", x, y, w, h, if soon then color.faceShade else color.face, 8)
	box.ClipsDescendants = true
	local key = string.format("%s/%d/%s", item.id, aside or 0, tostring(spin))
	Pictures.put(kept, key, box, function()
		local all = Theme.box(box, "Picture", 0, 0, w, h)
		if spin then
			-- The turntable it stands on.
			local plate = Theme.box(all, "Turntable", w * 0.18, h - 25, w * 0.64, 16, color.faceShade, 8)
			if soon then
				plate.BackgroundColor3 = color.faceLine
			end
			Icons.draw(all, "turn", w - 22, h - 22, 14, color.inkMuted)
		end
		local model = modelOf(item)
		if model then
			local left = 6 + (aside or 0)
			local stage = if spin
				then Theme.box(all, "Stage", left, 5, w - left - 6, h - 18)
				else Theme.box(all, "Stage", left, 2, w - left - 6, h - 4)
			local view = ModelThumb.show(stage, model, spin)
			view:SetAttribute("Shows", "item_" .. item.id) -- for tools/screen
		end
		return all
	end)
end

-- "Hall" of an instrument.
local function levelOf(item: any): string?
	return if item.level then instruments.levels[item.level].name else nil
end

local BADGE: { [string]: { icon: string, text: string, face: Color3, tint: Color3 } } = {
	needed = { icon = "alert", text = "Needed", face = color.accent, tint = color.ink },
	locked = { icon = "lock", text = "Locked", face = color.panel, tint = color.warn },
	away = { icon = "lock", text = "Other city", face = color.panel, tint = color.textMuted },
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

-- "- 3 +": how many to buy at once.
local function stepper(parent: Instance, x: number, y: number, count: number, set: (count: number) -> ())
	local holder = Theme.box(parent, "Amount", x, y, STEPPER_W, KEY_H, color.well, 8)
	Theme.stroke(holder, color.line)
	local function key(name: string, at: number, to: number)
		local on = to >= 1 and to <= economy.buyMost
		local b, face = Theme.key(holder, name, if on then color.raised else color.well, color.well, 8)
		b.Position = UDim2.fromOffset(px(at), 0)
		b.Size = UDim2.fromOffset(px(KEY_H), px(KEY_H))
		local tint = if on then color.text else color.line
		Theme.box(face, "Across", 14.5, 19, 15, 3, tint, 1.5)
		if name == "More" then
			Theme.box(face, "Up", 20.5, 13, 3, 15, tint, 1.5)
		end
		if on then
			b.Activated:Connect(function()
				set(to)
			end)
		else
			b.Interactable = false
		end
	end
	key("Less", 0, count - 1)
	key("More", STEPPER_W - KEY_H, count + 1)
	local label =
		Theme.textAt(holder, tostring(count), "number", color.text, KEY_H, 0, STEPPER_W - 2 * KEY_H, KEY_H)
	label.Name = "Count"
	label.TextXAlignment = Enum.TextXAlignment.Center
end

-- Whether it makes sense to ask how many: not for a cable, nor for what cannot be bought yet.
local function sellsMany(item: any, look: Look): boolean
	local state = look.state
	return Store.amount(item, 2) > 1 and state ~= "locked" and state ~= "soon" and state ~= "away"
end

-- The button of a card: buys, or says why not. `tells`: how many it buys, if that does not stand beside it.
local function action(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	item: any,
	look: Look,
	buy: () -> (),
	tells: boolean
)
	local state, player = look.state, look.player
	local count = Store.amount(item, look.count)
	if state == "buy" or state == "needed" then
		local b, face = Theme.key(parent, "Buy", color.accent, color.accentShade, 8)
		b.Position = UDim2.fromOffset(px(x), px(y))
		b.Size = UDim2.fromOffset(px(w), px(KEY_H))
		local price = Money.short(Store.price(item, player, count))
		local word = if tells and count > 1 then "Buy " .. count else "Buy"
		local style = "item"
		if widthOf(word, style) + widthOf(price, style) + 27 > w - 6 then
			style = "small"
		end
		local wordW, priceW = widthOf(word, style), widthOf(price, style)
		local at = math.max(3, (w - wordW - priceW - 27) / 2)
		Theme.textAt(face, word, style, color.ink, at, 0, wordW, KEY_H - 3)
		Icons.draw(face, "cash", at + wordW + 5, 11, 19, nil, color.accent)
		Theme.textAt(face, price, style, color.ink, at + wordW + 26, 0, priceW, KEY_H - 3)
		b.Activated:Connect(function()
			Theme.pop(b)
			buy()
		end)
		return
	end
	local good = state == "owned" or state == "bought"
	local text, icon = "Coming soon", "clock"
	if state == "short" then
		text = string.format("Need %s more", Money.short(Store.price(item, player, count) - player.cash))
		icon = "alert"
	elseif state == "locked" then
		text = string.format("Reputation %d/%d", player.reputation, Store.minReputation(item))
		icon = "lock"
	elseif state == "away" then
		text, icon = "Only in " .. (Store.cityOf(item) or ""), "lock"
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
	local text = Store.note(item, look.player, look.state, look.count)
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

-- One item, big: lying on a phone, standing on larger screens. `room`: the width there is, at most. `setCount`: the
-- player wants another number of them. `old`: the card this one takes the place of.
function StoreView.card(
	parent: Instance,
	item: any,
	look: Look,
	short: boolean,
	room: number,
	buy: () -> (),
	close: () -> (),
	setCount: (count: number) -> (),
	old: Instance?
): Frame
	local kept = Pictures.of(old)
	-- The key along the bottom, and in front of it how many.
	local function bottom(frame: Frame, x: number, y: number, w: number)
		local before = 0
		if sellsMany(item, look) then
			stepper(frame, x, y, Store.amount(item, look.count), setCount)
			before = STEPPER_W + 6
		end
		action(frame, x + before, y, w - before, item, look, buy, false)
	end
	if short then
		local w, h = math.min(WIDE_CARD.X, room), WIDE_CARD.Y
		local pictureW = if w < 420 then 104 else 138
		local frame = Theme.box(parent, "ItemCard", 0, 0, w, h, color.panel, 12)
		Theme.stroke(frame, color.line)
		picture(frame, item, 8, 8, pictureW, h - 68, true, nil, kept)
		badge(frame, 13, 13, look.state)
		local x = pictureW + 20
		local level = levelOf(item)
		local levelW = if level then widthOf(level, "small") * 1.06 + 45 else 0
		local name = Theme.textAt(frame, item.name, "number", color.text, x, 7, w - x - 58 - levelW, 24)
		Theme.fit(name, "number", w - x - 60 - levelW)
		if level then
			Gain.meter(frame, item.level, level, w - 54 - levelW, 12)
		end
		local gain = Store.gain(item)
		if gain then
			Gain.plate(frame, gain, x, 34, "normal", w - x - 58)
		end
		paragraph(frame, item.use, "small", color.textMuted, x, 65, w - x - 10, 28)
		note(frame, item, look, "body", x, 93, w - x - 10)
		closeKey(frame, w - 50, 6, close)
		bottom(frame, 8, h - 52, w - 16)
		return frame
	end
	local w, h = TALL_CARD.X, TALL_CARD.Y
	local frame = Theme.box(parent, "ItemCard", 0, 0, w, h, color.panel, 12)
	Theme.stroke(frame, color.line)
	picture(frame, item, 10, 10, w - 20, 176, true, nil, kept)
	badge(frame, 16, 16, look.state)
	closeKey(frame, w - 58, 14, close)
	local level = levelOf(item)
	local levelW = if level then widthOf(level, "small") * 1.06 + 38 else 0
	local name = Theme.textAt(frame, item.name, "number", color.text, 14, 192, w - 28 - levelW, 26)
	Theme.fit(name, "number", w - 30 - levelW)
	if level then
		Gain.meter(frame, item.level, level, w - 12 - levelW, 198)
	end
	local gain = Store.gain(item)
	if gain then
		Gain.plate(frame, gain, 12, 222, "large", w - 24)
	end
	paragraph(frame, item.use, "body", color.textMuted, 14, 266, w - 28, 42)
	note(frame, item, look, "body", 14, 314, w - 28)
	bottom(frame, 10, h - 54, w - 20)
	return frame
end

-- One item in a section's grid. Tall ones turn and say what the item is for. The picture is left to whoever scrolls the
-- grid: returns what draws it.
local function gridCard(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	item: any,
	look: Look,
	buy: () -> (),
	kept: any
): () -> ()
	local tall = h > 200
	local frame = Theme.box(parent, item.id, x, y, w, h, color.raised, 10)
	if look.state == "needed" then
		Theme.stroke(frame, color.accent)
		local rim = frame:FindFirstChildOfClass("UIStroke") :: UIStroke
		rim.Thickness = 2
	end
	local pictureH = if tall then h - 170 else h - 119
	-- On the flat cards of a phone the badge would cover the item: it moves to the right.
	local aside = if tall or not BADGE[look.state] then 0 else 44
	badge(frame, 10, 10, look.state)
	local at = pictureH + 8
	local meterW = if item.level then 34 else 0
	local name = Theme.textAt(frame, item.brief or item.name, "name", color.text, 8, at, w - 14 - meterW, 18)
	Theme.fit(name, "name", w - 15 - meterW)
	if item.level then
		Gain.meter(frame, item.level, nil, w - 37, at + 1)
	end
	local gain = Store.gain(item)
	if gain then
		Gain.plate(frame, gain, 6, at + 20, if tall then "normal" else "small", w - 12)
	end
	if tall then
		paragraph(frame, item.use, "note", color.textMuted, 8, at + 51, w - 16, 30)
		note(frame, item, look, "note", 8, at + 79, w - 16)
	else
		note(frame, item, look, "note", 8, at + 41, w - 16)
	end
	action(frame, 6, h - 50, w - 12, item, look, buy, true)
	return function()
		picture(frame, item, 6, 6, w - 12, pictureH, tall, aside, kept)
	end
end

export type PanelCalls = {
	open: (sectionId: string) -> (),
	buy: (item: any) -> (),
	close: () -> (),
	count: number, -- how many of a thing one tap on Buy brings
	setCount: (count: number) -> (),
}

-- Where every item of a section goes in a grid: each kind begins a row of its own.
local function places(section: any, columns: number): ({ { column: number, row: number } }, number)
	local list = {}
	local column, row, before = 0, 0, nil :: string?
	for i, item in section.items do
		if i > 1 and (column >= columns or item.group ~= before) then
			column, row = 0, row + 1
		end
		table.insert(list, { column = column, row = row })
		column, before = column + 1, item.group
	end
	return list, row + 1
end

local function rowsOf(section: any, columns: number): number
	local _, rows = places(section, columns)
	return rows
end

-- The cards of a section, in a list that can be scrolled if there are more than fit.
local function grid(
	parent: Instance,
	section: any,
	lookOf: (item: any) -> Look,
	calls: PanelCalls,
	x: number,
	y: number,
	w: number,
	h: number,
	columns: number,
	cardH: number,
	kept: any
)
	local gap = 6
	local list = Instance.new("ScrollingFrame")
	list.Name = "Cards"
	list.Position = UDim2.fromOffset(px(x), px(y))
	list.Size = UDim2.fromOffset(px(w), px(h))
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = px(5)
	list.ScrollBarImageColor3 = color.line
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	local at, rows = places(section, columns)
	local cw = (w - 8 - (columns - 1) * gap) / columns
	local draw: { () -> () } = {}
	for i, item in section.items do
		draw[i] = gridCard(
			list,
			at[i].column * (cw + gap),
			at[i].row * (cardH + gap),
			cw,
			cardH,
			item,
			lookOf(item),
			function()
				calls.buy(item)
			end,
			kept
		)
	end
	list.CanvasSize = UDim2.fromOffset(0, px(rows * (cardH + gap)))
	list.Parent = parent
	-- The models are the expensive part, and the cashier has a card for everything: only what is on the screen, or about
	-- to be, has its picture.
	local function look()
		local top = list.CanvasPosition.Y / Theme.scale()
		for i, item in section.items do
			local cardTop = at[i].row * (cardH + gap)
			local near = cardTop < top + 1.5 * h and cardTop + cardH > top - h / 2
			local card = list:FindFirstChild(item.id)
			local shown = card and card:FindFirstChild("PictureBox")
			if near and not shown then
				draw[i]()
			elseif shown and not near then
				shown:Destroy()
			end
		end
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(look)
	look()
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

-- The line under the cards: how many one tap on Buy brings.
local FOOT_H = 50
local function foot(parent: Instance, calls: PanelCalls, x: number, y: number, w: number)
	local text = "How many each time you tap Buy"
	local label = Theme.textAt(parent, text, "body", color.text, x + 4, y, w - STEPPER_W - 14, KEY_H)
	Theme.fit(label, "body", w - STEPPER_W - 16)
	stepper(parent, x + w - STEPPER_W, y, calls.count, calls.setCount)
end

-- A whole section. `sections`: the tabs (Store.tabs); `size`: the screen in design pixels, of which `left` and `right` are
-- taken on a phone and `top` on larger ones, by the wallet and the banners. `old`: the panel this one takes the place
-- of. Returns the frame, placed on the screen.
function StoreView.panel(
	parent: Instance,
	section: any,
	sections: { any },
	lookOf: (item: any) -> Look,
	player: any,
	short: boolean,
	size: Vector2,
	calls: PanelCalls,
	left: number,
	right: number,
	top: number?,
	old: Instance?
): Frame
	local kept = Pictures.of(old)
	if short then
		local w, h = math.min(482, size.X - left - right), math.min(370, size.Y - 8)
		local x = math.clamp((size.X - w) / 2, left, math.max(left, size.X - w - right))
		local frame = Theme.box(parent, "Panel", x, (size.Y - h) / 2, w, h, color.panel, 12)
		Theme.stroke(frame, color.line)
		local n = #sections
		local tabH = math.min(48, math.floor((h - 12 - 2 * (n - 1)) / n))
		local first = (h - n * tabH - 2 * (n - 1)) / 2
		for i, other in sections do
			tab(
				frame,
				other,
				other.id == section.id,
				8,
				first + (i - 1) * (tabH + 2),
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
		grid(frame, section, lookOf, calls, 60, 58, w - 60 - 4, h - 58 - FOOT_H - 2, 3, 176, kept)
		foot(frame, calls, 60, h - FOOT_H, w - 60 - 10)
		return frame
	end

	-- Larger screens: named tabs on top (only icons if there is no room for the names), turning cards below.
	local pad = 8
	local room = size.X - 116 - 16
	local tabs, tabsW = {}, pad
	for _, other in sections do
		local w = widthOf(other.name, "small") * 1.06 + 38
		table.insert(tabs, { section = other, x = tabsW, w = w, named = true })
		tabsW += w + 4
	end
	if tabsW + 44 + pad > room then
		tabsW = pad
		for _, t in tabs do
			t.named = t.section.id == section.id
			t.x, t.w = tabsW, if t.named then t.w else 52
			tabsW += t.w + 4
		end
	end
	local columns = 0 -- as many as there are of the kind with the most of them
	local count: { [string]: number } = {}
	for _, item in section.items do
		local group = item.group or "all"
		count[group] = (count[group] or 0) + 1
		columns = math.max(columns, count[group])
	end
	local w = math.min(room, math.max(760, tabsW + 44 + pad, columns * 158))
	columns = math.clamp(columns, 4, math.max(4, math.floor((w - 20) / 146)))
	local rows = math.min(2, rowsOf(section, columns))
	-- Below the wallet: what the player has is what they look at while they buy.
	local above = top or 8
	local h = math.min(size.Y - above - 12, 2 * pad + 44 + 292 * rows + FOOT_H + 4)
	local x = math.max(8, (size.X - 116 - w) / 2 + 8)
	local y = math.max(above, (size.Y - h) / 2)
	local frame = Theme.box(parent, "Panel", x, y, w, h, color.panel, 12)
	Theme.stroke(frame, color.line)
	for _, t in tabs do
		tab(frame, t.section, t.section.id == section.id, t.x, pad, t.w, 44, t.named, function()
			calls.open(t.section.id)
		end)
	end
	closeKey(frame, w - pad - 44, pad, calls.close)
	grid(
		frame,
		section,
		lookOf,
		calls,
		pad,
		2 * pad + 44,
		w - pad - 3,
		h - 2 * pad - 44 - FOOT_H - 2,
		columns,
		284,
		kept
	)
	foot(frame, calls, pad, h - FOOT_H, w - 2 * pad)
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
	elseif state == "away" then
		second, icon, tint = Store.cityOf(item) or "", "lock", color.textMuted
	end
	local title = item.short or item.name
	local nameW, secondW = widthOf(title, "small") * 1.05, widthOf(second, "small") * 1.05 + 17
	-- What an instrument brings stands on its tag as well.
	local gain = if item.kind then Store.gain(item) else nil
	local w = math.max(nameW, secondW, if gain then Gain.width(gain, "small") else 0) + 18
	gui.Size = UDim2.fromOffset(px(w), px(if gain then 64 else 40))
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
	if gain then
		local plateW = Gain.width(gain, "small")
		Gain.plate(fade, gain, (w - plateW) / 2, 38, "small", w - 6)
	end
end

return StoreView
