--!strict
-- Draws the parts of the HUD (D32) from plain data: wallet, picture keys on both sides, wiring bar,
-- banners. It keeps no game state and decides nothing; HudController owns the data and the layout.
-- Design: Figma page "HUD game (UI)". Sizes are design pixels, see Theme.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any

local color = Theme.color
local px = Theme.px

local HudView = {}

-- Keys are 48 high: still >= 44 px (GDD 3.5) at the smallest phone scale.
HudView.TILE_W = 84
HudView.TILE_H = 75
HudView.KEY_H = 48
HudView.BAR_W = 356
HudView.BAR_H = HudView.KEY_H + 12
HudView.GAP = 8
local TILE_W, TILE_H, KEY_H, BAR_W, GAP =
	HudView.TILE_W, HudView.TILE_H, HudView.KEY_H, HudView.BAR_W, HudView.GAP

local TILE_MIN_H = 60

-- The studios of the player as a row of keys above the left column (M2 K2).
HudView.STUDIOS_H = 48
local STUDIO_W, STUDIO_GAP = 67, 3
local STUDIOS_LEAST_W = 243 -- of a row that is longer; it can be pushed to the side, and half a key shows that

-- `room`: how wide it may be where there is more space than that.
function HudView.studiosWidth(count: number, room: number?): number
	local most = math.max(STUDIOS_LEAST_W, room or 0)
	return math.min(count * (STUDIO_W + STUDIO_GAP) - STUDIO_GAP, most)
end

-- empty: nobody can play there, it lacks gear.
export type StudioStatus = "free" | "empty" | "walking" | "setup" | "ready" | "playing"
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
	here: boolean?, -- about the client in the studio on the screen
	offer: boolean?, -- about somebody who could come in
	away: boolean?, -- about a client in another studio who needs cables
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
	Icons.draw(frame, "cash", x - 5, 8, 28)
	x += 26
	number(HudView.short(cash))
	x += 8
	Theme.box(frame, "Divider", x, 11, 1, 22, color.line)
	x += 9
	Icons.draw(frame, "reputation", x - 5, 8, 28)
	x += 26
	number(HudView.short(reputation))
	frame.Size = UDim2.fromOffset(px(x + 14), px(44))
end

-- How wide `wallet` makes itself, in screen pixels.
function HudView.walletWidth(cash: number, reputation: number): number
	local numbers = widthOf(HudView.short(cash), "number") + widthOf(HudView.short(reputation), "number")
	return px(14 + 26 + 8 + 9 + 26 + 14 + numbers)
end

-- Right column: Clients, Teleport, Inventory, view, and beside that the roofs; in the store only the first two ----

export type KeysState = {
	view: string,
	waiting: number,
	gear: number,
	inStore: boolean,
	hot: boolean, -- the next step is somewhere else (tutorial)
	roof: boolean?, -- the studios show their roofs; nil: no key for it
}
export type Keys = {
	setWaiting: (number) -> (),
	setGear: (number) -> (),
	setView: (string) -> (),
	setHot: (boolean) -> (),
	setRoof: (boolean?) -> (),
}

-- A key with its sticker: above the name, or beside it when there is little height.
local function tile(
	parent: Instance,
	name: string,
	text: string,
	y: number,
	h: number,
	icon: string,
	press: (string) -> ()
): TextButton
	local b, face = Theme.key(parent, name, color.panel, color.well, 14)
	b.Position = UDim2.fromOffset(0, px(y))
	b.Size = UDim2.fromOffset(px(TILE_W), px(h))
	Theme.stroke(b, color.line)
	if h >= TILE_MIN_H then
		local size = h - 29
		Icons.draw(face, icon, (TILE_W - size) / 2, 3, size)
		local label = Theme.textAt(face, text, "item", color.text, 0, h - 26, TILE_W, 21)
		label.TextXAlignment = Enum.TextXAlignment.Center
		Theme.fit(label, "item", TILE_W - 6)
	else
		local side = math.min(h - 14, 31)
		Icons.draw(face, icon, 3, (h - 3 - side) / 2, side)
		local label = Theme.textAt(face, text, "small", color.text, side + 7, 0, TILE_W - side - 9, h - 3)
		label.TextWrapped = true
		label.LineHeight = 0.8
		label.FontFace = Theme.font.bold
		Theme.fit(label, "small", TILE_W - side - 9)
	end
	b.Activated:Connect(function()
		Theme.pop(b)
		press(name)
	end)
	return b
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

