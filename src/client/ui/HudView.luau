--!strict
-- Draws the parts of the HUD (D32) from plain data: wallet, picture keys, wiring bar, client card,
-- banners. It keeps no game state and decides nothing; HudController owns the data and the layout.
-- Design: Figma page "HUD game (UI)". Sizes are design pixels, see Theme.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local ModelThumb = require(script.Parent:WaitForChild("ModelThumb") :: ModuleScript) :: any
local SignalMeter = require(script.Parent:WaitForChild("SignalMeter") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local StoreProps = require(Shared:WaitForChild("ui"):WaitForChild("StoreProps") :: ModuleScript) :: any
local portStyles = require(Shared:WaitForChild("config"):WaitForChild("portStyles") :: ModuleScript) :: any

local color = Theme.color
local px = Theme.px

local HudView = {}

-- Keys are 48 high: still >= 44 px (GDD 3.5) at the smallest phone scale.
HudView.CARD_W = 212
HudView.TILE_W = 84
HudView.TILE_H = 75
HudView.KEY_H = 48
HudView.BAR_W = 356
HudView.BAR_H = HudView.KEY_H + 12
HudView.GAP = 8
local CARD_W, TILE_W, TILE_H, KEY_H, BAR_W, GAP =
	HudView.CARD_W, HudView.TILE_W, HudView.TILE_H, HudView.KEY_H, HudView.BAR_W, HudView.GAP

local TILE_MIN_H = 60

-- The studios of the player as a row of keys above the client card (M2 K2).
HudView.STUDIOS_H = 48
local STUDIO_W, STUDIO_GAP = 67, 3
local STUDIOS_MAX_W = 243 -- then the row can be pushed to the side; half a key shows that there is more
function HudView.studiosWidth(count: number): number
	return math.clamp(count * (STUDIO_W + STUDIO_GAP) - STUDIO_GAP, CARD_W, STUDIOS_MAX_W)
end

export type ItemStatus = "live" | "plug" | "power" | "output" | "place" | "missing"
-- One line per kind of device. `live` of its `outputs` arrive: a drum kit has three, two mics have two.
export type ItemLine = {
	defId: string,
	name: string,
	status: ItemStatus,
	connector: string?,
	live: number,
	outputs: number,
}
export type CardState = {
	studioId: string,
	archetypeId: string,
	archetypeName: string,
	styleName: string?, -- what the studio is known for
	score: number,
	goal: number,
	room: number?, -- what the room does for the signal, 1 = nothing
	lines: { ItemLine },
}
-- title, sub: what the card says instead of their name and kind (special bands).
export type Client = { name: string, archetypeId: string, studioId: string, title: string?, sub: string? }
export type StudioStatus = "free" | "walking" | "setup" | "ready" | "playing"
export type StudioKey = {
	id: string,
	name: string,
	status: StudioStatus,
	progress: number?, -- 0..1 while playing
	timeLeft: string?,
}
export type ClientBanner = {
	title: string,
	hint: string?,
	ready: boolean?,
	walking: boolean?, -- not in the studio yet
	progress: number?, -- 0..1 while playing
	timeLeft: string?,
}
-- `lines`: room for this many lines of text, however short it is.
export type TutorialStep = {
	id: string,
	text: string,
	index: number,
	total: number,
	button: string?,
	lines: number?,
}

local STATUS: { [string]: { text: string, color: Color3 } } = {
	live = { text = "Live", color = color.good },
	plug = { text = "Plug in", color = color.warn },
	power = { text = "No power", color = color.warn },
	output = { text = "No output", color = color.warn },
	place = { text = "Place it", color = color.warn },
	missing = { text = "Not owned", color = color.bad },
}

-- A text's width in design pixels.
local function widthOf(value: string, style: string): number
	return Theme.textWidth(value, style) / Theme.scale()
end

local function centered(parent: Instance, value: string, style: string, tint: Color3): TextLabel
	local label = Theme.text(parent, value, style, tint)
	label.TextXAlignment = Enum.TextXAlignment.Center
	return label
end

-- Wrapped text with the design's 17 px line step (the font's own step is wider). Roblox drops lines
-- that do not fit at the font's own step, before LineHeight applies, so the box grows around its
-- centre until `lines` of them fit.
local function wrap(label: TextLabel, lines: number)
	label.TextWrapped = true
	label.LineHeight = math.clamp(17 * Theme.scale() / label.TextSize, 0.75, 1)
	local h = label.Size.Y.Offset
	local extra = math.max(0, lines * label.TextSize + 2 - h)
	label.Size += UDim2.fromOffset(0, extra)
	label.Position -= UDim2.fromOffset(0, math.floor(extra / 2))
