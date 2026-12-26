--!strict
-- Draws everything about the Encore cases (D56): the card of a case with the chance of everything in it, a closer look
-- at both instruments, what the player has, and the opening, over its scene (D67) or drawn. Design: Figma, page
-- "Gacha Box (Robux)". Keeps no state and decides nothing (CaseController). Sizes are design pixels (ui/Theme).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("cases"):WaitForChild("Art") :: ModuleScript) :: any
local Cases = require(Shared:WaitForChild("cases"):WaitForChild("Cases") :: ModuleScript) :: any
local scenes = require(Shared:WaitForChild("config"):WaitForChild("caseScenes") :: ModuleScript) :: any

local Gain = require(script.Parent:WaitForChild("Gain") :: ModuleScript) :: any
local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local ModelThumb = require(script.Parent:WaitForChild("ModelThumb") :: ModuleScript) :: any
local ShopView = require(script.Parent:WaitForChild("ShopView") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local color, px = Theme.color, Theme.px
local hex = Color3.fromHex
local DARK = hex("#17161A")

-- `owned`: by item; `price`: ShopView.Price.
export type CaseCard = { key: string, case: any, owned: { [string]: boolean }, price: any, onLook: () -> () }
export type ItemCard = { key: string, item: any, percent: number?, owned: boolean, price: any }
export type StageCard = { key: string, item: any, owned: boolean, shown: boolean, onTap: () -> () }

local CaseView = {}

-- "Violin, played by the Rose Queen".
local function played(item: any): string
	return item.tool .. ", played by " .. (string.gsub(item.player, "^The ", "the "))
end

local function widthOf(value: string, style: string): number
	return Theme.textWidth(value, style) / Theme.scale()
end

-- "80%", "33.3%": what Roblox's rules ask for is a number with a percent sign.
function CaseView.percent(value: number): string
	local text = string.format("%.1f", value)
	return (string.gsub(text, "%.0$", "")) .. "%"
end

local function picture(parent: Instance, name: string, part: string, spin: boolean)
	local view = ModelThumb.show(parent, Art.model(name, part), spin)
	view:SetAttribute("Shows", name .. "_" .. part) -- for tools/screen
	return view
end

-- The rating as a pill: its colour and the word (D17). Returns where it ends.
local function ratingPill(parent: Instance, ratingId: string, x: number, y: number): number
	local rating = Cases.rating(ratingId)
	local w = widthOf(rating.name, "small") + 16
	local pill = Theme.box(parent, "Rating", x, y, w, 19, hex(rating.color), 6)
	pill.ZIndex = 4
	local label = Theme.textAt(pill, rating.name, "small", hex(rating.ink), 0, 0, w, 19)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.ZIndex = 5
	return x + w
end

-- A plate that is lit from its middle in a colour of its own.
local function litPlate(parent: Instance, w: number, h: number, tint: Color3, radius: number): Frame
	local plate = Theme.box(parent, "Picture", 0, 0, w, h, tint, radius)
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(120, 120, 120))
	shade.Rotation = 90
	shade.Parent = plate
	return plate
end

