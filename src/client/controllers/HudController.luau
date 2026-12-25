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
local Taps = require(ui:WaitForChild("Taps") :: ModuleScript) :: any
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
local HINT_TIMES = 2
local PHONE_HEIGHT = 500 -- screen pixels; shorter screens use the phone scale
local KEYS_ROOM = 104 -- kept free on the right for the keys beside an open section of the store
local SECTION_W = 440 -- the narrowest an open section may get before the keys make way for it
local COUNT_SECONDS = 0.7 -- the wallet counts up or down to what is in it now
local JUMP_ROOM = 90 -- screen pixels Roblox's jump button takes at the bottom of a phone screen
local MIN_WIDTH = 660 -- card, banner and wallet side by side
local MESSAGE_SECONDS = 4
local MAX_BANNERS = 0.4 -- of the screen height; the close-up keeps at least the rest

export type MessageKind = "info" | "warn" | "error" | "success"

local MESSAGE_ICON: { [MessageKind]: string } = { info = "info", success = "check", error = "alert" }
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
	gear = 0, -- items not placed yet
	view = "Wire", -- what the view button does next
	rack = false,
	inStore = false, -- in the Music Store: no studio tools
	storeHot = false, -- its key is the next step
	storePanel = false, -- a section of the store is open
	keysCovered = false, -- and it needs the width of the keys
	premium = false,
	premiumOwned = false,
	card = nil, -- HudView.CardState
	clients = {}, -- HudView.Client by studio
	studios = {}, -- HudView.StudioKey, in the order of the plot
	banner = nil, -- HudView.ClientBanner
	tutorial = nil, -- HudView.TutorialStep
	goal = nil, -- HudView.Goal, shown once the tutorial is over
	quests = nil, -- how many can be claimed; nil before there are any
	shop = false, -- there is something to buy for Robux
	admin = false, -- the admin tools are there (AdminController)
	picker = nil, -- HudView.PickerState while the player chooses a plot
	placing = nil, -- HudView.PlacerState while the player places an item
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
local countToken = 0
local messageToken = 0
local hinted: { [string]: number } = {} -- how often each hint was shown

local placers: { (action: string) -> () } = {} -- whoever has something in the player's hand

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

-- True while a message hides the tutorial below it (small screens): not one with a button.
local function messageCovers(): boolean
	local step = hud.tutorial
	return parts.messageCovers == true and parts.message.Visible and not (step and step.button)
end

-- Rendering ------------------------------------------------------------------------

local function renderCard()
	if not parts then
		return
	end
	local card = hud.card
	parts.cardHolder.Visible = card ~= nil and hud.placing == nil and not hud.inStore
	if not card then
		return
	end
	local client = hud.clients[card.studioId]
	local words =
		{ card.archetypeId, if client then client.name else "", card.styleName or "", tostring(card.room) }
	for _, line in card.lines do
		table.insert(words, line.defId .. ":" .. line.status .. line.live)
	end
	-- Same content: only the needle moves.
	local key = table.concat(words, "|")
	local isNew = key ~= parts.cardKey
	if isNew then
		local first = parts.cardKey == nil
		parts.cardKey = key
		parts.cardHolder:ClearAllChildren()
		parts.setMeter = HudView.card(parts.cardHolder, card, client, parts.compact, parts.cardRoom)
		-- Start from the last score, so the needle swings on from where it was.
		parts.setMeter(if first then card.score else parts.lastScore, card.goal, false)
	end
	parts.setMeter(card.score, card.goal, true)
	parts.lastScore = card.score
end

-- The keys of the studios, once there is a choice.
local function renderStudios()
	if not parts then
		return
	end
	local list, current = hud.studios, hud.card and hud.card.studioId
	parts.studioHolder.Visible = #list > 1 and hud.placing == nil and not hud.inStore
	if #list < 2 then
		return
	end
	local key = tostring(current)
	for _, studio in list do
		key ..= "|" .. studio.id
	end
	if key ~= parts.studioKey then
		parts.studioKey = key
		parts.studioHolder:ClearAllChildren()
		parts.setStudios = HudView.studios(parts.studioHolder, list, current, function(studioId: string)
			press("Studio", studioId)
		end)
	else
		parts.setStudios(list)
	end
