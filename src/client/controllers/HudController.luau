--!strict
-- The HUD (GDD 10.1, D32): keeps what it shows, lays the parts out for the screen and passes button
-- presses on. ui/HudView draws the parts. Renders state only; it never decides anything.
--
-- Everything is rebuilt from `hud` when the screen size or the kind of view changes; other updates
-- change the existing parts in place.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local ui = script.Parent.Parent:WaitForChild("ui")
local HudView = require(ui:WaitForChild("HudView") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any

local color = Theme.color
local px = Theme.px

-- Layout, in design pixels.
local MARGIN = 12
local GAP = HudView.GAP
local TOPBAR = 58 -- screen pixels, used when Roblox reports no top bar
local WALLET_H = 44
local WALLET_ROOM = 160 -- kept free for the wallet beside the banners, or more if it is wider
local BANNER_W = 300
local PHONE_HEIGHT = 500 -- screen pixels; shorter screens use the phone scale
local JUMP_ROOM = 90 -- screen pixels Roblox's jump button takes at the bottom of a phone screen
local MIN_WIDTH = 660 -- card, banner and wallet side by side
local MESSAGE_SECONDS = 4

export type MessageKind = "info" | "warn" | "error" | "success"

local MESSAGE_COLOR: { [MessageKind]: Color3 } = {
	info = color.accent,
	warn = color.warn,
	error = color.bad,
	success = color.good,
}

local HudController = {}

-- What the HUD shows, whatever is currently built.
local hud: any = {
	cash = 0,
	reputation = 0,
	waiting = 0,
	view = "Wire", -- what the view button does next
	rack = false,
	premium = false,
	premiumOwned = false,
	card = nil, -- HudView.CardState
	client = nil, -- HudView.Client
	banner = nil, -- HudView.ClientBanner
	tutorial = nil, -- HudView.TutorialStep
	picker = nil, -- HudView.PickerState while the player chooses a plot
	message = nil, -- { value, kind, untilTime } while a message is up
}

-- The built parts. Replaced as a whole by build().
local parts: any = nil

local callbacks: { [string]: (any) -> () } = {}
local signalListeners: { () -> () } = {}

local gui: ScreenGui
local panels: ScreenGui
local root: Frame
local rebuildQueued = false
local messageToken = 0

local function press(name: string, value: any)
	local callback = callbacks[name]
	if callback then
		callback(value)
	end
end

-- On a phone the thumbstick and jump button share the screen with the HUD while walking. Decided by
-- screen size, not by KeyboardEnabled: that one can change at any time while the touch controls stay.
local function isCompact(): boolean
	return UserInputService.TouchEnabled and gui.AbsoluteSize.Y < PHONE_HEIGHT and not hud.rack
end

-- Rendering ------------------------------------------------------------------------

local function renderCard()
	if not parts then
		return
	end
	local card = hud.card
	parts.cardHolder.Visible = card ~= nil
	if not card then
		return
	end
	local client = if hud.client and hud.client.studioId == card.studioId then hud.client else nil
	local words = { card.archetypeId, if client then client.name else "" }
	for _, line in card.lines do
		table.insert(words, line.defId .. ":" .. line.status)
	end
	-- Same content: only the needle moves.
	local key = table.concat(words, "|")
	local isNew = key ~= parts.cardKey
	if isNew then
		local first = parts.cardKey == nil
		parts.cardKey = key
		parts.cardHolder:ClearAllChildren()
		parts.setMeter = HudView.card(parts.cardHolder, card, client, parts.compact)
		-- Start from the last score, so the needle swings on from where it was.
		parts.setMeter(if first then card.score else parts.lastScore, card.goal, false)
	end
	parts.setMeter(card.score, card.goal, true)
	parts.lastScore = card.score
end

local function renderClientBanner()
	if not parts then
		return
	end
	local banner = hud.banner
	parts.clientHolder.Visible = banner ~= nil
	if not banner then
		parts.bannerKind = nil
		return
	end
	local kind = HudView.bannerKind(banner)
	if kind ~= parts.bannerKind then
		parts.bannerKind = kind
		parts.clientHolder:ClearAllChildren()
		parts.setBanner = HudView.clientBanner(parts.clientHolder, kind, parts.bannerW, function()
			press("Start", nil)
		end)
	end
	parts.setBanner(banner)
end

local function renderTutorial()
	if not parts then
		return
	end
	local step = hud.tutorial
	local holder = parts.tutorialHolder
	holder.Visible = step ~= nil
	holder:ClearAllChildren()
	if step then
		local h = HudView.tutorial(holder, step, parts.bannerW, function(stepId: string)
			press("Ack", stepId)
		end)
		holder.Size = UDim2.fromOffset(px(parts.bannerW), px(h))
	end
end

-- Layout ---------------------------------------------------------------------------

local function scaleFor(size: Vector2): number
	local k = if size.Y < PHONE_HEIGHT
		then math.clamp(size.Y / 390, 0.92, 1.1)
		else math.clamp(size.Y / 600, 1, 1.6)
	return math.max(0.6, math.min(k, size.X / MIN_WIDTH))
end

local function build()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	Theme.setScale(scaleFor(size))
	root:ClearAllChildren()
	local p: any = { lastScore = 0, compact = isCompact() }

	local inset = GuiService.TopbarInset.Height
	local topbar = if inset > 0 then inset else TOPBAR
	local margin, gap = px(MARGIN), px(GAP)
	-- The wallet and the banners sit in the top bar, level with Roblox's own buttons.
	local rowY = math.max(6, math.floor((topbar - px(WALLET_H)) / 2))

	p.wallet = Theme.box(root, "Wallet", 0, 0, 100, WALLET_H, color.panel)
	p.wallet.AnchorPoint = Vector2.new(1, 0)
	p.wallet.Position = UDim2.new(1, -margin, 0, rowY)
	HudView.wallet(p.wallet, hud.cash, hud.reputation)

	local keysY = math.max(topbar, rowY + px(WALLET_H)) + gap
	local below = if size.Y < PHONE_HEIGHT then JUMP_ROOM + gap else margin
	local keys: Frame
	keys, p.keys = HudView.keys(
		root,
		hud.view,
		hud.waiting,
		(size.Y - keysY - below) / Theme.scale(),
		function(name: string)
			press(name, nil)
		end
	)
	keys.AnchorPoint = Vector2.new(1, 0)
	keys.Position = UDim2.new(1, -margin, 0, keysY)

	p.cardHolder = Theme.box(root, "ClientCard", 0, 0, HudView.CARD_W, 0)
	p.cardHolder.Position = UDim2.fromOffset(margin, topbar + gap)

	-- Banners, wiring bar and messages stay as close to the screen centre as the free column between
	-- the card and the right side allows.
	local left = margin + px(HudView.CARD_W) + gap
	local function center(width: number, right: number): number
		local lowest = left + width / 2
		return math.floor(math.clamp(size.X / 2, lowest, math.max(lowest, size.X - right - width / 2)))
	end
	p.walletW = math.max(px(WALLET_ROOM), p.wallet.Size.X.Offset)
	local walletRoom = margin + p.walletW + gap
	local bannerPx = math.min(px(BANNER_W), size.X - left - walletRoom)
	p.bannerW = bannerPx / Theme.scale()
	local column = Theme.box(root, "Banners", 0, 0, p.bannerW, 0)
	column.AnchorPoint = Vector2.new(0.5, 0)
	column.Position = UDim2.fromOffset(center(bannerPx, walletRoom), rowY)
	column.AutomaticSize = Enum.AutomaticSize.Y
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, px(6))
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = column
	p.clientHolder = Theme.box(column, "ActiveClient", 0, 0, p.bannerW, HudView.BANNER_H)
	p.clientHolder.LayoutOrder = 1
	p.tutorialHolder = Theme.box(column, "Tutorial", 0, 0, p.bannerW, 0)
	p.tutorialHolder.LayoutOrder = 2

	local barX = center(px(HudView.BAR_W), margin + px(HudView.TILE_W) + gap)
	local bottom = margin
	if hud.picker then
		-- No plot yet: nothing to buy, wire or accept, only a place to choose.
		p.wallet.Visible = false
		keys.Visible = false
		local bar: Frame
		bar, p.setPicker = HudView.pickerBar(root, function(action: string)
			press("Pick", action)
		end)
		bar.AnchorPoint = Vector2.new(0.5, 1)
		bar.Position = UDim2.new(0.5, 0, 1, -margin)
		p.setPicker(hud.picker)
		bottom += bar.Size.Y.Offset + gap
	elseif not p.compact then
		local bar: Frame
		bar, p.setPremium = HudView.wiringBar(root, hud.premiumOwned, function(premium: boolean)
			press("Cable", premium)
		end, function(name: string)
			press(name, nil)
		end)
		bar.AnchorPoint = Vector2.new(0.5, 1)
		bar.Position = UDim2.new(0, barX, 1, -margin)
		p.setPremium(hud.premium)
		bottom += bar.Size.Y.Offset + gap
	end
	if size.Y < PHONE_HEIGHT then
		-- On a phone a message above the wiring bar would cover the mic and guitar ports.
		p.message, p.setMessage = HudView.message(column, p.bannerW)
		p.message.LayoutOrder = 3
	else
		p.message, p.setMessage = HudView.message(root, HudView.BAR_W)
		p.message.AnchorPoint = Vector2.new(0.5, 1)
		p.message.Position = UDim2.new(0, barX, 1, -bottom)
	end

	-- A message that is up survives the rebuild.
	local message = hud.message
	if message and os.clock() < message.untilTime then
		p.setMessage(message.value, MESSAGE_COLOR[message.kind :: MessageKind])
		p.message.Visible = true
	end

	parts = p
	renderCard()
	renderClientBanner()
	renderTutorial()