-- The card of a case: a tap on the picture looks inside.
function CaseView.case(frame: Frame, card: CaseCard, w: number, h: number)
	local high = h - 196
	local plate = litPlate(frame, w, high, hex(card.case.face), 12)
	picture(plate, "case_" .. card.case.art, "closed", false)
	local look = Instance.new("TextButton")
	look.Name = "Look"
	look.Text = ""
	look.BackgroundTransparency = 1
	look.Size = UDim2.fromScale(1, 1)
	look.ZIndex = 6
	look.Activated:Connect(card.onLook)
	look.Parent = plate
	ShopView.badge(frame, "Look inside", w - 8, 8, color.face, color.ink)
	Theme.fit(
		Theme.textAt(frame, card.case.name, "item", color.text, 10, high + 6, w - 20, 22),
		"item",
		w - 20
	)

	-- Everything that can come out, with its chance for this player, and what it is good for.
	local chances: { [string]: number } = {}
	for _, odd in Cases.odds(card.owned, card.case) do
		chances[odd.item.id] = odd.percent
	end
	for i, itemId in { card.case.legend, card.case.mythic } do
		local item, y = Cases.item(itemId), high + 32 + (i - 1) * 48
		local x = ratingPill(frame, item.rating, 10, y + 2) + 7
		local percent = chances[itemId]
		local right = if percent then CaseView.percent(percent) else "Yours"
		local rightW = widthOf(right, "item") + 4
		local tint = if percent then color.text else color.textMuted
		Theme.fit(
			Theme.textAt(frame, item.name, "body", tint, x, y, w - x - rightW - 14, 23),
			"body",
			w - x - rightW - 14
		)
		local label = Theme.textAt(
			frame,
			right,
			"item",
			if percent then color.accent else color.good,
			w - rightW - 10,
			y,
			rightW,
			23
		)
		label.TextXAlignment = Enum.TextXAlignment.Right
		Gain.plate(frame, Cases.gain(itemId), 10, y + 23, "small", w - 20)
	end
	ShopView.priceKey(frame, card.price, 8, h - ShopView.KEY_H - 8, w - 16)
end

-- One of the instruments in a case, large, with whoever plays it.
function CaseView.item(frame: Frame, card: ItemCard, w: number, h: number)
	local item = card.item
	local high = h - 158
	local plate = litPlate(frame, w, high, hex(item.color):Lerp(DARK, 0.72), 12)
	picture(plate, item.id, "player", true)
	local small = Theme.box(frame, "Tool", 10, 10, 74, 74, DARK, 10)
	small.BackgroundTransparency = 0.35
	picture(small, item.id, "tool", false)
	if card.percent then
		ShopView.badge(frame, CaseView.percent(card.percent), w - 10, 10, color.face, color.ink)
	elseif card.owned then
		ShopView.badge(frame, "Yours", w - 10, 10, color.good, color.ink)
	end
	local x = ratingPill(frame, item.rating, 12, high + 9) + 8
	Theme.fit(
		Theme.textAt(frame, item.name, "number", color.text, x, high + 6, w - x - 10, 24),
		"number",
		w - x - 10
	)
	Gain.plate(frame, Cases.gain(item.id), 12, high + 34, "normal", w - 24)
	ShopView.paragraph(
		frame,
		played(item) .. ". " .. item.about,
		"small",
		color.textMuted,
		12,
		high + 66,
		w - 24,
		34
	)
	ShopView.priceKey(frame, card.price, 8, h - ShopView.KEY_H - 8, w - 16)
end

-- An instrument in the collection. As in the design: a square frame for a legendary one, a round one for a mythic one.
function CaseView.icon(frame: Frame, card: StageCard, w: number, h: number)
	local item, rating = card.item, Cases.rating(card.item.rating)
	local size = math.min(w - 24, h - 100)
	local round = item.rating == "mythic"
	local rim = Theme.box(
		frame,
		"Rim",
		(w - size) / 2,
		10,
		size,
		size,
		if card.owned then hex(rating.color) else color.line,
		if round then size / 2 else 14
	)
	local inside = Theme.box(
		rim,
		"Inside",
		4,
		4,
		size - 8,
		size - 8,
		if card.owned then hex(item.color):Lerp(DARK, 0.7) else color.well,
		if round then (size - 8) / 2 else 11
	)
	local view = picture(inside, item.id, "tool", false)
	if not card.owned then
		view.ImageColor3 = Color3.new()
		view.ImageTransparency = 0.35
	end
	local name = Theme.textAt(
		frame,
		if card.owned then item.name else "Not found yet",
		"body",
		if card.owned then color.text else color.textMuted,
		4,
		size + 13,
		w - 8,
		20
	)
	name.TextXAlignment = Enum.TextXAlignment.Center
	Theme.fit(name, "body", w - 10)
	if not card.owned then
		local x = (w - widthOf(rating.name, "small") - 16) / 2
		ratingPill(frame, item.rating, x, size + 34)
	end
	local gainW = math.min(w - 8, Gain.width(Cases.gain(item.id), "small"))
	local gainY = if card.owned then size + 35 else size + 58
	Gain.plate(frame, Cases.gain(item.id), (w - gainW) / 2, gainY, "small", w - 8)
	if not card.owned then
		return
	end
	local b, face = Theme.key(
		frame,
		"Stage",
		if card.shown then color.panel else color.accent,
		if card.shown then color.well else color.accentShade,
		8
	)
	b.Position = UDim2.fromOffset(px(8), px(h - 36))
	b.Size = UDim2.fromOffset(px(w - 16), px(29))
	local label = Theme.textAt(
		face,
		if card.shown then "Take off" else "Put on stage",
		"body",
		if card.shown then color.text else color.ink,
		0,
		0,
		w - 16,
		26
	)
	label.TextXAlignment = Enum.TextXAlignment.Center
	Theme.fit(label, "body", w - 22)
	b.Activated:Connect(card.onTap)
