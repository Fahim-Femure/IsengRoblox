--!strict
-- Shopping in the Music Store (D37): the card of the item in front of the player, whole sections to browse, and the
-- price tags. Shows server state and asks; the server decides every purchase.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local store = require(Shared:WaitForChild("config"):WaitForChild("store") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local world = script.Parent.Parent:WaitForChild("world")
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local StoreHall = require(world:WaitForChild("StoreHall") :: ModuleScript) :: any
local StoreView = require(ui:WaitForChild("StoreView") :: ModuleScript) :: any
local StoreWorld = require(world:WaitForChild("StoreWorld") :: ModuleScript) :: any
local Taps = require(ui:WaitForChild("Taps") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any
local Windows = require(ui:WaitForChild("Windows") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local LOOK_SECONDS = 0.15 -- how often the player's place is checked
local BOUGHT_SECONDS = 1.5 -- a card says "Bought" this long
local ANSWER_SECONDS = 3
local SWITCH = 0.6 -- studs another item must be nearer before the card changes to it
local JOYSTICK_ROOM, JUMP_ROOM = 196, 178 -- design pixels a phone's controls take beside the card

local StoreController = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local layer: Frame

-- What is on screen: the card of `item`, or the panel of `section`.
local item: any = nil
local byTap = false -- the card was asked for, so distance alone does not change it
local dismissed: string? = nil -- item whose card was closed while standing at it
local section: any = nil
local cashier = false -- the panel was opened at the counter: it has a tab with everything
local count = 1 -- how many one tap on Buy brings
local here: any = nil -- section the player stands in
local inside = false
local travelling = false
local justBought: string? = nil
local asked: { item: any, at: number, needed: boolean, count: number }? = nil

local cardFrame: Frame? = nil
local panelFrame: Frame? = nil
local browseKey: TextButton? = nil

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local EMPTY = { cash = 0, reputation = 0, items = {}, cables = {}, shop = {}, studios = {} }

local function me(): any
	return StateController.get() or EMPTY
end

local function lookOf(which: any): any
	local state = me()
	return { state = Store.stateOf(which, state, justBought, count), player = state, count = count }
end

local function buy(which: any)
	if asked and os.clock() - asked.at < ANSWER_SECONDS then
		return
	end
	local amount = Store.amount(which, count)
	asked = { item = which, at = os.clock(), needed = lookOf(which).state == "needed", count = amount }
	remote("RequestBuy"):FireServer(which.shop, amount)
end

-- Drawing --------------------------------------------------------------------------

local redraw: () -> ()

local function setCount(to: number)
	count = to
	redraw()
end

local function clear(target: Instance?)
	if target then
		target:Destroy()
	end
end

local function drawBrowse()
	clear(browseKey)
	browseKey = nil
	if inside and here and not item and not section and not travelling then
		local which = here
		local key = StoreView.browse(layer, which, function()
			StoreController.browse(which.id)
		end)
		browseKey = key
	end
end

local function drawCard()
	local before = cardFrame
	cardFrame = nil
	local which = item
	if which and not section then
		local short = HudController.isShort()
		local width = gui.AbsoluteSize.X / Theme.scale()
		local frame = StoreView.card(
			layer,
			which,
			lookOf(which),
			short,
			math.max(330, width - JOYSTICK_ROOM - JUMP_ROOM),
			function()
				buy(which)
			end,
			function()
				dismissed = which.id
				StoreController.show(nil)
			end,
			setCount,
			before
		)
		if short then
			-- Between the thumbstick and the jump button.
			local w = frame.Size.X.Offset / Theme.scale()
			local x =
				math.clamp((width - w) / 2, JOYSTICK_ROOM, math.max(JOYSTICK_ROOM, width - w - JUMP_ROOM))
			frame.AnchorPoint = Vector2.new(0, 1)
			frame.Position = UDim2.new(0, Theme.px(x), 1, -Theme.px(10))
		else
			-- Left of the keys, below the wallet.
			frame.AnchorPoint = Vector2.new(1, 0)
			frame.Position = UDim2.new(1, -Theme.px(112), 0, Theme.px(118))
		end
		cardFrame = frame
	end
	clear(before)
	drawBrowse()
end

local shownSection: any = nil -- the one on the screen
local function drawPanel()
	-- The list stays where it is when only the prices change.
	local list = if panelFrame and shownSection == section
		then panelFrame:FindFirstChild("Cards") :: ScrollingFrame?
		else nil
	local scroll = if list then list.CanvasPosition else Vector2.zero
	local before = panelFrame
	panelFrame = nil
	shownSection = section
	local which = section
	if which then
		local size = gui.AbsoluteSize / Theme.scale()
		local left, right, top = HudController.sectionRoom()
		local tabs = Store.tabs(cashier)
		panelFrame = StoreView.panel(
			layer,
			Store.forPlayer(which, me()),
			tabs,
			lookOf,
			me(),
			HudController.isShort(),
			size,
			{
				open = StoreController.browse,
				buy = buy,
				close = function()
					StoreController.browse(nil)
				end,
				count = count,
				setCount = setCount,
			},
			left,
			right,
			top,
			before
		)
		local cards = (panelFrame :: Frame):FindFirstChild("Cards") :: ScrollingFrame
		cards.CanvasPosition = scroll
	end
	clear(before)
	HudController.setStorePanel(panelFrame)
end

function redraw()
	drawPanel()
	drawCard()
end

-- Shows the card of an item, or none.
function StoreController.show(which: any?)
	if item ~= which then
		item = which
		count = 1
		drawCard()
		if cardFrame then
			Theme.pop(cardFrame)
		end
	end
end

-- Opens a section by id; nil closes the panel. `Store.ALL` is what the cashier shows.
function StoreController.browse(sectionId: string?)
	local was = section
	section = nil
	cashier = sectionId ~= nil and (cashier or sectionId == Store.ALL)
	for _, s in Store.tabs(cashier) do
		if s.id == sectionId then
			section = s
		end
	end
	if was == nil or section == nil then
		count = 1
	end
	if was == nil and section then
		Windows.opening("Store")
	end
	redraw()
	if section and not was and panelFrame then
		Theme.pop(panelFrame)
	end
end

-- Place ----------------------------------------------------------------------------

-- The next thing to do is in the store, or, with everything bought, back in the studio.
local function updateHot()
	local missing, loose = false, false
	for _, entry in me().shop do
		missing = missing or entry.needed
	end
	for _, owned in me().items do
		loose = loose or owned.spot == nil
	end
	HudController.setStoreHot(if inside then loose and not missing else missing)
end

local function setInside(on: boolean)
	if inside == on then
		return
	end
	inside = on
	if on then
		PlacementController.cancel()
		WiringController.leaveCloseUp()
	else
		item, here, dismissed, byTap = nil, nil, nil, false
		if section then
			StoreController.browse(nil)
		end
	end
	HudController.setInStore(on)
	updateHot()
	redraw()
end

local function keyOf(which: any): string
	local state = me()
	local look = Store.stateOf(which, state, nil)
	return look .. Store.price(which, state) .. "@" .. Theme.scale()
end

-- What the first client still needs, the nearest first (tutorial/Guide Needed).
function StoreController.needed(): { any }
	local wanted: { [string]: boolean } = {}
	for _, entry in me().shop do
		wanted[entry.id] = entry.needed or nil
	end
	local root = rootPart()
	local x, z = 0, 0
	if root then
		x, z = Store.toLot(root.Position.X, root.Position.Z)
	end
	local list = {}
	for _, s in store.sections do
		for _, which in s.items do
			if which.shop and wanted[which.shop] then
				table.insert(list, {
					id = which.id,
					defId = which.ref,
					name = which.name,
					section = s.id,
					item = which,
					away = Store.distance(which, x, z),
				})
			end
		end
	end
	table.sort(list, function(a, b)
		return a.away < b.away
	end)
	return list
end

-- The item whose card opens by itself, and how far it is. While the first client needs something, only that
-- opens its card; the rest waits for a tap.
local NEEDED_REACH = 2 -- studs further than for other items
local function offered(x: number, z: number): (any, number, boolean)
	local first = StoreController.needed()[1]
	if first then
		local near = first.away < store.near + NEEDED_REACH
		return first.item, if near then 0 else math.huge, near
	end
	local near, distance = Store.nearest(x, z)
	return near, distance, false
end

-- Follows the player: which section, which item, which tags.
local function look()
	local root = rootPart()
	if not root or HudController.isPicking() then
		setInside(false)
		StoreWorld.update(nil, keyOf, lookOf)
		return
	end
	local x, z = Store.toLot(root.Position.X, root.Position.Z)
	setInside(Store.contains(x, z, 0))
	if not inside then
		StoreWorld.update(nil, keyOf, lookOf)
		return
	end
	local zone = Store.sectionFor(x, z)
	if zone ~= here then
		here = zone
		drawBrowse()
	end
	if Windows.isCovered("Store") then
		-- A list is open: no card comes up behind it.
		if item then
			StoreController.show(nil)
		end
	elseif not section then
		local near, distance, wanted = offered(x, z)
		if dismissed and (near.id ~= dismissed or distance > store.near) then
			dismissed = nil
		end
		local current = item
		if current then
			local away = Store.distance(current, x, z)
			if wanted and near == current then
				away = 0
			end
			if away > store.leave or (not byTap and away > store.near + SWITCH) then
				byTap = false
				StoreController.show(nil)
			elseif near ~= current and not byTap and distance < store.near and distance < away - SWITCH then
				StoreController.show(near)
			end
		elseif distance < store.near and dismissed == nil then
			byTap = false
			StoreController.show(near)
		end
	end
	local covered = item ~= nil or section ~= nil
	StoreWorld.update(if covered then nil else root.Position, keyOf, lookOf)
end

-- Travel (TravelController) ---------------------------------------------------------

-- Before a ride everything here closes, and nothing opens until it is over.
function StoreController.setTravelling(on: boolean)
	if on then
		travelling = true
		StoreController.browse(nil)
		StoreController.show(nil)
	else
		look()
		travelling = false
		drawBrowse()
	end
end

-- For the tutorial (GuideController) -------------------------------------------------

-- What is open: the card of an item, or a section, by id.
function StoreController.open(): { card: string?, section: string? }
	return {
		card = if item and not section then item.id else nil,
		section = if section then section.id else nil,
	}
end

-- "Buy" on the open card; "SectionBuy" of an item, "SectionTab" of a section or "SectionClose" in the open
-- section.
function StoreController.find(name: string, of: string?): GuiObject?
	if name == "SectionClose" then
		return if panelFrame then panelFrame:FindFirstChild("Close") :: GuiObject? else nil
	end
	local at: Instance? = if name == "Buy" then cardFrame else panelFrame
	if name ~= "Buy" and at and of then
		local cards = if name == "SectionBuy" then at:FindFirstChild("Cards") else at
		at = cards and cards:FindFirstChild(of)
	end
	if name ~= "SectionTab" and at then
		at = at:FindFirstChild("Buy")
	end
	return if at and at:IsA("GuiObject") then at else nil
end

function StoreController.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "MusicStore"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.DisplayOrder = 4
	layer = Instance.new("Frame")
	layer.Name = "Layer"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.Parent = gui
	Taps.watch(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
end

function StoreController.start()
	StateController.onChanged(function(state)
		HudController.setWallet(state.cash, state.reputation)
		updateHot()
		if inside then
			redraw() -- prices, what is owned, what can be afforded
		end
	end)
	remote("ActionResult").OnClientEvent:Connect(function(action, ok)
		local request = asked
		if action ~= "buy" or not request then
			return
		end
		asked = nil
		if not ok then
			return -- PlacementController says why
		end
		local which = request.item
		justBought = which.id
		if not section then
			count = 1 -- from the card of one item; in a list the player goes on with the next one
		end
		redraw()
		HudController.hint(
			if which.prop == "coil" then "boughtCable" else "bought",
			if which.prop == "coil"
				then which.name .. " bought. It took the place of all your plain ones."
				elseif request.count > 1 then string.format(
					"%dx %s bought. They wait in your Inventory.",
					request.count,
					which.name
				)
				else which.name .. " bought. It waits in your Inventory."
		)
		task.delay(BOUGHT_SECONDS, function()
			if justBought == which.id then
				justBought = nil
				redraw()
			end
			-- One is enough for the first client: the card makes way for the next thing.
			if request.needed and item == which then
				dismissed = which.id
				byTap = false
				StoreController.show(nil)
			end
		end)
	end)
	local function resized()
		task.defer(redraw) -- after the HUD has set the new scale
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resized)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(resized)
	task.spawn(StoreHall.start)
	task.spawn(StoreWorld.start, function(which: any)
		if inside and not section then
			byTap = true
			dismissed = nil
			StoreController.show(which)
		end
	end, function()
		if inside and not travelling then
			StoreController.show(nil)
			StoreController.browse(Store.ALL)
		end
	end)
	local last = 0
	RunService.Heartbeat:Connect(function()
		if os.clock() - last > LOOK_SECONDS and not travelling then
			last = os.clock()
			look()
		end
	end)
end

Windows.register("Store", {
	close = function()
		item, section = nil, nil
		redraw()
	end,
	isOpen = function()
		return item ~= nil or section ~= nil
	end,
})

return StoreController