end

local function queueBuild()
	if rebuildQueued then
		return
	end
	rebuildQueued = true
	task.defer(function()
		rebuildQueued = false
		build()
	end)
end

function HudController.init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) -- it covers the wallet

	gui = Instance.new("ScreenGui")
	gui.Name = "SignalHud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets -- clear of the notch, including the top bar
	root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui

	-- Modal panels (shop, clients, placement) sit above the HUD and below the top bar.
	panels = Instance.new("ScreenGui")
	panels.Name = "HudPanels"
	panels.ResetOnSpawn = false
	panels.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	panels.DisplayOrder = 5

	gui.Parent = playerGui
	panels.Parent = playerGui
	build()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(queueBuild)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(queueBuild)
end

function HudController.start()
	-- The pictures come from the server and can arrive after the first build.
	game:GetService("ReplicatedStorage"):WaitForChild("UiModels")
	queueBuild()
end

-- Input ----------------------------------------------------------------------------

function HudController.onSuggest(callback: () -> ())
	callbacks.Suggest = callback
end

function HudController.onCablePick(callback: (premium: boolean) -> ())
	callbacks.Cable = callback
end

function HudController.onViewToggle(callback: () -> ())
	callbacks.View = callback
end

function HudController.onClients(callback: () -> ())
	callbacks.Clients = callback