-- Left column: Shop, Quests, Build, and the tools of an admin, in the style of the right one. Those that are not there
-- leave no gap.
local LEFT = {
	{ name = "Shop", text = "Robux", icon = "shop" }, -- not the Music Store (audit C4)
	{ name = "Quests", text = "Quests", icon = "quest" },
	{ name = "Studios", text = "Build", icon = "build" },
	{ name = "Admin", text = "Admin", icon = "admin" },
}
export type LeftKeys = {
	setQuests: (number) -> (), -- how many wait to be claimed
	show: (which: { [string]: boolean }) -> (),
}

-- `count`: how many there can be at once; `room`: the height for them.
function HudView.leftKeys(
	parent: Instance,
	count: number,
	room: number,
	press: (string) -> ()
): (Frame, LeftKeys)
	local h = math.min(TILE_H, math.floor((room - (count - 1) * GAP) / count))
	if h < TILE_MIN_H then
		h = math.clamp(h, 44, KEY_H)
	end
	local column = Theme.box(parent, "LeftKeys", 0, 0, TILE_W, count * (h + GAP) - GAP)
	local keys: { [string]: TextButton } = {}
	for _, key in LEFT do
		keys[key.name] = tile(column, key.name, key.text, 0, h, key.icon, press)
	end
	return column,
		{
			setQuests = badge(keys.Quests),
			show = function(which: { [string]: boolean })
				local y = 0
				for _, key in LEFT do
					local b = keys[key.name]
					b.Visible = which[key.name] == true
					if b.Visible then
						b.Position = UDim2.fromOffset(0, px(y))
						y += h + GAP
					end
				end
				column.Visible = y > 0
			end,
		}
end

-- The small key beside the left column: what one hears (sound/Songs.Mode). A tap goes on to the next.
HudView.SOUND_KEY = KEY_H
local SOUND_ICON = { all = "sound_on", effects = "music_off", none = "sound_off" }
function HudView.soundKey(parent: Instance, press: () -> ()): (TextButton, (mode: string) -> ())
	local size = HudView.SOUND_KEY
	local b, face = Theme.key(parent, "Sound", color.panel, color.well, 12)
	b.Size = UDim2.fromOffset(px(size), px(size))
	Theme.stroke(b, color.line)
	local looks: { [string]: Frame } = {}
	for mode, icon in SOUND_ICON do
		local tint = if mode == "all" then color.accent else color.textMuted
		looks[mode] = Icons.draw(face, icon, (size - 26) / 2, (size - 3 - 26) / 2, 26, tint, color.panel)
	end
	b.Activated:Connect(function()
		Theme.pop(b)
		press()
	end)
	return b, function(mode: string)
		for name, icon in looks do
			icon.Visible = name == mode
		end
	end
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
	local clients = tile(keys, "Clients", "Clients", 0, tileH, "clients", press)
	local travel = tile(keys, "Travel", "Teleport", step, tileH, "city", press)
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
		setRoof = function() end,
	}
	if state.inStore then
		return keys, result
	end

	local gearKey = tile(keys, "Gear", "Inventory", 2 * step, tileH, "gear", press)
	result.setGear = badge(gearKey)
	result.setGear(state.gear)
	local b, face = Theme.key(keys, "View", color.panel, color.well, 14)
	b.Position = UDim2.fromOffset(0, px(3 * step))
	b.Size = UDim2.fromOffset(px(TILE_W), px(keyH))
	Theme.stroke(b, color.line)
	local pictures: { [string]: Frame } = {}
	for name, icon in { Wire = "wire", Walk = "walk" } do
		pictures[name] = Icons.draw(face, icon, 5, (keyH - 35) / 2, 32)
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

	-- The other key that changes what one sees of a room.
	local roofKey, roofFace = Theme.key(keys, "Roof", color.panel, color.well, 14)
	roofKey.Position = UDim2.fromOffset(-px(TILE_W + GAP), px(3 * step))
	roofKey.Size = UDim2.fromOffset(px(TILE_W), px(keyH))
	Theme.stroke(roofKey, color.line)
	local looks: { [boolean]: Frame } = {}
	for on, icon in { [true] = "roof", [false] = "roof_off" } do
		looks[on] = Icons.draw(
			roofFace,
			icon,
			8,
			(keyH - 25) / 2,
			22,
			if on then color.accent else color.textMuted,
			color.panel
		)
	end
	local roofLabel = Theme.textAt(roofFace, "", "small", color.text, 34, 0, TILE_W - 38, keyH - 3)
	roofLabel.FontFace = Theme.font.bold
	local labelSize = roofLabel.TextSize
	roofKey.Activated:Connect(function()
		Theme.pop(roofKey)
		press("Roof")
	end)
	result.setRoof = function(on: boolean?)
		roofKey.Visible = on ~= nil
		for shows, icon in looks do
			icon.Visible = shows == on
		end
		roofLabel.Text = if on then "Roof on" else "Roof off"
		roofLabel.TextSize = labelSize
		Theme.fit(roofLabel, "small", TILE_W - 39)
	end
	result.setRoof(state.roof)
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
	Icons.draw(bar, "wire", 5, 11, 36)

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
	Icons.draw(face, "suggest", 6, 4, 34)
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
		if main then
			centered(face, text, "item", color.ink)
		else
			Icons.draw(face, text, (w - 22) / 2, (KEY_H - 25) / 2, 22, color.text, color.raised)
		end
		b.Activated:Connect(function()
			Theme.pop(b)
			press(name)
		end)
		return b
	end
	key("Previous", "arrow_left", 6, 48, false)
	local label = Theme.textAt(bar, "", "item", color.text, 58, 6, 122, KEY_H)
	label.TextXAlignment = Enum.TextXAlignment.Center
	key("Next", "arrow_right", 184, 48, false)
	local build = key("Build", "Build here", 240, BAR_W - 246, true)
	return bar, function(state: PickerState)
		label.Text = state.label
		build.Visible = state.free
	end
