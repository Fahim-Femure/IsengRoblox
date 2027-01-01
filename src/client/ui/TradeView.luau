--!strict
-- Draws a trade with another player from plain data (GDD 16.3): the table with two decks, side A for what the player gives
-- and side B for what they get, and the card that asks whether they want to. Keeps no state and decides nothing
-- (TradeController). Sizes are design pixels (ui/Theme).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local Worth = require(Shared:WaitForChild("trade"):WaitForChild("Worth") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("trade") :: ModuleScript) :: any

local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local ModelThumb = require(script.Parent:WaitForChild("ModelThumb") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local color, px = Theme.color, Theme.px

export type Piece = { key: string, band: string, serial: number }
export type Side = {
	items: { Piece },
	cash: number,
	ready: boolean,
	sure: boolean,
	most: number,
	fair: number,
}
-- What the server tells about the table (TradeService), and the pieces of the player that are not on it.
export type Seat = {
	name: string,
	phase: string,
	mine: Side,
	theirs: Side,
	spare: { Piece },
}
export type Calls = {
	piece: (key: string, on: boolean) -> (),
	cash: (amount: number) -> (),
	ready: (on: boolean) -> (),
	sure: () -> (),
	leave: () -> (),
}

local TradeView = {}
TradeView.NAME = "TradeTable"
TradeView.INVITE = "TradeInvite"

local SIDE_A, SIDE_B = Color3.fromHex("#DE5A3E"), Color3.fromHex("#2E8C86") -- the labels of the records at the Trading Post
local W, H = 760, 352
local PAD, HEAD, GAP = 12, 56, 10
local DECK_H, CASH_H = 166, 44
local TILE_W, TILE_H = 80, 76
local SIDE_W = 184 -- the keys on the right
local KEY_H = 46
local OPEN = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function widthOf(value: string, style: string): number
	return Theme.textWidth(value, style) / Theme.scale()
end

local function centred(
	parent: Instance,
	value: string,
	style: string,
	tint: Color3,
	x: number,
	y: number,
	w: number,
	h: number
): TextLabel
	local label = Theme.textAt(parent, value, style, tint, x, y, w, h)
	label.TextXAlignment = Enum.TextXAlignment.Center
	Theme.fit(label, style, w - 2)
	return label
end

-- A key with a word on it. Without `onClick` it cannot be used right now.
local function wordKey(
	parent: Instance,
	name: string,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	calm: boolean,
	onClick: (() -> ())?,
	style: string?
): (TextButton, TextLabel)
	local on = onClick ~= nil
	local b, face = Theme.key(
		parent,
		name,
		if calm then color.raised elseif on then color.accent else color.well,
		if calm or not on then color.well else color.accentShade,
		10
	)
	b.Position = UDim2.fromOffset(px(x), px(y))
	b.Size = UDim2.fromOffset(px(w), px(h))
	local ink = if not on then color.textMuted elseif calm then color.text else color.ink
	local label = centred(face, value, style or "item", ink, 4, 0, w - 8, h - 3)
	if onClick then
		b.Activated:Connect(function()
			Theme.pop(b)
			onClick()
		end)
	else
		b.Interactable = false
	end
	return b, label
end

-- A piece: its picture, its grade, and its number. A cross says that a tap takes it back. Returns what draws the picture:
-- models are the expensive part.
local function pieceTile(
	parent: Instance,
	piece: Piece,
	x: number,
	y: number,
	cross: boolean,
	onClick: (() -> ())?
): () -> ()
	local grade = Bands.gradeOf(piece.band)
	local b, face = Theme.key(parent, "Piece_" .. piece.key, color.raised, color.well, 9)
	b.Position = UDim2.fromOffset(px(x), px(y))
	b.Size = UDim2.fromOffset(px(TILE_W), px(TILE_H))
	-- The picture says what it is; whose it was says the rest.
	centred(face, Bands.nameOf(piece.band), "small", color.text, 2, 39, TILE_W - 4, 15)
	local plate = Theme.box(face, "Grade", 3, 54, TILE_W - 6, 16, Color3.fromHex(grade.color), 6)
	centred(
		plate,
		string.format("%s #%03d", grade.displayName, piece.serial),
		"badge",
		Color3.fromHex(grade.ink),
		2,
		0,
		TILE_W - 10,
		16
	)
	if cross then
		local mark = Theme.box(face, "Take", TILE_W - 23, 5, 18, 18, color.panel, 9)
		mark.ZIndex = 5
		Icons.draw(mark, "close", 5, 5, 8, color.text, color.panel)
	end
	if onClick then
		b.Activated:Connect(onClick)
	else
		b.Interactable = false
	end
	return function()
		if not face:FindFirstChild("PictureBox") then
			local picture = Theme.box(face, "PictureBox", 3, 3, TILE_W - 6, 36, color.face, 7)
			ModelThumb.new(picture, UiModels.gear(piece.band))
		end
	end
end

-- Side A or B: four places for pieces, and the Cash.
local function deck(
	parent: Instance,
	name: string,
	title: string,
	tint: Color3,
	side: Side,
	other: Side,
	phase: string,
	x: number,
	w: number,
	calls: Calls?
)
	local frame = Theme.box(parent, name, x, HEAD, w, DECK_H, color.well, 12)
	Theme.box(frame, "Side", 10, 10, 4, 14, tint, 2)
	local titleW = widthOf(title, "item")
	Theme.fit(Theme.textAt(frame, title, "item", color.text, 20, 6, w * 0.42, 22), "item", w * 0.42)
	local total = Worth.of(side, other)
	if total > 0 then
		local at = 20 + math.min(titleW, w * 0.42) + 8
		Theme.textAt(frame, "worth " .. Money.short(total), "small", color.textMuted, at, 7, w * 0.3, 22)
	end
	-- The lamp: this side has said yes.
	local yes = side.sure or (phase == "offer" and side.ready)
	local said = if yes
		then (if phase == "offer" then "Ready" else "Agreed")
		elseif phase == "offer" then "Choosing"
		else "Checking"
	local saidW = widthOf(said, "small") * 1.05
	local label =
		Theme.textAt(frame, said, "small", if yes then color.good else color.textMuted, 0, 7, saidW + 2, 22)
	label.Position = UDim2.fromOffset(px(w - 12 - saidW), px(7))
	Theme.box(frame, "Lamp", w - 27 - saidW, 13, 10, 10, if yes then color.good else color.line, 5)

	local step = (w - 20 - TILE_W) / (config.mostItems - 1)
	for i = 1, config.mostItems do
		local piece = side.items[i]
		local at = 10 + (i - 1) * step
		if piece then
			local take = if calls and phase == "offer"
				then function()
					calls.piece(piece.key, false)
				end
				else nil
			pieceTile(frame, piece, at, 32, take ~= nil, take)()
		else
			local place = Theme.box(frame, "Place", at, 32, TILE_W, TILE_H - 3, color.panel, 9)
			Theme.stroke(place, color.line)
		end
	end

	local y = DECK_H - CASH_H - 8
	local canPay = calls ~= nil and phase == "offer" and #other.items > 0
	local even = Worth.even(side, other)
	local price = if side.cash > 0 then Worth.priceText(side, other) else nil
	local left, right = 10, w - 10
	if canPay and calls then
		local fair = math.min(even, side.most)
		local fairW = 92
		wordKey(
			frame,
			"Fair",
			"Make even",
			right - fairW,
			y,
			fairW,
			CASH_H,
			true,
			if side.cash ~= fair
				then function()
					calls.cash(fair)
				end
				else nil
		)
		right -= fairW + 6
		for _, way in { -1, 1 } do
			local to = Worth.step(side, way)
			local at = if way < 0 then left else right - CASH_H
			wordKey(
				frame,
				if way < 0 then "Less" else "More",
				if way < 0 then "-" else "+",
				at,
				y,
				CASH_H,
				CASH_H,
				true,
				if to ~= side.cash
					then function()
						calls.cash(to)
					end
					else nil,
				"title"
			)
		end
		left += CASH_H + 6
		right -= CASH_H + 6
	end
	local box = Theme.box(frame, "Cash", left, y, right - left, CASH_H - 3, color.panel, 9)
	if side.cash > 0 then
		local value = Money.short(side.cash)
		local wide = widthOf(value, "number")
		local at = math.max(6, (right - left - wide - 27) / 2)
		local up = if price then -6 else 0
		Icons.draw(box, "cash", at, (CASH_H - 25) / 2 + up, 21, nil, color.panel)
		Theme.textAt(box, value, "number", color.text, at + 26, up, wide + 4, CASH_H - 3)
		if price then
			centred(box, price, "badge", color.textMuted, 2, 24, right - left - 4, 15)
		end
	else
		local text = if canPay
			then "No Cash"
			elseif calls and phase == "offer" then "Cash is only for a piece of theirs"
			else "No Cash"
		centred(box, text, "small", color.textMuted, 4, 0, right - left - 8, CASH_H - 3)
	end
end

local function paragraph(
	parent: Instance,
	value: string,
	tint: Color3,
	x: number,
	y: number,
	w: number,
	h: number
): TextLabel
	local t = Theme.textAt(parent, value, "body", tint, x, y, w, h)
	t.TextWrapped = true
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.LineHeight = 0.86
	return t
end

-- "Tin Basilisk Guitar #001 and 3K Cash"
function TradeView.goodsText(items: { Piece }, cash: number): string
	local words = {}
	for _, piece in items do
		table.insert(words, string.format("%s #%03d", Bands.gearName(piece.band), piece.serial))
	end
	if cash > 0 then
		table.insert(words, Money.short(cash) .. " Cash")
	end
	if #words == 0 then
		return "nothing"
	end
	local last = table.remove(words) :: string
	return if #words > 0 then table.concat(words, ", ") .. " and " .. last else last
end

-- The player's other pieces, to put on the table.
local function shelf(parent: Instance, seat: Seat, y: number, w: number, calls: Calls)
	local full = #seat.mine.items >= config.mostItems
	local text = if #seat.spare == 0
		then (if #seat.mine.items == 0
			then "You have no band gear yet. Special bands sell it while they visit."
			else "All your pieces are on the table.")
		elseif full then "Your side is full. Tap a piece on it to take it back."
		else "Tap a piece to put it on the table."
	Theme.textAt(parent, text, "small", color.textMuted, PAD, y, w, 18)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Spare"
	list.Position = UDim2.fromOffset(px(PAD), px(y + 22))
	list.Size = UDim2.fromOffset(px(w), px(TILE_H + 9))
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = px(5)
	list.ScrollBarImageColor3 = color.line
	list.ScrollingDirection = Enum.ScrollingDirection.X
	list.CanvasSize = UDim2.fromOffset(px(#seat.spare * (TILE_W + 6)), 0)
	list.Parent = parent
	local draw: { () -> () } = {}
	for i, piece in seat.spare do
		draw[i] = pieceTile(
			list,
			piece,
			(i - 1) * (TILE_W + 6),
			0,
			false,
			if full
				then nil
				else function()
					calls.piece(piece.key, true)
				end
		)
	end
	local function look()
		local left = list.CanvasPosition.X / Theme.scale()
		for i, one in draw do
			local at = (i - 1) * (TILE_W + 6)
			if at < left + 1.5 * w and at + TILE_W > left - w / 2 then
				one()
			end
		end
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(look)
	look()
end

function TradeView.close(gui: Instance)
	local old = gui:FindFirstChild(TradeView.NAME)
	if old then
		old:Destroy()
	end
end

function TradeView.isOpen(gui: Instance): boolean
	return gui:FindFirstChild(TradeView.NAME) ~= nil
end

-- The table. Returns it and a function that says how many seconds the last key has to wait yet.
function TradeView.open(gui: ScreenGui, seat: Seat, calls: Calls): (Frame, (seconds: number) -> ())
	local old = gui:FindFirstChild(TradeView.NAME)
	local spare = old and old:FindFirstChild("Spare")
	local scroll = if spare and spare:IsA("ScrollingFrame") then spare.CanvasPosition else nil
	TradeView.close(gui)
	local screen = gui.AbsoluteSize / Theme.scale()
	local w = math.min(W, screen.X - 24)
	local frame = Theme.box(nil, TradeView.NAME, 0, 0, w, H, color.panel, 16)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Active = true
	Theme.stroke(frame, color.line)
	Theme.title(frame, "Trade with " .. seat.name, 14, 15, w - 100)
	local mine, theirs, phase = seat.mine, seat.theirs, seat.phase
	if phase ~= "saving" then
		local shut, face = Theme.key(frame, "Close", color.raised, color.well, 10)
		shut.Position = UDim2.fromOffset(px(w - 58), px(5))
		shut.Size = UDim2.fromOffset(px(48), px(46))
		Theme.stroke(shut, color.line)
		Icons.draw(face, "close", 15, 13, 18, color.text, color.raised)
		shut.Activated:Connect(calls.leave)
	end

	local deckW = (w - 2 * PAD - GAP) / 2
	deck(frame, "SideA", "You give", SIDE_A, mine, theirs, phase, PAD, deckW, calls)
	deck(frame, "SideB", "You get", SIDE_B, theirs, mine, phase, PAD + deckW + GAP, deckW, nil)

	local y = HEAD + DECK_H + 8
	local keysX, leftW = w - PAD - SIDE_W, w - 2 * PAD - SIDE_W - GAP
	local countdown: TextLabel? = nil
	if phase == "offer" then
		shelf(frame, seat, y, leftW, calls)
		local something = #mine.items > 0 or mine.cash > 0
		local other = #theirs.items > 0 or theirs.cash > 0
		local hint = if mine.ready
			then "Waiting for " .. seat.name .. ". Any change takes this back."
			elseif something and other then "Is it a fair swap?"
			else "Both of you put something on the table."
		paragraph(frame, hint, color.textMuted, keysX, y + 2, SIDE_W, 50)
		if mine.ready then
			wordKey(frame, "Ready", "Not yet", keysX, H - PAD - KEY_H, SIDE_W, KEY_H, true, function()
				calls.ready(false)
			end)
		else
			wordKey(
				frame,
				"Ready",
				"Ready",
				keysX,
				H - PAD - KEY_H,
				SIDE_W,
				KEY_H,
				false,
				if something and other
					then function()
						calls.ready(true)
					end
					else nil
			)
		end
	elseif phase == "review" then
		local uneven = Worth.isUneven(mine, theirs)
		Theme.textAt(
			frame,
			if uneven then "Careful: you give much more than you get." else "Look once more before you agree.",
			"item",
			if uneven then color.bad else color.text,
			PAD,
			y,
			leftW,
			22
		)
		local text = string.format(
			"You give %s.\nYou get %s.",
			TradeView.goodsText(mine.items, mine.cash),
			TradeView.goodsText(theirs.items, theirs.cash)
		)
		paragraph(frame, text, color.text, PAD, y + 26, leftW, 84)
		wordKey(frame, "Back", "Go back", keysX, y + 4, SIDE_W, KEY_H, true, function()
			calls.ready(false)
		end)
		if mine.sure then
			wordKey(
				frame,
				"Sure",
				"Waiting for " .. seat.name,
				keysX,
				H - PAD - KEY_H,
				SIDE_W,
				KEY_H,
				false,
				nil
			)
		else
			local _, label =
				wordKey(frame, "Sure", "Trade", keysX, H - PAD - KEY_H, SIDE_W, KEY_H, false, calls.sure)
			countdown = label
		end
	else
		Theme.textAt(frame, "Handing it over...", "item", color.text, PAD, y, w - 2 * PAD, 22)
		paragraph(
			frame,
			"Roblox is saving both sides. This takes a few seconds. If you have to go, the trade finishes without you.",
			color.textMuted,
			PAD,
			y + 26,
			w - 2 * PAD,
			60
		)
	end
	-- On a very low screen all of it gets smaller.
	local fit = math.min(1, (screen.Y - 6) / H)
	local scale = Instance.new("UIScale")
	scale.Scale = if old then fit else 0.88 * fit
	scale.Parent = frame
	if not old then
		TweenService:Create(scale, OPEN, { Scale = fit }):Play()
	end
	frame.Parent = gui
	if scroll then
		local list = frame:FindFirstChild("Spare")
		if list and list:IsA("ScrollingFrame") then
			list.CanvasPosition = scroll
		end
	end
	return frame,
		function(seconds: number)
			local label = countdown
			if label then
				label.Text = Theme.say(
					if seconds > 0 then string.format("Trade in %d", math.ceil(seconds)) else "Trade"
				)
			end
		end
end

-- "Ben wants to trade", over the bar at the bottom. `seconds`: how long it stands; `whole`: when it began.
function TradeView.invite(
	gui: ScreenGui,
	name: string,
	seconds: number,
	whole: number,
	reply: (yes: boolean) -> ()
): Frame
	TradeView.closeInvite(gui)
	local w, h = math.min(400, gui.AbsoluteSize.X / Theme.scale() - 24), 62
	local frame = Theme.box(nil, TradeView.INVITE, 0, 0, w, h, color.panel, 14)
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.new(0.5, 0, 1, -px(76))
	frame.ZIndex = 20
	frame.Active = true
	Theme.stroke(frame, color.accent)
	Icons.draw(frame, "trade", 10, 11, 40, nil, color.panel)
	local textW = w - 60 - 2 * 84 - 18
	Theme.fit(Theme.textAt(frame, name, "item", color.text, 58, 9, textW, 22), "item", textW)
	Theme.fit(
		Theme.textAt(frame, "wants to trade band gear", "small", color.textMuted, 58, 30, textW, 18),
		"small",
		textW
	)
	wordKey(frame, "No", "No", w - 2 * 84 - 10, 8, 80, KEY_H, true, function()
		reply(false)
	end)
	wordKey(frame, "Yes", "Trade", w - 84 - 4, 8, 78, KEY_H, false, function()
		reply(true)
	end)
	local track = Theme.box(frame, "Time", 14, h - 5, w - 28, 2, color.well, 1)
	local bar = Theme.box(track, "Bar", 0, 0, w - 28, 2, color.accent, 1)
	bar.Size = UDim2.fromScale(math.clamp(seconds / whole, 0, 1), 1)
	TweenService:Create(
		bar,
		TweenInfo.new(math.max(0.1, seconds), Enum.EasingStyle.Linear),
		{ Size = UDim2.fromScale(0, 1) }
	):Play()
	frame.Parent = gui
	return frame
end

function TradeView.closeInvite(gui: Instance)
	local old = gui:FindFirstChild(TradeView.INVITE)
	if old then
		old:Destroy()
	end
end

return TradeView