end

function HudController.onShop(callback: () -> ())
	callbacks.Shop = callback
end

function HudController.onStartSession(callback: () -> ())
	callbacks.Start = callback
end

-- Buttons of the plot picker: "Previous", "Next" or "Build".
function HudController.onPick(callback: (action: string) -> ())
	callbacks.Pick = callback
end

function HudController.onTutorialAck(callback: (stepId: string) -> ())
	callbacks.Ack = callback
end

-- State ----------------------------------------------------------------------------

function HudController.setClientsCount(count: number)
	hud.waiting = count
	if parts then
		parts.keys.setWaiting(count)
	end
end

function HudController.setWallet(cash: number, reputation: number)
	if hud.cash == cash and hud.reputation == reputation then
		return
	end
	hud.cash, hud.reputation = cash, reputation
	if parts then
		HudView.wallet(parts.wallet, cash, reputation)
		Theme.pop(parts.wallet)
		if parts.wallet.Size.X.Offset > parts.walletW then
			queueBuild() -- the banners must make room
		end
	end
end

function HudController.setClientBanner(banner: any)
	hud.banner = banner
	renderClientBanner()
end

function HudController.setTutorial(step: any)
	local isNew = step ~= nil and (hud.tutorial == nil or hud.tutorial.id ~= step.id)
	hud.tutorial = step
	renderTutorial()
	if isNew and parts then
		Theme.pop(parts.tutorialHolder)
	end