end

-- How many lines a text takes in a column, breaking between words as TextWrapped does.
local function lineCount(value: string, style: string, w: number): number
	local lines, line = 1, ""
	for _, word in string.split(value, " ") do
		local longer = if line == "" then word else line .. " " .. word
		if line ~= "" and widthOf(longer, style) > w then
			lines += 1
			line = word
		else
			line = longer
		end
	end
	return lines
end

-- Wallet -------------------------------------------------------------------------

HudView.withCommas = Store.withCommas -- counts
HudView.short = Money.short -- Cash

-- Fills `frame` and makes it as wide as the numbers need.
function HudView.wallet(frame: Frame, cash: number, reputation: number)
	for _, child in frame:GetChildren() do
		if not child:IsA("UIScale") then
			child:Destroy()
		end
	end
	Theme.corner(frame, 14)
	Theme.stroke(frame, color.line)
	local x = 14
	local function number(value: string)
		local w = widthOf(value, "number")
		Theme.textAt(frame, value, "number", color.text, x, 0, w, 44)
		x += w
	end
	Icons.draw(frame, "cash", x - 1, 12, 20)
	x += 26
	number(HudView.short(cash))
	x += 8
	Theme.box(frame, "Divider", x, 11, 1, 22, color.line)
	x += 9
	Icons.draw(frame, "reputation", x - 1, 12, 20)
	x += 26
	number(HudView.short(reputation))
	frame.Size = UDim2.fromOffset(px(x + 14), px(44))
end

-- How wide `wallet` makes itself, in screen pixels.
function HudView.walletWidth(cash: number, reputation: number): number
	local numbers = widthOf(HudView.short(cash), "number") + widthOf(HudView.short(reputation), "number")
	return px(14 + 26 + 8 + 9 + 26 + 14 + numbers)
end

