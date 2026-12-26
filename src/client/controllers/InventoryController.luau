--!strict
-- The inventory (D63): the key on the HUD opens the close-up of the studio with a shelf below it, on which everything
-- lies that stands nowhere yet, by section. A tap takes a piece in the hand (PlacementController); once it stands, the
-- next one of the same kind follows, and after the last one the shelf is back. "Place all" leaves it to the server. The
-- last tab has what stands in the room. Shows server state and asks; the server decides.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Rent = require(Shared:WaitForChild("clients"):WaitForChild("Rent") :: ModuleScript) :: any
local Stock = require(Shared:WaitForChild("studio"):WaitForChild("Stock") :: ModuleScript) :: any
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local sections = require(Shared:WaitForChild("config"):WaitForChild("gearSections") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local InventoryView = require(ui:WaitForChild("InventoryView") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local Taps = require(ui:WaitForChild("Taps") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any
local TravelController = require(script.Parent:WaitForChild("TravelController") :: ModuleScript) :: any
local Windows = require(ui:WaitForChild("Windows") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local ALL, HERE = "all", "here" -- the tabs beside the sections
local MAX_W = 1000 -- design pixels
local ANSWER_SECONDS = 3 -- for the server to answer

local InventoryController = {}

local gui: ScreenGui
local shelf: Frame? = nil -- on the screen
local open = false -- also while a piece from it is in the hand
local selling = false -- a tap on a tile sells instead of taking it in the hand
local tab = ALL
local cameFrom = false -- the close-up was open before the shelf was
local askedAt: number? = nil -- to place all

local function items(): { any }
	local state = StateController.get()
	return if state then state.items else {}
end

local function clear()
	if shelf then
		shelf:Destroy()
		shelf = nil
	end
end

-- What is on it now, for InventoryView.
local function contents(): any
	local piles, here = Stock.loose(items()), Stock.placedIn(items(), WiringController.studio())
	local count: { [string]: number } = {}
	local total = 0
	for _, pile in piles do
		count[pile.section] = (count[pile.section] or 0) + #pile.ids
		total += #pile.ids
	end
	local tabs = { { id = ALL, name = "All", icon = "gear", accent = "#F2A33A", count = total } }
	for _, section in sections do
		table.insert(tabs, {
			id = section.id,
			name = section.name,
			icon = section.icon,
			accent = section.accent,
			count = count[section.id] or 0,
		})
	end
	table.insert(tabs, { id = HERE, name = "In room", icon = "home", accent = "#7FCB8B", count = #here })

	local tiles = {}
	if tab == HERE then
		for _, item in here do
			table.insert(tiles, {
				key = item.id,
				name = Stock.nameOf(item.defId),
				model = UiModels.device(item.defId),
				count = 1,
				gain = Rent.text(item.defId),
				section = Stock.sectionOf(item.defId),
			})
		end
	else
		for _, pile in piles do
			if tab == ALL or pile.section == tab then
				table.insert(tiles, {
					key = pile.defId,
					name = pile.name,
					model = UiModels.device(pile.defId),
					count = #pile.ids,
					gain = if selling
						then "+" .. Money.short(Store.sellPrice(pile.defId, StateController.get(), 1)) .. " Cash"
						else Rent.text(pile.defId),
					section = pile.section,
				})
			end
		end
	end
	local empty = "Nothing of this kind is left."
	if tab == HERE then
		empty = "This room is empty. Place something from your inventory."
	elseif tab == ALL then
		empty = if #items() > 0 then "Everything you have is placed." else "You have no gear yet."
	end
	return {
		tabs = tabs,
		tab = tab,
		tiles = tiles,
		grouped = tab == ALL or tab == HERE,
		empty = empty,
		placeAll = if tab == HERE or selling then nil else #tiles > 0,
		-- Not in the opening: nobody can play without the first gear.
		sell = if tab == HERE or total == 0 or HudController.isTeaching() then nil else selling,
		store = tab ~= HERE and not HudController.isTeaching(),
	}
end

local draw: () -> ()
function draw()
	local list = shelf and shelf:FindFirstChild("Tiles") :: ScrollingFrame?
	local at = if list
			and shelf
			and shelf:GetAttribute("Tab") == tab
		then list.CanvasPosition
		else Vector2.zero
	local shown = open and not PlacementController.isPlacing()
	HudController.setShelf(if shown then InventoryView.H else nil)
	if not shown then
		clear()
		return
	end
	local left, right = HudController.shelfRoom()
	local w = math.min(MAX_W, (right - left) / Theme.scale())
	local frame = InventoryView.draw(gui, contents(), w, {
		open = function(id: string)
			tab = id
			draw()
		end,
		pick = InventoryController.pick,
		placeAll = InventoryController.placeAll,
		sell = function()
			selling = not selling
			draw()
		end,
		store = function()
			InventoryController.close()
			TravelController.go("store")
		end,
		close = InventoryController.close,
	}, shelf)
	clear()
	frame:SetAttribute("Tab", tab)
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.new(0, (left + right) / 2, 1, -HudController.margin())
	local new = frame:FindFirstChild("Tiles") :: ScrollingFrame?
	if new then
		new.CanvasPosition = at
	end
	shelf = frame
end

local function askToSell(pile: any)
	local state, name = StateController.get(), pile.name
	local function row(count: number): any
		return {
			text = if count == 1 then "Sell one" else string.format("Sell all %d", count),
			sub = "Half of what it costs. It is gone for good.",
			model = UiModels.device(pile.defId),
			cash = Store.sellPrice(pile.defId, state, count),
			button = "Sell",
			enabled = true,
			onClick = function()
				Panel.close()
				local remotes = ReplicatedStorage:WaitForChild("Remotes")
				local sell = remotes:WaitForChild("RequestSellGear") :: RemoteEvent
				sell:FireServer(pile.defId, count)
			end,
		}
	end
	Panel.open("Sell the " .. name .. "?", {
		row(1),
		if #pile.ids > 1 then row(#pile.ids) else nil,
	}, nil, "Inventory")
end

-- Takes a piece in the hand, or sells it; from the last tab: asks what to do with it. `key`: of a tile.
function InventoryController.pick(key: string)
	if tab == HERE then
		PlacementController.onItemTapped(key)
		return
	end
	for _, pile in Stock.loose(items()) do
		if pile.defId == key and selling then
			askToSell(pile)
			return
		elseif pile.defId == key then
			PlacementController.begin(pile.ids[1])
			draw() -- it makes way
			return
		end
	end
end

-- Everything on the open tab goes into the room.
function InventoryController.placeAll()
	if askedAt and os.clock() - askedAt < ANSWER_SECONDS then
		return
	end
	askedAt = os.clock()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestPlaceAll") :: RemoteEvent
	remote:FireServer(WiringController.studio(), if tab == ALL then nil else tab)
end

-- Something else takes the screen: the shelf is gone, the view stays as it is.
local function drop()
	if open then
		open = false
		draw()
	end
end

function InventoryController.close()
	if not open then
		return
	end
	drop()
	if not cameFrom then
		WiringController.leaveCloseUp()
	end
end

function InventoryController.toggle()
	if PlacementController.isPlacing() then
		return
	elseif open then
		InventoryController.close()
		return
	end
	local state = StateController.get()
	if not state or #state.studios == 0 then
		HudController.showMessage("Build a studio first. Then your gear goes in there.", "info")
		return
	end
	Windows.opening("Inventory")
	local before = WiringController.openCloseUp()
	if before == nil then
		HudController.showMessage("Go to your studio first.", "info")
		return
	end
	open, tab, cameFrom, selling = true, ALL, before, false
	draw()
	if shelf then
		Theme.pop(shelf)
	end
end

-- On the screen, and not only waiting for the piece in the hand.
function InventoryController.isOpen(): boolean
	return shelf ~= nil
end

-- "PlaceAll" or "Close": for the marker of the tutorial (GuideController).
function InventoryController.find(name: string): GuiObject?
	local found = shelf and shelf:FindFirstChild(name)
	return if found and found:IsA("GuiObject") then found else nil
end

-- A piece stands, or was put back.
local function onDone(how: string, itemId: string, defId: string, wasLoose: boolean, spot: any)
	if not open then
		return
	elseif how == "stopped" then
		drop()
		return
	elseif how == "placed" and wasLoose then
		for _, pile in Stock.loose(items()) do
			for _, id in if pile.defId == defId then pile.ids else {} do
				if id ~= itemId then -- the next one of the same kind, beside it
					PlacementController.begin(id, spot)
					break
				end
			end
		end
	end
	draw()
end

function InventoryController.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "Inventory"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.DisplayOrder = 3 -- over the HUD, under its lists
	Taps.watch(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function InventoryController.start()
	HudController.onGear(InventoryController.toggle)
	PlacementController.onDone(onDone)
	WiringController.onCloseUp(function(on: boolean)
		if not on then
			drop() -- the player walked off, or something else took the camera
		end
	end)
	StateController.onChanged(function()
		if shelf then
			draw()
		end
	end)
	local studio = WiringController.studio()
	HudController.onSignal(function()
		if WiringController.studio() ~= studio then
			studio = WiringController.studio()
			if shelf then
				draw() -- another room is on the screen
			end
		end
	end)
	local function resized()
		task.defer(draw) -- after the HUD has set the new scale
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resized)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(resized)
	local result = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionResult") :: RemoteEvent
	result.OnClientEvent:Connect(function(action: string, ok: boolean, _err: string?, detail: any)
		if action == "sellGear" and ok and typeof(detail) == "number" then
			HudController.showMessage("Sold for " .. Money.short(detail) .. " Cash.", "success")
			return
		elseif action ~= "placeAll" then
			return
		end
		askedAt = nil
		if not ok or typeof(detail) ~= "table" then
			return -- PlacementController says why
		end
		local room = Studios.def(WiringController.studio())
		local where = if room then "the " .. room.displayName else "your studio"
		if detail.left > 0 then
			HudController.showMessage(
				string.format(
					"%d placed. There is no room for %d more in %s.",
					detail.placed,
					detail.left,
					where
				),
				"warn"
			)
		else
			HudController.showMessage(
				string.format("%d placed in %s. Tap a piece to move it.", detail.placed, where),
				"success"
			)
		end
	end)
end

Windows.register("Inventory", { close = InventoryController.close, isOpen = InventoryController.isOpen })

return InventoryController