end

-- The opening ------------------------------------------------------------------------

local WARM = { "#FFE3B0", "#FF9A3D", "#FFF6DF", "#FF5C9A" }
local SHAKES, SHAKE_SECONDS = 7, 0.13

-- Light that comes out from behind something, as long rays around the middle of `parent`.
local function rays(parent: Instance, size: number, tints: { string }): Frame
	local wheel = Theme.box(parent, "Rays", 0, 0, 0, 0)
	wheel.AnchorPoint = Vector2.new(0.5, 0.5)
	wheel.Position = UDim2.fromScale(0.5, 0.5)
	wheel.Size = UDim2.fromOffset(px(size), px(size))
	for i = 1, 18 do
		local ray = Instance.new("Frame")
		ray.Name = "Ray"
		ray.BorderSizePixel = 0
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.new(if i % 2 == 0 then 1 else 0.8, 0, 0, px(if i % 3 == 0 then 26 else 15))
		ray.Rotation = i * 10
		ray.BackgroundColor3 = hex(tints[i % #tints + 1])
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
		ray.Parent = wheel
	end
	return wheel
end

-- `scene`: plays the opening in 3D, behind this (CaseScene.play); without one it is drawn.
-- `isCovered`: whether Roblox's purchase window is still open.
export type Opening = {
	case: any,
	item: any,
	onStage: () -> boolean,
	onDone: () -> (),
	scene: ((show: any) -> string)?,
	isCovered: (() -> boolean)?,
}

local DIM = 0.12 -- how much of the game shows through behind a drawn opening
local LOOK = 0.1 -- seconds between two looks whether Roblox's window is gone
local BESIDE, SIDE = 620, 28 -- on a screen this wide the words of a scene stand beside their key, this far from the edge
local SPIN = TweenInfo.new(40, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1)
local POP = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local RISE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function middle(cover: Instance, name: string, s: number): Frame
	local f = Theme.box(cover, name, 0, 0, s, s)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.new(0.5, 0, 0.5, -px(46))
	return f
end

local function lightBehind(cover: Instance, size: number): Frame
	local wheel = rays(middle(cover, "Light", size * 1.9), size * 1.9, WARM)
	TweenService:Create(wheel, SPIN, { Rotation = 360 }):Play()
	return wheel
end

-- The case shakes and bursts open. `isOver`: somebody taps, or it was put away. Returns the light it leaves.
local function drawCase(
	cover: Instance,
	case: any,
	size: number,
	wait: (seconds: number) -> (),
	isOver: () -> boolean
): Frame
	local shut = middle(cover, "Case", size)
	picture(shut, "case_" .. case.art, "closed", false)
	for i = 1, SHAKES do
		if isOver() then
			break
		end
		local turn = TweenInfo.new(SHAKE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local lean = (if i % 2 == 0 then 1 else -1) * (1.5 + i)
		TweenService:Create(shut, turn, { Rotation = lean }):Play()
		wait(SHAKE_SECONDS + math.max(0, 0.16 - i * 0.02))
	end
	shut:Destroy()

	local wheel = lightBehind(cover, size)
	local open = middle(cover, "Case", size)
	picture(open, "case_" .. case.art, "open", false)
	local grow = Instance.new("UIScale")
	grow.Scale = 0.7
	grow.Parent = open
	TweenService
		:Create(grow, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.1 })
		:Play()
	if not isOver() then
		wait(0.9)
	end
	open:Destroy()
	return wheel
end

-- Whoever plays the instrument, in light of its colours.
local function drawPrize(cover: Instance, item: any, size: number, wheel: Frame)
	local rating = Cases.rating(item.rating)
	for _, ray in wheel:GetChildren() do
		if ray:IsA("Frame") then
			ray.BackgroundColor3 = hex(if ray.Rotation % 20 == 0 then item.color else rating.color)
		end
	end
	local prize = middle(cover, "Prize", size)
	picture(prize, item.id, "player", true)
	local pop = Instance.new("UIScale")
	pop.Scale = 0.4
	pop.Parent = prize
	TweenService:Create(pop, POP, { Scale = 1 }):Play()
end

-- What it is, what it is good for, and the key that ends the opening. They stand on something dark, not on the light.
-- Over a scene they rise from below, and stand beside the key, so that they hide little of it.
local function drawWords(
	cover: Instance,
	opening: Opening,
	screen: Vector2,
	overScene: boolean,
	done: () -> ()
)
	local item, rating = opening.item, Cases.rating(opening.item.rating)
	local beside = overScene and screen.X >= BESIDE
	local words = Theme.box(cover, "Words", 0, 0, screen.X, screen.Y)
	local high = if beside then 134 else 176
	local foot = Theme.box(words, "Foot", 0, screen.Y - high, screen.X, high, DARK)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(if beside then 0.35 else 0.18, 0.12),
		NumberSequenceKeypoint.new(1, 0),
	})
	fade.Parent = foot

	local nameW = widthOf(item.name, "big")
	local pillW = widthOf(rating.name, "small") + 16
	local gain = Cases.gain(item.id)
	local b, face = Theme.key(words, "Great", color.accent, color.accentShade, 10)
	local keyW = 240
	if beside then
		ratingPill(words, item.rating, SIDE, screen.Y - 97)
		Theme.textAt(words, item.name, "big", color.text, SIDE + pillW + 10, screen.Y - 105, nameW + 10, 36)
		local room = screen.X - keyW - 2 * SIDE - 12
		Theme.textAt(words, played(item), "body", color.textMuted, SIDE, screen.Y - 70, room, 20)
		Gain.plate(words, gain, SIDE, screen.Y - 44, "normal", room)
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, -px(SIDE), 0, px(screen.Y - 72))
	else
		local x = (screen.X - nameW - pillW - 10) / 2
		ratingPill(words, item.rating, x, screen.Y - 160)
		Theme.textAt(words, item.name, "big", color.text, x + pillW + 10, screen.Y - 168, nameW + 10, 36)
		local line =
			Theme.textAt(words, played(item), "body", color.textMuted, 0, screen.Y - 134, screen.X, 20)
		line.TextXAlignment = Enum.TextXAlignment.Center
		local gainW = Gain.width(gain, "normal")
		Gain.plate(words, gain, (screen.X - gainW) / 2, screen.Y - 109, "normal", screen.X)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.new(0.5, 0, 0, px(screen.Y - 68))
	end
	b.Size = UDim2.fromOffset(px(keyW), px(48))
	b.ZIndex = 21
	Icons.draw(face, "check", 14, 14, 17, color.ink, color.accent)
	local label = Theme.textAt(
		face,
		if opening.onStage() then "It is on your stage" else "Keep it",
		"item",
		color.ink,
		24,
		0,
		keyW - 24,
		45
	)
	label.TextXAlignment = Enum.TextXAlignment.Center
	b.Activated:Connect(done)
	if overScene then
		words.Position = UDim2.fromOffset(0, px(40))
		TweenService:Create(words, RISE, { Position = UDim2.new() }):Play()
	end