end

-- The keys beside the column. Not in the close-up, where the space is needed for the ports.
local function renderQuests()
	if not parts then
		return
	end
	local free = not (hud.rack or hud.inStore or hud.picker or hud.placing)
	parts.buildKey.Visible = free
	parts.questKey.Visible = hud.quests ~= nil and free
	parts.shopKey.Visible = hud.shop and free
	parts.adminKey.Visible = hud.admin and not (hud.rack or hud.placing or hud.storePanel)
	parts.setQuests(hud.quests or 0)
end

local function renderClientBanner()
	if not parts then
		return
	end
	local banner = hud.banner
	parts.clientHolder.Visible = banner ~= nil and hud.placing == nil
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
	local step, goal = hud.tutorial, hud.goal
	local holder = parts.tutorialHolder
	local showGoal = step == nil and goal ~= nil and hud.picker == nil and not hud.inStore
	parts.hasTutorial = (step ~= nil or showGoal) and hud.placing == nil
	holder.Visible = parts.hasTutorial and not messageCovers()
	holder:ClearAllChildren()
	if showGoal then
		local h = HudView.goal(holder, goal, parts.bannerW, function()
			press("Upgrade", nil)
		end)
		holder.Size = UDim2.fromOffset(px(parts.bannerW), px(h))
	elseif step then
		-- In the store the way back comes first.
		local h = HudView.tutorial(
			holder,
			step,
			parts.bannerW,
			if hud.inStore
				then nil
				else function()
					press("SetUp", nil)
				end
		)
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