end

-- Placing an item (D36): turn it, put it down or leave it -------------------------------

export type PlacerState = { label: string, ok: boolean }

-- Actions: "TurnStart" and "TurnStop" (it keeps turning while held), "Cancel", "Place". `byClick`: with a mouse, where
-- the thing in the hand follows the pointer. It would leave its place on the way to a key, so there is no key to put
-- it down: a click does.
function HudView.placerBar(
	parent: Instance,
	byClick: boolean,
	press: (action: string) -> ()
): (Frame, (PlacerState) -> ())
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
	local cancelX = if byClick then BAR_W - 74 else 198
	local label = Theme.textAt(bar, "", "small", color.text, 86, 6, cancelX - 92, KEY_H)
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	local cancel, cancelFace = key("Cancel", cancelX, 68, false)
	centered(cancelFace, "Cancel", "item", color.text)
	cancel.Activated:Connect(function()
		press("Cancel")
	end)
	if byClick then
		return bar,
			function(state: PlacerState)
				label.Text = if state.ok then state.label .. "\nClick to put it here" else state.label
				label.TextColor3 = if state.ok then color.text else color.bad
			end
	end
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

-- Banners --------------------------------------------------------------------------

HudView.BANNER_H = 62

local STUDIO_TEXT: { [string]: string } = {
	free = "Free",
	empty = "Needs gear",
	walking = "Coming in",
	setup = "Low signal",
	ready = "Ready",
}
local STUDIO_COLOR: { [string]: Color3 } = {
	free = color.textMuted,
	empty = color.warn,
	walking = color.textMuted,
	setup = color.warn,
	ready = color.accent,
	playing = color.good,
}
-- The same on the cream key of the studio on screen.
local STUDIO_INK: { [string]: Color3 } = {
	free = color.inkMuted,
	empty = color.badInk,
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
	pick: (studioId: string) -> (),
	width: number?
): (list: { StudioKey }) -> ()
	local gap, h = STUDIO_GAP, HudView.STUDIOS_H
	local room = width or HudView.studiosWidth(#list)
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
	return if b.progress
		then "playing"
		elseif b.offer then "offer"
		elseif b.away then "away"
		elseif b.ready then "ready"
		elseif b.walking then "walking"
		else "setup"
end

-- The active client: what to do, or how far the song is; or the next one who could come in, or one in another studio.
-- Returns a function that updates it in place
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
	local size, small = title.TextSize, hint.TextSize
	local function fill(banner: ClientBanner)
		title.Text = banner.title
		title.TextSize = size
		Theme.fit(title, "item", textW)
		hint.Text = banner.hint or ""
		hint.TextSize = small
		Theme.fit(hint, "small", textW)
	end
	if kind == "walking" then
		return fill -- nothing to start yet
	end
	local ready = kind ~= "setup"
	local b, face = Theme.key(
		frame,
		"StartSession",
		if ready then color.accent else color.raised,
		if ready then color.accentShade else color.well,
		10
	)
	b.Position = UDim2.fromOffset(px(w - 119), px(7))
	b.Size = UDim2.fromOffset(px(112), px(KEY_H))
	local words = if kind == "offer" then "Accept" elseif kind == "away" then "Go there" else "Start session"
	centered(face, words, "item", if ready then color.ink else color.text)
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

-- What to do next: a new room (D36), with what it costs and how far the player is, or an empty one to fill. Returns its
-- height.
export type Goal = {
	name: string,
	price: number,
	cash: number,
	ready: boolean,
}
-- `key`: what is on its key. `good`: the player has all it takes. `keyInStore`: it is shown in the Music Store too, with
-- this on its key.
export type Task = { title: string, value: string, good: boolean, key: string?, keyInStore: string? }

-- What the box says about the next room.
local function taskOf(goal: Goal): Task
	local price = if goal.price > 0 then HudView.short(goal.price) else "Free"
	return {
		title = "Next: " .. goal.name,
		value = if goal.ready then price else HudView.short(goal.cash) .. " / " .. price,
		good = goal.ready,
		key = if goal.ready then "Build it" else nil,
	}
end

function HudView.goal(parent: Instance, goal: Goal | Task, w: number, build: () -> ()): number
	local task_: Task = if (goal :: any).title then goal :: any else taskOf(goal :: any)
	local h = if task_.key then KEY_H + 14 else 52
	local frame = Theme.box(parent, "Goal", 0, 0, w, h, color.panel, 14)
	Theme.stroke(frame, if task_.key then color.accent else color.line)
	local textW = w - 28 - (if task_.key then 112 else 0)
	Theme.fit(Theme.textAt(frame, task_.title, "item", color.text, 14, 7, textW, 20), "item", textW)
	local y = if task_.key then 34 else 29
	if task_.good then
		Icons.draw(frame, "check", 14, y + 1, 13, color.good)
	else
		Icons.draw(frame, "cash", 13, y - 1, 16)
	end
	local tint = if task_.good then color.good else color.textMuted
	Theme.fit(Theme.textAt(frame, task_.value, "small", tint, 32, y - 2, textW - 18, 18), "small", textW - 18)
	if task_.key then
		local b, face = Theme.key(frame, "Upgrade", color.accent, color.accentShade, 10)
		b.Position = UDim2.fromOffset(px(w - 119), px(7))
		b.Size = UDim2.fromOffset(px(112), px(KEY_H))
		centered(face, task_.key, "item", color.ink)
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

-- As high as its text needs. Returns a function that fills it in; `tint` is the colour of its symbol.
function HudView.message(
	parent: Instance,
	w: number
): (Frame, (value: string, tint: Color3, paint: Paint?, icon: string) -> ())
	local frame = Theme.box(parent, "Message", 0, 0, w, 44, color.panel, 10)
	frame.Visible = false
	frame.ZIndex = 10
	Theme.stroke(frame, color.line)
	local mark: Frame? = nil
	local label = Theme.textAt(frame, "", "body", color.text, 38, 2, w - 50, 40)
	return frame,
		function(value: string, tint: Color3, paint: Paint?, icon: string)
			local lines = lineCount(value, "body", w - 50)
			local h = math.max(44, lines * 17 + 10)
			frame.Size = UDim2.fromOffset(px(w), px(h))
			if mark then
				mark:Destroy()
			end
			local ground = if paint then paint.face else color.panel
			mark = Icons.draw(frame, icon, 10, (h - 20) / 2, 20, if paint then paint.ink else tint, ground)
			frame.BackgroundColor3 = if paint then paint.face else color.panel
			label.TextColor3 = if paint then paint.ink else color.text
			label.Position = UDim2.fromOffset(px(38), px(2))
			label.Size = UDim2.fromOffset(px(w - 50), px(h - 4))
			wrap(label, lines)
			label.Text = value
		end
end

return HudView
