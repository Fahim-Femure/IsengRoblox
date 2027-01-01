--!strict
-- Draws what a special band sells (M3 wave B) from plain data: one piece of gear, big and turning, its
-- grade, how many there are left, and the key that buys it. Keeps no state and decides nothing. Sizes are
-- design pixels, see Theme.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any

local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local ModelThumb = require(script.Parent:WaitForChild("ModelThumb") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local color = Theme.color
local px = Theme.px

local KEY_H = 46
local WIDE, TALL = Vector2.new(470, 196), Vector2.new(300, 400)
local TEXT = "Numbered, and only for show in front of your plot. It changes no pay and no sound."
local FIRST_TEXT = "Your first piece costs less! Numbered, and only for show in front of your plot."

-- What the server tells (Remotes "BandOffer").
export type Offer = {
	bandId: string,
	price: number,
	usual: number, -- what it costs others, or the next time
	supply: number,
	left: number?, -- nil: not known yet
	seconds: number?, -- nil: as long as the band is here
}

local OfferView = {}

local function widthOf(value: string, style: string): number
	return Theme.textWidth(value, style) / Theme.scale()
end

-- How long the offer stands, in a few words.
function OfferView.timeText(seconds: number?): string
	if not seconds then
		return "While they are here"
	end
	local whole = math.max(0, math.ceil(seconds))
	return string.format("Offer ends in %d:%02d", whole // 60, whole % 60)
end

local function pill(parent: Instance, x: number, y: number, grade: any)
	local w = widthOf(grade.displayName, "badge") + 18
	local frame = Theme.box(parent, "Grade", x, y, w, 19, Color3.fromHex(grade.color), 9.5)
	frame.ZIndex = 4
	local label = Theme.text(frame, grade.displayName, "badge", Color3.fromHex(grade.ink))
	label.TextXAlignment = Enum.TextXAlignment.Center
end

local function picture(parent: Instance, offer: Offer, x: number, y: number, w: number, h: number)
	local box = Theme.box(parent, "PictureBox", x, y, w, h, color.face, 8)
	box.ClipsDescendants = true
	Theme.box(box, "Turntable", w * 0.18, h - 25, w * 0.64, 16, color.faceShade, 8)
	local folder = ReplicatedStorage:FindFirstChild(UiModels.FOLDER)
	local name = UiModels.gear(offer.bandId)
	local source = folder and name and folder:FindFirstChild(name)
	if source and source:IsA("Model") then
		ModelThumb.show(Theme.box(box, "Stage", 6, 5, w - 12, h - 18), source:Clone(), true)
	end
end

local function paragraph(parent: Instance, value: string, x: number, y: number, w: number, h: number)
	local t = Theme.textAt(parent, value, "body", color.textMuted, x, y, w, h)
	t.TextWrapped = true
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.LineHeight = 0.82
end

local function closeKey(parent: Instance, x: number, y: number, close: () -> ())
	local b, face = Theme.key(parent, "Close", color.raised, color.well, 8)
	b.Position = UDim2.fromOffset(px(x), px(y))
	b.Size = UDim2.fromOffset(px(44), px(44))
	b.ZIndex = 5
	Icons.draw(face, "close", 13, 11, 18, color.text, color.raised)
	b.Activated:Connect(close)
end

-- Buys, or says why not.
local function action(
	parent: Instance,
	offer: Offer,
	cash: number,
	x: number,
	y: number,
	w: number,
	buy: () -> (),
	getCash: (() -> ())?
)
	if offer.left ~= 0 and cash >= offer.price then
		local b, face = Theme.key(parent, "Buy", color.accent, color.accentShade, 8)
		b.Position = UDim2.fromOffset(px(x), px(y))
		b.Size = UDim2.fromOffset(px(w), px(KEY_H))
		local price = Money.short(offer.price)
		local wordW, priceW = widthOf("Buy", "item"), widthOf(price, "item")
		local at = (w - wordW - priceW - 27) / 2
		Theme.textAt(face, "Buy", "item", color.ink, at, 0, wordW, KEY_H - 3)
		Icons.draw(face, "cash", at + wordW + 5, 12, 19, nil, color.accent)
		Theme.textAt(face, price, "item", color.ink, at + wordW + 26, 0, priceW, KEY_H - 3)
		b.Activated:Connect(function()
			Theme.pop(b)
			buy()
		end)
		return
	end
	local text = if offer.left == 0
		then "Sold out"
		else string.format(
			"%s Cash, %s short",
			Money.short(offer.price),
			Money.short(offer.price - cash)
		)
	if getCash and offer.left ~= 0 then
		local keyW = widthOf("Get Cash", "item") + 26
		local b, face = Theme.key(parent, "GetCash", color.accent, color.accentShade, 8)
		b.Position = UDim2.fromOffset(px(x + w - keyW), px(y))
		b.Size = UDim2.fromOffset(px(keyW), px(KEY_H))
		local word = Theme.textAt(face, "Get Cash", "item", color.ink, 0, 0, keyW, KEY_H - 3)
		word.TextXAlignment = Enum.TextXAlignment.Center
		b.Activated:Connect(function()
			Theme.pop(b)
			getCash()
		end)
		w -= keyW + 8
	end
	local frame = Theme.box(parent, "Action", x, y, w, KEY_H, color.well, 8)
	Theme.stroke(frame, color.line)
	local label = Theme.text(frame, text, "item", color.textMuted)
	label.TextXAlignment = Enum.TextXAlignment.Center
	Theme.fit(label, "item", w - 16)
end

-- The card in the middle of the screen. `short`: a phone. `getCash`: opens the shop when the Cash is not
-- enough, nil if it sells none. Returns the card and a function that sets the time.
function OfferView.card(
	parent: Instance,
	offer: Offer,
	cash: number,
	short: boolean,
	buy: () -> (),
	close: () -> (),
	getCash: (() -> ())?
): (Frame, (seconds: number?) -> ())
	local size = if short then WIDE else TALL
	local w, h = size.X, size.Y
	local frame = Theme.box(parent, "Offer", 0, 0, w, h, color.panel, 12)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Active = true
	local grade = Bands.gradeOf(offer.bandId)
	local rim = Instance.new("UIStroke")
	rim.Color = Color3.fromHex(grade.color)
	rim.Thickness = px(2)
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = frame
	local left = if offer.left
		then string.format("%s of %s left", Store.withCommas(offer.left), Store.withCommas(offer.supply))
		else string.format("%s in all", Store.withCommas(offer.supply))
	local x, y, textW
	if short then
		picture(frame, offer, 10, 10, 160, h - 20)
		x, y, textW = 184, 12, w - 184 - 12
		closeKey(frame, w - 52, 8, close)
	else
		picture(frame, offer, 10, 10, w - 20, 206)
		x, y, textW = 14, 226, w - 28
		closeKey(frame, w - 60, 16, close)
	end
	pill(frame, if short then x else 18, if short then y else 18, grade)
	local nameY = if short then y + 23 else y
	local nameW = if short then textW - 46 else textW
	local name = Theme.textAt(frame, Bands.gearName(offer.bandId), "number", color.text, x, nameY, nameW, 26)
	Theme.fit(name, "number", nameW - 2)
	paragraph(frame, if offer.price < offer.usual then FIRST_TEXT else TEXT, x, nameY + 28, textW, 46)
	local infoY = nameY + (if short then 78 else 84)
	Theme.textAt(frame, left, "body", color.text, x, infoY, textW / 2, 18)
	local time = Theme.textAt(frame, "", "body", color.warn, x + textW / 2, infoY, textW / 2, 18)
	time.TextXAlignment = Enum.TextXAlignment.Right
	action(frame, offer, cash, x, h - KEY_H - 12, textW, buy, getCash)
	local function setTime(seconds: number?)
		time.Text = Theme.say(OfferView.timeText(seconds))
	end
	setTime(offer.seconds)
	return frame, setTime
end

return OfferView