-- The column a section of the store may use on a phone, in design pixels from the left and right edge:
-- right of Roblox's own buttons, and left of the keys unless the screen is too narrow for both.
function HudController.sectionRoom(): (number, number)
	local left = math.max(8, GuiService.TopbarInset.Min.X / Theme.scale() + 6)
	local tight = gui.AbsoluteSize.X / Theme.scale() - left - KEYS_ROOM < SECTION_W
	return left, if tight then 8 else KEYS_ROOM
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
		{
			view = hud.view,
			waiting = hud.waiting,
			gear = hud.gear,
			inStore = hud.inStore,
			hot = hud.storeHot,
		},
		(size.Y - keysY - below) / Theme.scale(),
		function(name: string)
			press(name, nil)
		end
	)
	keys.AnchorPoint = Vector2.new(1, 0)
	keys.Position = UDim2.new(1, -margin, 0, keysY)
	local beside = -margin - px(HudView.TILE_W) - gap
	p.buildKey = HudView.buildKey(root, function()
		press("BuildStudio", nil)
	end)
	p.buildKey.AnchorPoint = Vector2.new(1, 0)
	p.buildKey.Position = UDim2.new(1, beside, 0, keysY)
	p.questKey, p.setQuests = HudView.questKey(root, function()
		press("Quests", nil)
	end)
	p.questKey.AnchorPoint = Vector2.new(1, 0)
	p.questKey.Position = UDim2.new(1, beside, 0, keysY + px(HudView.BUILD_H) + gap)
	p.shopKey = HudView.shopKey(root, function()
		press("Shop", nil)
	end)
	p.shopKey.AnchorPoint = Vector2.new(1, 0)
	p.shopKey.Position = p.questKey.Position + UDim2.fromOffset(0, px(HudView.KEY_H) + gap)
	p.adminKey = HudView.adminKey(root, function()
		press("Admin", nil)
	end)
	p.adminKey.AnchorPoint = Vector2.new(1, 0)
	p.adminKey.Position = p.questKey.Position + UDim2.fromOffset(0, 2 * (px(HudView.KEY_H) + gap))

	local cardY = topbar + gap
	local studiosW = HudView.studiosWidth(#hud.studios)
	p.studioHolder = Theme.box(root, "StudioKeys", 0, 0, studiosW, HudView.STUDIOS_H)
	p.studiosW = studiosW
	p.studioHolder.Position = UDim2.fromOffset(margin, cardY)
	p.hasStudios = #hud.studios > 1
	if p.hasStudios then
		cardY += px(HudView.STUDIOS_H) + gap
	end
	p.cardHolder = Theme.box(root, "ClientCard", 0, 0, HudView.CARD_W, 0)
	p.cardHolder.Position = UDim2.fromOffset(margin, cardY)
	p.cardRoom = (size.Y - cardY - margin) / Theme.scale()

	-- Banners, wiring bar and messages stay as close to the screen centre as the free column between
	-- the card and the right side allows.
	local left = margin + px(studiosW) + gap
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
	p.bannersY = rowY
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
	elseif hud.placing then
		local bar: Frame
		bar, p.setPlacing = HudView.placerBar(root, function(action: string)
			for _, callback in placers do
				callback(action)
			end
		end)
		bar.AnchorPoint = Vector2.new(0.5, 1)
		bar.Position = UDim2.new(0, barX, 1, -margin)
		p.setPlacing(hud.placing)
		bottom += bar.Size.Y.Offset + gap
	elseif not p.compact and not hud.inStore then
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
		-- It takes the place of the tutorial instead, for as long as it is up.
		p.message, p.setMessage = HudView.message(column, p.bannerW)
		p.message.LayoutOrder = 3
		p.messageCovers = true
	else
		p.message, p.setMessage = HudView.message(root, HudView.BAR_W)
		p.message.AnchorPoint = Vector2.new(0.5, 1)
		p.message.Position = UDim2.new(0, barX, 1, -bottom)
	end

	-- On a phone an open section covers the top of the screen and shows the wallet itself.
	if hud.storePanel and size.Y < PHONE_HEIGHT then
		p.wallet.Visible = false
		column.Visible = false
	end
	if hud.keysCovered then
		keys.Visible = false
	end

	-- A message that is up survives the rebuild.
	local message = hud.message
	if message and os.clock() < message.untilTime then
		p.setMessage(message.value, MESSAGE_COLOR[message.kind :: MessageKind], message.paint, message.icon)
		p.message.Visible = true
	end

	parts = p
	renderCard()
	renderStudios()
	renderQuests()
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
	Taps.watch(gui)
	Taps.watch(panels)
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

-- The Teleport key.
function HudController.onTravel(callback: () -> ())
	callbacks.Travel = callback
end

function HudController.onQuests(callback: () -> ())
	callbacks.Quests = callback
end

function HudController.onShop(callback: () -> ())
	callbacks.Shop = callback
end

function HudController.onAdmin(callback: () -> ())
	callbacks.Admin = callback
end

function HudController.onGear(callback: () -> ())
	callbacks.Gear = callback
end

-- Buttons while placing an item or a studio: see HudView.placerBar.
function HudController.onPlacer(callback: (action: string) -> ())
	table.insert(placers, callback)
end

-- The key that opens the list of studios to build.
function HudController.onBuild(callback: () -> ())
	callbacks.BuildStudio = callback
end

function HudController.onStartSession(callback: () -> ())
	callbacks.Start = callback
end

-- Buttons of the plot picker: "Previous", "Next" or "Build".
function HudController.onStudio(callback: (studioId: string) -> ())
	callbacks.Studio = callback
end

function HudController.onPick(callback: (action: string) -> ())
	callbacks.Pick = callback
end

function HudController.onUpgrade(callback: () -> ())
	callbacks.Upgrade = callback
end

-- The button of a tutorial step.
function HudController.onSetUp(callback: () -> ())
	callbacks.SetUp = callback
end

-- State ----------------------------------------------------------------------------

function HudController.setClientsCount(count: number)
	hud.waiting = count
	if parts then
		parts.keys.setWaiting(count)
	end
end

-- How many quests can be claimed, nil to hide the key.
function HudController.setQuests(count: number?)
	hud.quests = count
	renderQuests()
end

-- Shows the key of the shop for Robux, below the quests.
function HudController.setShop(on: boolean)
	hud.shop = on
	renderQuests()
end

-- Shows the key of the admin tools, below the shop.
function HudController.setAdmin(on: boolean)
	hud.admin = on
	renderQuests()
end

function HudController.setGearCount(count: number)
	hud.gear = count
	if parts then
		parts.keys.setGear(count)
	end
end

function HudController.setWallet(cash: number, reputation: number)
	if hud.cash == cash and hud.reputation == reputation then
		return
	end
	local from = hud.cash
	hud.cash, hud.reputation = cash, reputation
	if not parts then
		return
	end
	Theme.pop(parts.wallet)
	countToken += 1
	local token = countToken
	local function show(value: number)
		HudView.wallet(parts.wallet, value, reputation)
	end
	-- Only what can be seen changing is counted; the first state of a player is just there.
	if from <= 0 or HudView.short(from) == HudView.short(cash) then
		show(cash)
	else
		local began = os.clock()
		task.spawn(function()
			while token == countToken and parts do
				local share = math.min(1, (os.clock() - began) / COUNT_SECONDS)
				show(from + (cash - from) * (1 - (1 - share) ^ 3))
				if share >= 1 then
					break
				end
				task.wait()
			end
		end)
	end
	-- As wide as it will be at the end, or the banners would jump while it counts.
	if HudView.walletWidth(cash, reputation) > parts.walletW then
		queueBuild() -- the banners must make room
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

-- The next room to build (HudView.Goal) or nil.
function HudController.setGoal(goal: any)
	hud.goal = goal
	if hud.tutorial == nil then
		renderTutorial()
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

function HudController.setInStore(on: boolean)
	if hud.inStore ~= on then
		hud.inStore = on
		queueBuild()
	end
end

-- Marks the Music Store key (or the way back) as the next step.
function HudController.setStoreHot(on: boolean)
	hud.storeHot = on
	if parts then
		parts.keys.setHot(on)
	end
end

-- `panel`: the section on screen, nil without one. Keys it would cover make way for it.
function HudController.setStorePanel(panel: GuiObject?)
	local open, covered = panel ~= nil, false
	if panel then
		local edge = panel.Position.X.Offset + panel.Size.X.Offset
		covered = edge > gui.AbsoluteSize.X - px(KEYS_ROOM - 8)
	end
	if hud.storePanel ~= open or hud.keysCovered ~= covered then
		hud.storePanel = open
		hud.keysCovered = covered
		queueBuild()
	end
end

function HudController.isInStore(): boolean
	return hud.inStore
end

-- A key by name, for the marker of the tutorial (GuideController). They are made anew all the time.
local WHERE: { [string]: { string } } = {
	Build = { "PlotPicker", "Build" },
	Next = { "PlotPicker", "Next" },
	Studios = { "Studios" }, -- the key to build one
	Clients = { "Keys", "Clients" },
	Travel = { "Keys", "Travel" },
	Gear = { "Keys", "Gear" },
	View = { "Keys", "View" },
	Place = { "Placer", "Place" },
	SetUp = { "Banners", "Tutorial", "Step", "Button" },
	Goal = { "Banners", "Tutorial" },
	Start = { "Banners", "ActiveClient", "Client", "StartSession" },
}
function HudController.find(name: string): GuiObject?
	local at: Instance? = root
	for _, child in WHERE[name] do
		at = at and at:FindFirstChild(child)
	end
	return if at and at:IsA("GuiObject") then at else nil
end

function HudController.isPicking(): boolean
	return hud.picker ~= nil
end

-- Phone-sized screens get the store's flat card and upright tabs.
function HudController.isShort(): boolean
	return gui.AbsoluteSize.Y < PHONE_HEIGHT
end

-- Shows the buttons for placing an item instead of the wiring bar; nil brings that back.
function HudController.setPlacing(state: any)
	local changed = (hud.placing ~= nil) ~= (state ~= nil)
	hud.placing = state
	if changed then
		queueBuild()
	elseif parts and parts.setPlacing and state then
		parts.setPlacing(state)
	end
end

-- True while something is open that needs the mouse (CursorController).
function HudController.needsCursor(): boolean
	return hud.picker ~= nil
		or hud.rack
		or hud.storePanel
		or panels:FindFirstChild("Panel") ~= nil
		or panels:FindFirstChild("Offer") ~= nil
end

-- The signal of the studio on screen (HudView.CardState).
function HudController.setCard(card: any)
	hud.card = card
	renderCard()
	renderStudios()
	for _, callback in signalListeners do
		task.spawn(callback)
	end
end

-- The accepted clients (HudView.Client) by studio. Name and face go on the card of their studio.
function HudController.setClients(clients: any)
	hud.clients = clients
	renderCard()
end

-- The player's studios and what goes on in them (HudView.StudioKey).
function HudController.setStudios(list: { any })
	hud.studios = list
	local width = HudView.studiosWidth(#list)
	if parts and (parts.hasStudios ~= (#list > 1) or parts.studiosW ~= width) then
		queueBuild()
	else
		renderStudios()
	end
end

-- The studio on the card, nil before the first one is known.
function HudController.currentStudio(): string?
	return hud.card and hud.card.studioId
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
	renderQuests()
	if parts and parts.compact ~= isCompact() then
		queueBuild()
	end
end

-- The part of the screen the HUD leaves free, in viewport pixels: between the card and the keys, below
-- the banners and above the bar at the bottom.
function HudController.freeArea(): { left: number, top: number, right: number, bottom: number }
	local size = gui.AbsoluteSize
	local corner = gui.AbsolutePosition + GuiService:GetGuiInset()
	local margin, gap = px(MARGIN), px(GAP)
	local top, left = margin, margin
	if parts then
		if parts.cardHolder.Visible then
			left += px(HudView.CARD_W) + gap
		end
		top = parts.bannersY
		if parts.clientHolder.Visible then
			top += parts.clientHolder.Size.Y.Offset + px(6)
		end
		if parts.hasTutorial then -- also while a message covers it, so the view stays still
			top += parts.tutorialHolder.Size.Y.Offset + px(6)
		end
		top = math.max(top, parts.bannersY + px(WALLET_H) + gap) -- below the wallet and Roblox's buttons
	end
	return {
		left = corner.X + left,
		top = corner.Y + math.min(top, size.Y * MAX_BANNERS),
		right = corner.X + size.X - margin - px(HudView.TILE_W) - gap,
		bottom = corner.Y + size.Y - margin - px(HudView.BAR_H) - gap,
	}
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

-- Something to learn, not news: after HINT_TIMES times the player knows it. `key`: which hint it is.
function HudController.hint(key: string, value: string)
	local times = (hinted[key] or 0) + 1
	hinted[key] = times
	if times <= HINT_TIMES then
		HudController.showMessage(value, "info")
	end
end

-- `paint` (HudView.Paint): for news that should not be missed. `icon`: instead of the one for its kind.
function HudController.showMessage(
	value: string,
	kind: MessageKind,
	seconds: number?,
	paint: any?,
	icon: string?
)
	if not parts then
		return
	end
	-- On a phone a message takes the place of the tutorial, and that has moved on by itself: its next step says
	-- that the last one worked.
	if kind == "success" and hud.tutorial and parts.messageCovers then
		return
	end
	messageToken += 1
	local token = messageToken
	local shownFor = seconds or MESSAGE_SECONDS
	local symbol = icon or MESSAGE_ICON[kind]
	hud.message =
		{ value = value, kind = kind, untilTime = os.clock() + shownFor, paint = paint, icon = symbol }
	parts.setMessage(value, MESSAGE_COLOR[kind], paint, symbol)
	local function show(visible: boolean)
		parts.message.Visible = visible
		parts.tutorialHolder.Visible = parts.hasTutorial and not messageCovers()
	end
	show(true)
	Theme.pop(parts.message)
	task.delay(shownFor, function()
		if messageToken == token and parts then
			show(false)
		end
	end)
end

-- Panels of other controllers (shop, clients, placement) ----------------------------

function HudController.gui(): ScreenGui
	return panels
end

return HudController