end

-- Shows the plot picker instead of the shop, clients and wiring; nil brings those back.
function HudController.setPicker(picker: any)
	local changed = (hud.picker ~= nil) ~= (picker ~= nil)
	hud.picker = picker
	if changed then
		queueBuild()
	elseif parts and parts.setPicker and picker then
		parts.setPicker(picker)
	end
end

-- True while something is open that needs the mouse (CursorController).
function HudController.needsCursor(): boolean
	return hud.picker ~= nil or hud.rack or panels:FindFirstChild("Panel") ~= nil
end

-- The signal of the studio on screen (HudView.CardState).
function HudController.setCard(card: any)
	hud.card = card
	renderCard()
	for _, callback in signalListeners do
		task.spawn(callback)
	end
end

-- The accepted client (HudView.Client) or nil. Name and face go on the card of the studio it is in.
function HudController.setClient(client: any)
	hud.client = client
	renderCard()
end

-- Signal score and goal of the studio on screen; `onSignal` fires when they change.
function HudController.signal(): (number, number)
	local card = hud.card
	if card then
		return card.score, card.goal
	end
	return 0, 100
end

function HudController.onSignal(callback: () -> ())
	table.insert(signalListeners, callback)
end

function HudController.setView(label: string)
	hud.view = label
	if parts then
		parts.keys.setView(label)
	end
end

-- On a phone the thumbstick and the jump button cover the HUD. The rack view needs no walking, so
-- they are hidden there; in the walking view the wiring bar and the source list go instead.
function HudController.setRackControls(rack: boolean)
	GuiService.TouchControlsEnabled = not rack
	hud.rack = rack
	if parts and parts.compact ~= isCompact() then
		queueBuild()
	end
end

-- Where the wiring bar starts, in screen pixels from the top.
function HudController.wiringTop(): number
	return gui.AbsoluteSize.Y - px(MARGIN) - px(HudView.BAR_H)
end

-- How far right of the screen's centre the space between the card and the keys has its centre.
function HudController.freeOffset(): number
	return px((HudView.CARD_W - HudView.TILE_W) / 2)
end

function HudController.setPremium(premium: boolean)
	hud.premium = premium
	if parts and parts.setPremium then
		parts.setPremium(premium)
	end
end

function HudController.setPremiumOwned(owned: boolean)
	if hud.premiumOwned ~= owned then
		hud.premiumOwned = owned
		queueBuild() -- the lock goes away
	end
end

function HudController.showMessage(value: string, kind: MessageKind, seconds: number?)
	if not parts then
		return
	end
	messageToken += 1
	local token = messageToken
	local shownFor = seconds or MESSAGE_SECONDS
	hud.message = { value = value, kind = kind, untilTime = os.clock() + shownFor }
	parts.setMessage(value, MESSAGE_COLOR[kind])
	parts.message.Visible = true
	Theme.pop(parts.message)
	task.delay(shownFor, function()
		if messageToken == token and parts then
			parts.message.Visible = false
		end
	end)
end

-- Panels of other controllers (shop, clients, placement) ----------------------------

function HudController.gui(): ScreenGui
	return panels
end

local function panelCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local PANEL_STYLE = {
	panel = Color3.fromRGB(0x22, 0x1E, 0x24),
	cream = color.text,
	good = Color3.fromRGB(0x5C, 0xC0, 0x6A),
	bad = Color3.fromRGB(0xD9, 0x4A, 0x3A),
	mid = Color3.fromRGB(0xE8, 0xB0, 0x3A),
	corner = panelCorner,
	pop = Theme.pop,
}

function HudController.style(): any
	return PANEL_STYLE
end

return HudController
