--!strict
-- Draws the inventory (D63) from plain data: a shelf along the bottom of the screen, under the view of the room. On top
-- the tabs of its sections, below them the things, each on a tile of its own. Keeps no state and decides nothing. Sizes
-- are design pixels (ui/Theme).
local Gain = require(script.Parent:WaitForChild("Gain") :: ModuleScript) :: any
local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local ModelThumb = require(script.Parent:WaitForChild("ModelThumb") :: ModuleScript) :: any
local Pictures = require(script.Parent:WaitForChild("Pictures") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local color, px = Theme.color, Theme.px

export type Tab = { id: string, name: string, icon: string, accent: string, count: number }
export type Tile = {
	key: string,
	name: string,
	model: string?, -- UiModels name
	count: number, -- how many lie on this pile
	gain: string?, -- what it brings, in large letters (ui/Gain)
	section: string, -- id of a tab
}
export type Shelf = {
	tabs: { Tab },
	tab: string,
	tiles: { Tile },
	grouped: boolean, -- several sections on one shelf: each begins with its symbol
	empty: string, -- instead of tiles, if there are none
	placeAll: boolean?, -- the key that places all of it; false if it has nothing to do, nil without one
	sell: boolean?, -- the key to sell gear: whether a tap sells right now; nil without one
	store: boolean?, -- with nothing on it: a key to the Music Store
}
export type Calls = {
	open: (tabId: string) -> (),
	pick: (key: string) -> (),
	placeAll: () -> (),
	sell: () -> (),
	store: () -> (),
	close: () -> (),
}

local InventoryView = {}

local PAD = 6
local KEY_H = 44
local TILE_W, TILE_H = 92, 102
local PICTURE_H = 49
local GAP = 6
local MARK_W = 26 -- the symbol of a section before its tiles
local ALL_W, SELL_W, STORE_W = 100, 58, 190
InventoryView.H = 3 * PAD + KEY_H + TILE_H

local function widthOf(value: string, style: string): number
	return Theme.textWidth(value, style) / Theme.scale()
end

-- What a tab shows, from the widest to the narrowest. Names are easier to read than symbols, so those go first.
type TabLook = { icon: boolean, name: boolean, count: boolean }
local FULL: TabLook = { icon = true, name = true, count = true }
local LOOKS: { TabLook } = {
	FULL,
	{ icon = false, name = true, count = true },
	{ icon = false, name = true, count = false },
}
local SYMBOL: TabLook = { icon = true, name = false, count = true } -- the open one keeps its name then

local ICON, TAB_PAD, BETWEEN = 20, 9, 5

-- How wide it is, and how much of that is only there for the thumb.
local function tabWidth(tab: Tab, look: TabLook): (number, number)
	local w = 2 * TAB_PAD - BETWEEN
	w += if look.icon then ICON + BETWEEN else 0
	w += if look.name then widthOf(tab.name, "small") * 1.06 + BETWEEN else 0
	w += if look.count and tab.count > 0 then widthOf(tostring(tab.count), "small") + BETWEEN else 0
	return math.max(KEY_H, w), math.max(0, KEY_H - w)
end

local function drawTab(
	parent: Instance,
	tab: Tab,
	on: boolean,
	x: number,
	look: TabLook,
	open: () -> ()
): number
	local w, spare = tabWidth(tab, look)
	local b = Instance.new("TextButton")
	b.Name = tab.id
	b.Text = ""
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.BackgroundColor3 = if on then color.face else color.well
	b.Position = UDim2.fromOffset(px(x), 0)
	b.Size = UDim2.fromOffset(px(w), px(KEY_H))
	Theme.corner(b, 8)
	b.Parent = parent
	local tint = if on then color.ink elseif tab.count > 0 then color.text else color.textMuted
	local at = TAB_PAD + spare / 2
	if look.icon then
		Icons.draw(b, tab.icon, at, (KEY_H - ICON) / 2, ICON, tint, b.BackgroundColor3)
		at += ICON + BETWEEN
	end
	if look.name then
		local nameW = widthOf(tab.name, "small") * 1.06
		local label = Theme.textAt(b, tab.name, "small", tint, at, 0, nameW + 3, KEY_H)
		label.FontFace = Theme.font.bold
		at += nameW + BETWEEN
	end
	if look.count and tab.count > 0 then
		local muted = if on then color.inkMuted else color.textMuted
		local value = tostring(tab.count)
		Theme.textAt(b, value, "small", muted, at, 0, widthOf(value, "small") + 2, KEY_H)
	end
	if on then
		Theme.box(b, "Accent", 8, KEY_H - 5, w - 16, 3, Color3.fromHex(tab.accent), 1.5)
	end
	b.Activated:Connect(open)
	return w
end

local function sideways(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number
): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.Position = UDim2.fromOffset(px(x), px(y))
	list.Size = UDim2.fromOffset(px(w), px(h))
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarImageColor3 = color.line
	list.ScrollingDirection = Enum.ScrollingDirection.X
	list.Parent = parent
	return list
end

-- The tabs, as much of them as fits. Can be pushed to the side where even the symbols do not.
local function drawTabs(parent: Instance, shelf: Shelf, room: number, open: (tabId: string) -> ())
	local look = SYMBOL
	for _, one in LOOKS do
		local all = -4
		for _, tab in shelf.tabs do
			all += (tabWidth(tab, one)) + 4
		end
		if all <= room then
			look = one
			break
		end
	end
	local list = sideways(parent, "Tabs", PAD, PAD, room, KEY_H)
	list.ScrollBarThickness = 0
	local x, open0, open1 = 0, 0, 0
	for _, tab in shelf.tabs do
		local on = tab.id == shelf.tab
		local w = drawTab(list, tab, on, x, if on and look == SYMBOL then FULL else look, function()
			open(tab.id)
		end)
		if on then
			open0, open1 = x, x + w
		end
		x += w + 4
	end
	x -= 4
	list.CanvasSize = UDim2.fromOffset(px(x), 0)
	if x > room then -- the open one in the middle
		list.CanvasPosition = Vector2.new(px(math.clamp((open0 + open1 - room) / 2, 0, x - room)), 0)
	end
end

-- One pile: a picture, its name, how many, and what it brings. Returns what draws the picture.
local function drawTile(parent: Instance, tile: Tile, x: number, pick: () -> (), kept: any): () -> ()
	local b, face = Theme.key(parent, tile.key, color.raised, color.well, 10)
	b.Position = UDim2.fromOffset(px(x), 0)
	b.Size = UDim2.fromOffset(px(TILE_W), px(TILE_H - 8))
	local function centred(value: string, style: string, y: number, h: number): TextLabel
		local label = Theme.textAt(face, value, style, color.text, 3, y, TILE_W - 6, h)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.FontFace = Theme.font.bold
		return label
	end
	if tile.gain then
		Theme.fit(centred(tile.name, "small", PICTURE_H + 2, 15), "small", TILE_W - 8)
		local w = math.min(TILE_W - 6, Gain.width(tile.gain, "small"))
		Gain.plate(face, tile.gain, (TILE_W - w) / 2, PICTURE_H + 19, "small", w)
	else
		local label = Theme.paragraph(face, tile.name, "small", color.text, 3, PICTURE_H + 3, TILE_W - 6, 34)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.FontFace = Theme.font.bold
	end
	if tile.count > 1 then
		local value = "x" .. tile.count
		local w = widthOf(value, "item") + 10
		local plate = Theme.box(face, "Count", TILE_W - w - 5, 5, w, 20, color.accent, 10)
		plate.ZIndex = 4
		local label = Theme.textAt(plate, value, "item", color.ink, 0, 0, w, 20)
		label.TextXAlignment = Enum.TextXAlignment.Center
	end
	b.Activated:Connect(function()
		Theme.pop(b)
		pick()
	end)
	return function()
		local box = Theme.box(face, "PictureBox", 3, 3, TILE_W - 6, PICTURE_H - 3, color.face, 8)
		Pictures.put(kept, tile.model or "none", box, function()
			return ModelThumb.new(box, tile.model)
		end)
	end
end

local function drawTiles(parent: Instance, shelf: Shelf, w: number, pick: (key: string) -> (), kept: any)
	local y = 2 * PAD + KEY_H
	if #shelf.tiles == 0 then
		local high = if shelf.store then 40 else TILE_H - 8
		local label = Theme.textAt(parent, shelf.empty, "body", color.textMuted, 20, y, w - 40, high)
		label.Name = "Empty"
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Center
		return
	end
	local list = sideways(parent, "Tiles", PAD, y, w - 2 * PAD, TILE_H)
	list.ScrollBarThickness = px(5)
	local sections: { [string]: Tab } = {}
	for _, tab in shelf.tabs do
		sections[tab.id] = tab
	end
	local x, before = 0, nil :: string?
	local at: { number }, draw: { () -> () } = {}, {}
	for i, tile in shelf.tiles do
		local tab = sections[tile.section]
		if shelf.grouped and tile.section ~= before and tab then
			x += if i > 1 then 4 else 0
			local mark = Theme.box(list, "Mark_" .. tab.id, x, 0, MARK_W, TILE_H - 8)
			Icons.draw(mark, tab.icon, 2, 6, 20, color.text, color.panel)
			Theme.box(mark, "Line", 10.5, 33, 3, TILE_H - 47, Color3.fromHex(tab.accent), 1.5)
			x += MARK_W + 2
		end
		before = tile.section
		at[i] = x
		draw[i] = drawTile(list, tile, x, function()
			pick(tile.key)
		end, kept)
		x += TILE_W + GAP
	end
	list.CanvasSize = UDim2.fromOffset(px(x - GAP), 0)
	-- The models are the expensive part: only what is on the screen, or about to be, has its picture.
	local function look()
		local left = list.CanvasPosition.X / Theme.scale()
		for i, tile in shelf.tiles do
			local near = at[i] < left + 1.5 * w and at[i] + TILE_W > left - w / 2
			local face = (list:FindFirstChild(tile.key) :: Instance):FindFirstChild("Face") :: Instance
			local shown = face:FindFirstChild("PictureBox")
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

-- The whole shelf, `w` wide and InventoryView.H high. `old`: the one it takes the place of; its pictures move over.
function InventoryView.draw(parent: Instance, shelf: Shelf, w: number, calls: Calls, old: Frame?): Frame
	local frame = Theme.box(if old then parent else nil, "Shelf", 0, 0, w, InventoryView.H, color.panel, 14)
	frame.Active = true -- what lies behind it takes no taps through it
	Theme.stroke(frame, color.line)
	local right = w - PAD - KEY_H
	local close, closeFace = Theme.key(frame, "Close", color.raised, color.well, 8)
	close.Position = UDim2.fromOffset(px(right), px(PAD))
	close.Size = UDim2.fromOffset(px(KEY_H), px(KEY_H))
	Icons.draw(closeFace, "close", 13, 11, 18, color.text, color.raised)
	close.Activated:Connect(calls.close)
	if shelf.placeAll ~= nil then
		local on = shelf.placeAll
		right -= ALL_W + PAD
		local all, face = Theme.key(
			frame,
			"PlaceAll",
			if on then color.accent else color.well,
			if on then color.accentShade else color.well,
			8
		)
		all.Position = UDim2.fromOffset(px(right), px(PAD))
		all.Size = UDim2.fromOffset(px(ALL_W), px(KEY_H))
		local label = Theme.textAt(
			face,
			"Place all",
			"item",
			if on then color.ink else color.textMuted,
			0,
			0,
			ALL_W,
			KEY_H - 3
		)
		label.TextXAlignment = Enum.TextXAlignment.Center
		if on then
			all.Activated:Connect(function()
				Theme.pop(all)
				calls.placeAll()
			end)
		else
			all.Interactable = false
		end
	end
	if shelf.sell ~= nil then
		local on = shelf.sell
		right -= SELL_W + PAD
		local sell, face = Theme.key(
			frame,
			"Sell",
			if on then color.accent else color.raised,
			if on then color.accentShade else color.well,
			8
		)
		sell.Position = UDim2.fromOffset(px(right), px(PAD))
		sell.Size = UDim2.fromOffset(px(SELL_W), px(KEY_H))
		local tint = if on then color.ink else color.text
		local label = Theme.textAt(face, if on then "Done" else "Sell", "item", tint, 0, 0, SELL_W, KEY_H - 3)
		label.TextXAlignment = Enum.TextXAlignment.Center
		sell.Activated:Connect(function()
			Theme.pop(sell)
			calls.sell()
		end)
	end
	drawTabs(frame, shelf, right - 2 * PAD, calls.open)
	drawTiles(frame, shelf, w, calls.pick, Pictures.of(old))
	if shelf.store and #shelf.tiles == 0 then
		local go, face = Theme.key(frame, "GoStore", color.accent, color.accentShade, 8)
		go.Position = UDim2.fromOffset(px((w - STORE_W) / 2), px(2 * PAD + KEY_H + 44))
		go.Size = UDim2.fromOffset(px(STORE_W), px(KEY_H))
		local label = Theme.textAt(face, "Go to the Music Store", "item", color.ink, 0, 0, STORE_W, KEY_H - 3)
		label.TextXAlignment = Enum.TextXAlignment.Center
		go.Activated:Connect(function()
			Theme.pop(go)
			calls.store()
		end)
	end
	frame.Parent = parent
	return frame
end

return InventoryView