end

-- Only this key skips a scene: it was paid for, so a tap beside it must not.
local function skipKey(cover: Instance, onSkip: () -> ()): TextButton
	local b, face = Theme.key(cover, "Skip", color.raised, color.well, 10)
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = UDim2.new(1, -px(14), 0, px(12))
	b.Size = UDim2.fromOffset(px(88), px(44))
	b.ZIndex = 21
	local label = Theme.textAt(face, "Skip", "item", color.text, 0, 0, 88, 41)
	label.TextXAlignment = Enum.TextXAlignment.Center
	b.Activated:Connect(onSkip)
	return b
end

-- Over the whole screen: the scene in 3D, or, drawn, the case that shakes and bursts open; then there is what was in
-- it. A tap goes on with the drawn one. `wait` is task.wait, for the specs; `onStage` is asked at the end, when the
-- server has said where it stands.
function CaseView.open(gui: ScreenGui, opening: Opening, wait: (seconds: number) -> ())
	local old = gui:FindFirstChild("Opening")
	if old then
		old:Destroy()
	end
	local cover = Instance.new("TextButton")
	cover.Name = "Opening"
	cover:SetAttribute("Quiet", true)
	cover.Text = ""
	cover.Modal = true -- in first person the mouse is locked, and nobody could reach the keys
	cover.AutoButtonColor = false
	cover.BorderSizePixel = 0
	cover.BackgroundColor3 = DARK
	cover.BackgroundTransparency = DIM
	cover.Size = UDim2.fromScale(1, 1)
	cover.ZIndex = 20
	cover.Parent = gui
	local title = Theme.text(cover, opening.case.name, "big", color.text)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Position = UDim2.new(0, 0, 1, -px(96))
	title.Size = UDim2.new(1, 0, 0, px(34))
	-- Asked when it is needed: a new layer does not know its size at once, and a window can change during a scene.
	local function screen(): Vector2
		return gui.AbsoluteSize / Theme.scale()
	end

	local skipped = false
	local function skip()
		skipped = true
	end
	local function isOver(): boolean
		return skipped or cover.Parent == nil
	end
	local function done()
		if cover.Parent then
			cover:Destroy()
			opening.onDone()
		end
	end

	-- Roblox's own window says "bought" over everything else: nothing begins before it is gone.
	local left = scenes.window
	while opening.isCovered and cover.Parent and left > 0 and opening.isCovered() do
		wait(LOOK)
		left -= LOOK
	end

	local ending = "failed"
	if opening.scene then
		cover.BackgroundTransparency = 1
		local key, said = skipKey(cover, skip), false
		ending = opening.scene({
			wait = wait,
			skipped = isOver,
			onStart = function()
				title.Visible = false
			end,
			onName = function()
				said = true
				key:Destroy()
				drawWords(cover, opening, screen(), true, done)
			end,
		})
		if said or not cover.Parent then
			return
		end
		key:Destroy()
		cover.BackgroundTransparency = DIM
		title.Visible = true
	end

	local size = math.min(340, screen().Y - 130)
	local wheel: Frame? = nil
	if ending == "failed" then
		skipped = false
		local tap = cover.Activated:Connect(skip)
		wheel = drawCase(cover, opening.case, size, wait, isOver)
		tap:Disconnect()
		if not cover.Parent then
			return
		end
	end
	drawPrize(cover, opening.item, size, wheel or lightBehind(cover, size))
	title:Destroy()
	drawWords(cover, opening, screen(), false, done)
end

return CaseView