-- "+1.2K" rises out of the wallet and fades.
function HudView.gain(frame: Frame, amount: number)
	local holder = frame.Parent
	if not holder then
		return
	end
	local label = Theme.text(holder, "+" .. HudView.short(amount), "number", color.accent)
	label.Name = "Gain"
	label.AnchorPoint = Vector2.new(0, 0)
	label.TextStrokeTransparency = 0.5
	label.TextStrokeColor3 = color.ink
	label.Size = UDim2.fromOffset(px(120), px(24))
	label.ZIndex = 6
	local from = frame.Position + UDim2.fromOffset(px(40) - frame.Size.X.Offset, px(44))
	label.Position = from + UDim2.fromOffset(0, px(22))
	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, info, { Position = from }):Play()
	local fade = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.75)
	TweenService:Create(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(label, 1.3)
end

-- Right column: Clients, Music Store, Gear, view; in the store only Clients and the way back ---------

export type KeysState = {
	view: string,
	waiting: number,
	gear: number,
	inStore: boolean,
	hot: boolean, -- the store key is the next step (tutorial)
}
export type Keys = {
	setWaiting: (number) -> (),
	setGear: (number) -> (),
	setView: (string) -> (),
	setHot: (boolean) -> (),
}

-- A key with a picture: above the name, or beside it when there is little height.
local function tile(
	parent: Instance,
	name: string,
	text: string,
	y: number,
	h: number,
	draw: (picture: Frame) -> (),
	press: (string) -> ()
): TextButton
	local b, face = Theme.key(parent, name, color.panel, color.well, 14)
	b.Position = UDim2.fromOffset(0, px(y))
	b.Size = UDim2.fromOffset(px(TILE_W), px(h))
	Theme.stroke(b, color.line)
	if h >= TILE_MIN_H then
		draw(Theme.box(face, "PictureBox", GAP, 7, TILE_W - 2 * GAP, h - 34, color.faceShade, 8))
		local label = Theme.textAt(face, text, "item", color.text, 0, h - 26, TILE_W, 21)
		label.TextXAlignment = Enum.TextXAlignment.Center
		Theme.fit(label, "item", TILE_W - 6)
	else
		local side = h - 17
		draw(Theme.box(face, "PictureBox", 6, 7, side, side, color.faceShade, 7))
		local label = Theme.textAt(face, text, "small", color.text, side + 9, 0, TILE_W - side - 11, h - 3)
		label.TextWrapped = true
		label.LineHeight = 0.8
		label.FontFace = Theme.font.bold
	end
	b.Activated:Connect(function()
		Theme.pop(b)
		press(name)
	end)
	return b
end

local function photo(modelName: string?): (Frame) -> ()
	return function(picture: Frame)
		ModelThumb.new(picture, modelName)
	end
end

local function storePicture(picture: Frame)
	picture.BackgroundColor3 = Color3.fromHex("#BFD3D8")
	ModelThumb.show(picture, StoreProps.build("store"), false)
end

local function homePicture(picture: Frame)
	local w, h = picture.Size.X.Offset / Theme.scale(), picture.Size.Y.Offset / Theme.scale()
	local size = math.min(w, h) - 4
	Icons.draw(picture, "home", (w - size) / 2, (h - size) / 2, size, nil, color.faceShade)
end

-- A number on the corner of a key; 0 hides it.
local function badge(key: GuiObject): (number) -> ()
	local frame = Theme.box(key, "Badge", TILE_W - 17, -5, 22, 22, color.accent, 11)
	frame.ZIndex = 5
	local count = centered(frame, "", "item", color.ink)
	return function(n: number)
		frame.Visible = n > 0
		count.Text = tostring(n)
	end
end

-- The key of the quests, a square beside the column. The returned function shows how many wait to be
-- claimed.
function HudView.questKey(parent: Instance, press: () -> ()): (TextButton, (number) -> ())
	local b, face = Theme.key(parent, "Quests", color.panel, color.well, 14)
	b.Size = UDim2.fromOffset(px(KEY_H), px(KEY_H))
	Theme.stroke(b, color.line)
	Icons.draw(face, "quest", 9, 6, 30)
	local mark = Theme.box(b, "Badge", KEY_H - 17, -5, 22, 22, color.accent, 11)
	mark.ZIndex = 5
	local count = centered(mark, "", "item", color.ink)
	b.Activated:Connect(function()
		Theme.pop(b)
		press()
	end)
	return b, function(n: number)
		mark.Visible = n > 0
		count.Text = tostring(n)
	end
end

-- The key to build studios, beside the column.
HudView.BUILD_W, HudView.BUILD_H = 64, 62
function HudView.buildKey(parent: Instance, press: () -> ()): TextButton
	local w, h = HudView.BUILD_W, HudView.BUILD_H
	local b, face = Theme.key(parent, "Studios", color.panel, color.well, 14)
	b.Size = UDim2.fromOffset(px(w), px(h))
	Theme.stroke(b, color.line)
	Icons.draw(face, "build", (w - 32) / 2, 5, 32)
	local label = Theme.textAt(face, "Build", "item", color.text, 0, 37, w, 20)
	label.TextXAlignment = Enum.TextXAlignment.Center
	b.Activated:Connect(function()
		Theme.pop(b)
		press()
	end)
	return b
end

-- The key of the shop for Robux, a square below the quests.
function HudView.shopKey(parent: Instance, press: () -> ()): TextButton
	local b, face = Theme.key(parent, "Shop", color.panel, color.well, 14)
	b.Size = UDim2.fromOffset(px(KEY_H), px(KEY_H))
	Theme.stroke(b, color.line)
	Icons.draw(face, "shop", 9, 6, 30)
	b.Activated:Connect(function()
		Theme.pop(b)
		press()
	end)
	return b
end

-- The key of the admin tools, below the shop. Only an admin has it.
function HudView.adminKey(parent: Instance, press: () -> ()): TextButton
	local b, face = Theme.key(parent, "Admin", color.panel, color.well, 14)
	b.Size = UDim2.fromOffset(px(KEY_H), px(KEY_H))
	Theme.stroke(b, color.line)
	Icons.draw(face, "crown", 9, 6, 30)
	b.Activated:Connect(function()
		Theme.pop(b)
		press()
	end)
	return b
end

-- `room` is the height there is for the column; the pictures shrink to fit it.
function HudView.keys(parent: Instance, state: KeysState, room: number, press: (string) -> ()): (Frame, Keys)
	local tileH = math.min(TILE_H, math.floor((room - KEY_H) / 3 - GAP))
	if state.inStore then
		tileH = math.min(TILE_H, math.floor((room - GAP) / 2))
	elseif tileH < TILE_MIN_H then
		tileH = math.clamp(math.floor((room - 3 * GAP) / 4), 44, KEY_H)
	end
	local step = tileH + GAP
	local keyH = math.min(KEY_H, tileH)
	local keys =
		Theme.box(parent, "Keys", 0, 0, TILE_W, if state.inStore then step + tileH else 3 * step + keyH)
	local clients =
		tile(keys, "Clients", "Clients", 0, tileH, photo(UiModels.npc("Owen", "podcast_duo")), press)
	local travel = if state.inStore
		then tile(keys, "Travel", "Back to studio", step, tileH, homePicture, press)
		else tile(keys, "Travel", "Music Store", step, tileH, storePicture, press)
	local rim = travel:FindFirstChildOfClass("UIStroke") :: UIStroke
	local function setHot(hot: boolean)
		rim.Color = if hot then color.accent else color.line
		rim.Thickness = if hot then 2.5 else 1
	end
	setHot(state.hot)
	local setWaiting = badge(clients)
	setWaiting(state.waiting)
	local result: Keys = {
		setWaiting = setWaiting,
		setGear = function() end,
		setView = function() end,
		setHot = setHot,
	}
	if state.inStore then
		return keys, result
	end

	local gearKey = tile(keys, "Gear", "Gear", 2 * step, tileH, photo(UiModels.device("mixer_2ch")), press)
	result.setGear = badge(gearKey)
	result.setGear(state.gear)
	local b, face = Theme.key(keys, "View", color.panel, color.well, 14)
	b.Position = UDim2.fromOffset(0, px(3 * step))
	b.Size = UDim2.fromOffset(px(TILE_W), px(keyH))
	Theme.stroke(b, color.line)
	local pictures: { [string]: Frame } = {}
	for name, icon in { Wire = "wire", Walk = "walk" } do
		pictures[name] = Icons.draw(face, icon, 9, (keyH - 27) / 2, 24)
	end
	local viewLabel = Theme.textAt(face, state.view, "item", color.text, 37, 0, TILE_W - 39, keyH - 3)
	b.Activated:Connect(function()
		Theme.pop(b)
		press("View")
	end)
	result.setView = function(value: string)
		viewLabel.Text = value
		for name, icon in pictures do
			icon.Visible = name == value
		end
	end
	result.setView(state.view)
	return keys, result
end

-- Wiring bar: cable quality and Suggest ----------------------------------------------

function HudView.wiringBar(
	parent: Instance,
	premiumOwned: boolean,
	pick: (premium: boolean) -> (),
	press: (string) -> ()
): (Frame, (premium: boolean) -> ())
	local bar = Theme.box(parent, "WiringBar", 0, 0, BAR_W, HudView.BAR_H, color.panel, 14)
	Theme.stroke(bar, color.line)
	Icons.draw(bar, "wire", 9, 16, 27)

	local well = Theme.box(bar, "CableQuality", 43, 6, 182, KEY_H, color.well, 10)
	local labels: { [boolean]: TextLabel } = {}
	local frames: { [boolean]: Frame } = {}
	local function segment(name: string, x: number, w: number, premium: boolean)
		local f = Theme.box(well, name, x, 0, w, KEY_H, color.face, 10)
		local locked = premium and not premiumOwned
		local textW = widthOf(name, "item")
		local start = (w - textW - (if locked then 19 else 0)) / 2
		if locked then
			Icons.draw(f, "lock", start, 17, 13, color.textMuted, color.well)
			start += 19
		end
		labels[premium] = Theme.textAt(f, name, "item", color.textMuted, start, 0, textW, KEY_H)
		frames[premium] = f
		local hit = Instance.new("TextButton")
		hit.Name = "Hit"
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.Parent = f
		hit.Activated:Connect(function()
			pick(premium)
		end)
	end
	segment("Basic", 0, 74, false)
	segment("Premium", 74, 108, true)

	local suggest, face = Theme.key(bar, "Suggest", color.raised, color.well, 10)
	suggest.Position = UDim2.fromOffset(px(233), px(6))
	suggest.Size = UDim2.fromOffset(px(BAR_W - 239), px(KEY_H))
	Theme.stroke(suggest, color.line)
	Icons.draw(face, "bulb", 11, 10, 24)
	Theme.textAt(face, "Suggest", "item", color.text, 39, 0, 74, KEY_H - 3)
	suggest.Activated:Connect(function()
		Theme.pop(suggest)
		press("Suggest")
	end)

	return bar,
		function(premium: boolean)
			for isPremium, f in frames do
				local on = isPremium == premium
				f.BackgroundTransparency = if on then 0 else 1
				labels[isPremium].TextColor3 = if on then color.ink else color.textMuted
			end
		end
end

-- Plot picker (D35): from one free plot to the next, and build on this one --------------

export type PickerState = { label: string, free: boolean }

function HudView.pickerBar(parent: Instance, press: (action: string) -> ()): (Frame, (PickerState) -> ())
	local bar = Theme.box(parent, "PlotPicker", 0, 0, BAR_W, HudView.BAR_H, color.panel, 14)
	Theme.stroke(bar, color.line)
	local function key(name: string, text: string, x: number, w: number, main: boolean): TextButton
		local b, face = Theme.key(
			bar,
			name,
			if main then color.accent else color.raised,
			if main then color.accentShade else color.well,
			10
		)
		b.Position = UDim2.fromOffset(px(x), px(6))
		b.Size = UDim2.fromOffset(px(w), px(KEY_H))
		centered(face, text, if main then "item" else "number", if main then color.ink else color.text)
		b.Activated:Connect(function()
			Theme.pop(b)
			press(name)
		end)
		return b
	end
	key("Previous", "<", 6, 48, false)
	local label = Theme.textAt(bar, "", "item", color.text, 58, 6, 122, KEY_H)
	label.TextXAlignment = Enum.TextXAlignment.Center
	key("Next", ">", 184, 48, false)
	local build = key("Build", "Build here", 240, BAR_W - 246, true)
	return bar, function(state: PickerState)
		label.Text = state.label
		build.Visible = state.free
	end
end

-- Placing an item (D36): turn it, put it down or leave it -------------------------------

export type PlacerState = { label: string, ok: boolean }

-- Actions: "TurnStart" and "TurnStop" (it keeps turning while held), "Cancel", "Place".
function HudView.placerBar(parent: Instance, press: (action: string) -> ()): (Frame, (PlacerState) -> ())
	local bar = Theme.box(parent, "Placer", 0, 0, BAR_W, HudView.BAR_H, color.panel, 14)
	Theme.stroke(bar, color.line)
	local function key(name: string, x: number, w: number, main: boolean): (TextButton, Frame)
		local b, face = Theme.key(
			bar,
			name,
			if main then color.accent else color.raised,
			if main then color.accentShade else color.well,
			10
		)
		b.Position = UDim2.fromOffset(px(x), px(6))
		b.Size = UDim2.fromOffset(px(w), px(KEY_H))
		return b, face
	end
	local turn, turnFace = key("Turn", 6, 74, false)
	Icons.draw(turnFace, "turn", 9, 14, 18, color.accent)
	Theme.textAt(turnFace, "Turn", "item", color.text, 32, 0, 40, KEY_H - 3)
	local turning = false
	local function stop()
		if turning then
			turning = false
			press("TurnStop")
		end
	end
	turn.MouseButton1Down:Connect(function()
		turning = true
		press("TurnStart")
	end)
	turn.MouseButton1Up:Connect(stop)
	turn.MouseLeave:Connect(stop)
	local label = Theme.textAt(bar, "", "small", color.text, 86, 6, 106, KEY_H)
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	local cancel, cancelFace = key("Cancel", 198, 68, false)
	centered(cancelFace, "Cancel", "item", color.text)
	cancel.Activated:Connect(function()
		press("Cancel")
	end)
	local place, placeFace = key("Place", 272, BAR_W - 278, true)
	local placeLabel = centered(placeFace, "Place", "item", color.ink)
	place.Activated:Connect(function()
		Theme.pop(place)
		press("Place")
	end)
	return bar,
		function(state: PlacerState)
			label.Text = state.label
			label.TextColor3 = if state.ok then color.text else color.bad
			placeFace.BackgroundTransparency = if state.ok then 0 else 0.6
			placeLabel.TextTransparency = if state.ok then 0 else 0.4
		end
end

-- Client card ----------------------------------------------------------------------

-- Sources with several plugs say how many are in.
local function statusText(line: ItemLine): string
	if line.status == "plug" and line.outputs > 1 then
		return string.format("%d/%d in", line.live, line.outputs)
	end
	return STATUS[line.status].text
end

-- The sources of a band on a small screen: pictures side by side with a mark, and in words the first one
-- that needs something.
local DENSE_H = 70
local function sourceStrip(parent: Instance, lines: { ItemLine }, y: number)
	local size, w = 34, CARD_W - 20
	local step = math.min(size + 6, (w - size) / math.max(1, #lines - 1))
	local open: ItemLine? = nil
	for i, line in lines do
		local x = 10 + (i - 1) * step
		local tint = STATUS[line.status].color
		local box = Theme.box(parent, "PictureBox", x, y, size, size, color.face, 6)
		ModelThumb.new(box, UiModels.device(line.defId), line.status == "missing")
		if line.status == "live" then
			local mark = Theme.box(parent, "Mark", x + size - 13, y + size - 13, 16, 16, color.panel, 8)
			Icons.draw(mark, "check", 2.5, 2.5, 11, color.good)
		else
			Theme.box(parent, "Mark", x, y + size + 3, size, 4, tint, 2)
			open = open or line
		end
	end
	local text = if open then open.name .. ": " .. string.lower(statusText(open)) else "Everybody is live"
	local tint = if open then STATUS[open.status].color else color.good
	local label = Theme.textAt(parent, text, "small", tint, 10, y + size + 11, w, 18)
	Theme.fit(label, "small", w)
end

local function sourceRow(parent: Instance, line: ItemLine, y: number)
	local w = CARD_W - 20
	local row = Theme.box(parent, "Source", 10, y, w, 28)
	local thumb = Theme.box(row, "PictureBox", 0, 0, 28, 28, color.face, 6)
	ModelThumb.new(thumb, UiModels.device(line.defId), line.status == "missing")
	local status = STATUS[line.status]
	local text = statusText(line)
	local right = w - widthOf(text, "small")
	Theme.textAt(row, text, "small", status.color, right, 0, w - right, 28)
	if line.status == "live" then
		right -= 20
		Icons.draw(row, "check", right, 7, 14, color.good)
	elseif line.status == "plug" then
		local style = line.connector and portStyles.styles[line.connector]
		if style then
			right -= 21
			Icons.port(row, style, right, 6.5, 15)
		end
	end
	Theme.textAt(row, line.name, "body", color.text, 36, 0, right - 38, 28)
end

-- `client` is the accepted client in this studio, or nil while nobody is there. A compact card has no
-- list of sources; one that would not fit in `room` (design pixels) shows them as pictures only.
-- Returns the meter's `set`.
function HudView.card(
	parent: Instance,
	card: CardState,
	client: Client?,
	compact: boolean,
	room: number
): (score: number, goal: number, animate: boolean?) -> ()
	local rows = if compact then 0 else #card.lines
	local dense = rows > 0 and 140 + rows * 36 > room
	local h = 140 + (if dense then DENSE_H else rows * 36)
	local frame = Theme.box(parent, "Card", 0, 0, CARD_W, h, color.panel, 14)
	Theme.stroke(frame, color.line)
	local portrait = Theme.box(frame, "PictureBox", 10, 11, 44, 44, color.faceShade, 8)
	if client then
		ModelThumb.new(portrait, UiModels.npc(client.name, client.archetypeId))
	else
		local last = card.lines[#card.lines]
		ModelThumb.new(portrait, last and UiModels.device(last.defId))
	end
	Theme.tape(frame, if client then client.title or client.name else card.archetypeName, 61, 11, CARD_W - 67)
	local sub = if client
		then client.sub or card.archetypeName
		elseif card.styleName then card.styleName .. " studio"
		else "No client yet"
	Theme.textAt(frame, sub, "small", color.textMuted, 62, 39, CARD_W - 72, 17)
	local meter = SignalMeter.new(frame, 10, 65, CARD_W - 20, card.room)
	if dense then
		sourceStrip(frame, card.lines, 137)
		return meter.set
	end
	for index = 1, rows do
		sourceRow(frame, card.lines[index], 137 + (index - 1) * 36)
	end
	return meter.set
end

-- Banners --------------------------------------------------------------------------

HudView.BANNER_H = 62

local STUDIO_TEXT: { [string]: string } = {
	free = "Free",
	walking = "Coming in",
	setup = "Low signal",
	ready = "Ready",
}
local STUDIO_COLOR: { [string]: Color3 } = {
	free = color.textMuted,
	walking = color.textMuted,
	setup = color.warn,
	ready = color.accent,
	playing = color.good,
}
-- The same on the cream key of the studio on screen.
local STUDIO_INK: { [string]: Color3 } = {
	free = color.inkMuted,
	walking = color.inkMuted,
	setup = color.badInk,
	ready = color.goodInk,
	playing = color.goodInk,
}

-- Keys side by side. The returned function shows new statuses of the same studios.
function HudView.studios(
	parent: Instance,
	list: { StudioKey },
	current: string?,
	pick: (studioId: string) -> ()
): (list: { StudioKey }) -> ()
	local gap, h = STUDIO_GAP, HudView.STUDIOS_H
	local room = HudView.studiosWidth(#list)
	local w = math.max(STUDIO_W, (room - (#list - 1) * gap) / #list)
	local whole = #list * (w + gap) - gap
	local holder: Instance = parent
	if whole > room + 1 then
		local row = Instance.new("ScrollingFrame")
		row.Name = "Row"
		row.Size = UDim2.fromOffset(px(room), px(h))
		row.BackgroundTransparency = 1
		row.BorderSizePixel = 0
		row.ScrollBarThickness = 0
		row.ScrollingDirection = Enum.ScrollingDirection.X
		row.CanvasSize = UDim2.fromOffset(px(whole), 0)
		for i, studio in list do
			if studio.id == current then -- the one on screen in the middle
				local middle = (i - 0.5) * (w + gap) - room / 2
				row.CanvasPosition = Vector2.new(px(math.clamp(middle, 0, whole - room)), 0)
			end
		end
		row.Parent = parent
		holder = row
	end
	local rows: { { status: TextLabel, bar: Frame } } = {}
	for i, studio in list do
		local on = studio.id == current
		local b, face = Theme.key(
			holder,
			studio.id,
			if on then color.face else color.panel,
			if on then color.faceLine else color.well,
			10
		)
		b.Position = UDim2.fromOffset(px((i - 1) * (w + gap)), 0)
		b.Size = UDim2.fromOffset(px(w), px(h))
		face.ClipsDescendants = true
		Theme.stroke(b, color.line)
		local name =
			Theme.textAt(face, studio.name, "name", if on then color.ink else color.text, 0, 4, w, 18)
		name.TextXAlignment = Enum.TextXAlignment.Center
		Theme.fit(name, "name", w - 8)
		local status = Theme.textAt(face, "", "small", color.textMuted, 0, 22, w, 16)
		status.TextXAlignment = Enum.TextXAlignment.Center
		local bar = Theme.box(face, "Progress", 0, h - 6, w, 3, STUDIO_COLOR.playing)
		b.Activated:Connect(function()
			Theme.pop(b)
			pick(studio.id)
		end)
		rows[i] = { status = status, bar = bar }
	end
	local function set(now: { StudioKey })
		for i, row in rows do
			local studio = now[i]
			row.status.Text = studio.timeLeft or STUDIO_TEXT[studio.status]
			row.status.TextColor3 = (if studio.id == current then STUDIO_INK else STUDIO_COLOR)[studio.status]
			row.bar.Visible = studio.progress ~= nil
			row.bar.Size = UDim2.new(math.clamp(studio.progress or 0, 0, 1), 0, 0, px(3))
		end
	end
	set(list)
	return set
end

function HudView.bannerKind(b: ClientBanner): string
	return if b.progress then "playing" elseif b.walking then "walking" elseif b.ready then "ready" else "setup"
end

-- The active client: what to do, or how far the song is. Returns a function that updates it in place
-- as long as its kind stays the same.
function HudView.clientBanner(
	parent: Instance,
	kind: string,
	w: number,
	start: () -> ()
): (b: ClientBanner) -> ()
	local frame = Theme.box(parent, "Client", 0, 0, w, HudView.BANNER_H, color.panel, 14)
	Theme.stroke(frame, color.line)
	if kind == "playing" then
		local title = Theme.textAt(frame, "", "item", color.text, 14, 7, w - 78, 20)
		local clock = Theme.textAt(frame, "", "item", color.text, w - 64, 7, 50, 20)
		clock.TextXAlignment = Enum.TextXAlignment.Right
		local bars: { Frame } = {}
		for i = 0, math.floor((w - 26) / 5) - 1 do
			local loud = math.abs(math.sin(i * 0.55) * math.cos(i * 0.21 + 0.4))
			local h = 4 + math.floor(15 * loud + 0.5) + i % 2
			table.insert(bars, Theme.box(frame, "Wave", 14 + i * 5, 42 - h / 2, 3, h, color.line, 1.5))
		end
		local done = 0
		return function(b: ClientBanner)
			title.Text = b.title
			clock.Text = b.timeLeft or ""
			local now = math.floor(math.clamp(b.progress or 0, 0, 1) * #bars + 0.5)
			if now ~= done then
				done = now
				for i, bar in bars do
					bar.BackgroundColor3 = if i <= done then color.accent else color.line
				end
			end
		end
	end
	local textW = if kind == "walking" then w - 28 else w - 142
	local title = Theme.textAt(frame, "", "item", color.text, 14, 10, textW, 20)
	local hint = Theme.textAt(frame, "", "small", color.textMuted, 14, 31, textW, 18)
	local size = title.TextSize
	local function fill(banner: ClientBanner)
		title.Text = banner.title
		title.TextSize = size
		Theme.fit(title, "item", textW)
		hint.Text = banner.hint or ""
	end
	if kind == "walking" then
		return fill -- nothing to start yet
	end
	local ready = kind == "ready"
	local b, face = Theme.key(
		frame,
		"StartSession",
		if ready then color.accent else color.raised,
		if ready then color.accentShade else color.well,
		10
	)
	b.Position = UDim2.fromOffset(px(w - 119), px(7))
	b.Size = UDim2.fromOffset(px(112), px(KEY_H))
	centered(face, "Start session", "item", if ready then color.ink else color.text)
	b.Activated:Connect(function()
		Theme.pop(b)
		start()
	end)
	return fill
end

-- The current tutorial step, with its button if it has one and there is something to `press`. Returns its
-- height.
function HudView.tutorial(parent: Instance, step: TutorialStep, w: number, press: (() -> ())?): number
	local button = if press then step.button else nil
	local keyW = if button then widthOf(button, "item") + 24 else 0
	local textW = w - 24 - (if button then keyW + 10 else 0)
	local lines = math.max(lineCount(step.text, "body", textW), step.lines or 1)
	local textH = lines * 17 + 4
	local rowH = if button then math.max(textH, KEY_H) else textH
	local h = rowH + 29
	local frame = Theme.box(parent, "Step", 0, 0, w, h, color.face, 14)
	Theme.stroke(frame, color.faceLine)
	wrap(Theme.textAt(frame, step.text, "body", color.ink, 12, 8, textW, rowH), lines)
	if button and press then
		local b, face = Theme.key(frame, "Button", color.accent, color.accentShade, 10)
		b.Position = UDim2.fromOffset(px(w - keyW - 8), px(8))
		b.Size = UDim2.fromOffset(px(keyW), px(KEY_H))
		centered(face, button, "item", color.ink)
		b.Activated:Connect(function()
			Theme.pop(b)
			press()
		end)
	end
	local each = (w - 24 - (step.total - 1) * 4) / step.total
	for i = 1, step.total do
		local tint = if i <= step.index then color.accentShade else color.faceLine
		Theme.box(frame, "Progress", 12 + (i - 1) * (each + 4), rowH + 16, each, 4, tint, 2)
	end
	return h
end

-- The next room (D36): what it costs, how far the player is, and the key to build it. Returns its
-- height.
export type Goal = {
	name: string,
	price: number,
	cash: number,
	ready: boolean,
}

function HudView.goal(parent: Instance, goal: Goal, w: number, build: () -> ()): number
	local h = if goal.ready then KEY_H + 14 else 52
	local frame = Theme.box(parent, "Goal", 0, 0, w, h, color.panel, 14)
	Theme.stroke(frame, if goal.ready then color.accent else color.line)
	Theme.textAt(frame, "Next: " .. goal.name, "item", color.text, 14, 7, w - 28, 20)
	local y = if goal.ready then 34 else 29
	if goal.ready then
		Icons.draw(frame, "check", 14, y + 1, 13, color.good)
	else
		Icons.draw(frame, "cash", 13, y - 1, 16)
	end
	local price = if goal.price > 0 then HudView.short(goal.price) else "Free"
	local value = if goal.ready then price else HudView.short(goal.cash) .. " / " .. price
	local tint = if goal.ready then color.good else color.textMuted
	Theme.textAt(frame, value, "small", tint, 32, y - 2, widthOf(value, "small"), 18)
	if goal.ready then
		local b, face = Theme.key(frame, "Upgrade", color.accent, color.accentShade, 10)
		b.Position = UDim2.fromOffset(px(w - 119), px(7))
		b.Size = UDim2.fromOffset(px(112), px(KEY_H))
		centered(face, "Build it", "item", color.ink)
		b.Activated:Connect(function()
			Theme.pop(b)
			build()
		end)
	end
	return h
end

-- Message --------------------------------------------------------------------------

-- For news that should not be missed: the whole message in this colour.
export type Paint = { face: Color3, ink: Color3 }

-- As high as its text needs. Returns a function that fills it in; `tint` is the colour of its dot.
function HudView.message(
	parent: Instance,
	w: number
): (Frame, (value: string, tint: Color3, paint: Paint?) -> ())
	local frame = Theme.box(parent, "Message", 0, 0, w, 44, color.panel, 10)
	frame.Visible = false
	frame.ZIndex = 10
	Theme.stroke(frame, color.line)
	local dot = Theme.box(frame, "Dot", 14, 18, 8, 8, color.accent, 4)
	local label = Theme.textAt(frame, "", "body", color.text, 32, 2, w - 44, 40)
	return frame,
		function(value: string, tint: Color3, paint: Paint?)
			local lines = lineCount(value, "body", w - 44)
			local h = math.max(44, lines * 17 + 10)
			frame.Size = UDim2.fromOffset(px(w), px(h))
			dot.Position = UDim2.fromOffset(px(14), px((h - 8) / 2))
			dot.BackgroundColor3 = if paint then paint.ink else tint
			frame.BackgroundColor3 = if paint then paint.face else color.panel
			label.TextColor3 = if paint then paint.ink else color.text
			label.Position = UDim2.fromOffset(px(32), px(2))
			label.Size = UDim2.fromOffset(px(w - 44), px(h - 4))
			wrap(label, lines)
			label.Text = value
		end
end

return HudView
