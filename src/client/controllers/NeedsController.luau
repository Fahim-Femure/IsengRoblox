--!strict
-- The next step while a new studio stands empty (audit B3): the HUD says what it still needs instead of pointing at an
-- even larger one, a list shows every piece, and in the Music Store that list buys them. What is missing comes from
-- studio/Needs; the server decides about every purchase and every place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Stock = require(Shared:WaitForChild("studio"):WaitForChild("Stock") :: ModuleScript) :: any
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local TravelController = require(script.Parent:WaitForChild("TravelController") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local BUY_EVERY = 0.4 -- seconds between two purchases; the server takes three in a second
local PLACE_EVERY = 1.5
local NEEDED = "needed" -- for the server: place what the studio lacks, nothing else (ShopService)

type Pile = { defId: string, count: number, item: any } -- item: of the store, nil if it is not sold there

local NeedsController = {}

local buying = false
local placedAt = 0

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

-- The same devices in one pile each, as the store knows them.
local function piles(defIds: { string }): { Pile }
	local list: { Pile } = {}
	for _, defId in defIds do
		local known: Pile? = nil
		for _, pile in list do
			known = if pile.defId == defId then pile else known
		end
		if known then
			known.count += 1
		else
			table.insert(list, { defId = defId, count = 1, item = Store.byRef(defId) })
		end
	end
	return list
end

local function costOf(list: { Pile }, state: any): number
	local sum = 0
	for _, pile in list do
		sum += Store.price(pile.item, state, pile.count)
	end
	return sum
end

-- The box on the HUD (HudView.Goal), nil when every studio is in use.
function NeedsController.card(state: any): any?
	local goal = StateController.needs()
	if not goal then
		return nil
	end
	local n, cost = #goal.buy, costOf(piles(goal.buy), state)
	local value =
		string.format("%d %s to buy for %s Cash", n, if n == 1 then "piece" else "pieces", Money.short(cost))
	return {
		title = "Fill the " .. goal.name,
		value = if n > 0 then value else "It is all in your Inventory",
		good = n == 0 or state.cash >= cost,
		key = if n > 0 then "Show me" else "Place it",
		keyInStore = if n > 0 then "Show me" else "Go home",
	}
end

-- All of it is there: into the room with it.
local function finish(goal: any)
	if HudController.isInStore() then
		TravelController.go("home")
	elseif os.clock() - placedAt > PLACE_EVERY then
		placedAt = os.clock()
		WiringController.visit(goal.studioId)
		WiringController.watch()
		remote("RequestPlaceAll"):FireServer(goal.studioId, NEEDED)
	end
end

local function title(goal: any): string
	return goal.name .. ": what it needs"
end

local function nameOf(pile: Pile): string
	return (if pile.count > 1 then pile.count .. "x " else "") .. Stock.nameOf(pile.defId)
end

local function buyAll(list: { Pile })
	if buying then
		return
	end
	buying = true
	for _, pile in list do
		if not HudController.isInStore() then
			break
		end
		remote("RequestBuy"):FireServer(pile.item.shop, pile.count)
		task.wait(BUY_EVERY)
	end
	buying = false
	local goal = StateController.needs()
	if goal and Panel.isOpen(title(goal)) then
		NeedsController.open() -- its keys work again
	end
end

function NeedsController.open()
	local state, goal = StateController.get(), StateController.needs()
	if not (state and goal) then
		Panel.close()
		return
	end
	local toBuy, inStore = piles(goal.buy), HudController.isInStore()
	local cost, locked = costOf(toBuy, state), false
	for _, pile in toBuy do
		locked = locked or state.reputation < Store.minReputation(pile.item)
	end
	local rows: { any } = {
		{
			text = "For your first " .. goal.client .. " there",
			gain = if goal.pay > 1 then "Clients pay x" .. Money.short(goal.pay) else nil,
			sub = string.format("%d of %d pieces are in the room", goal.done, goal.total),
			icon = "gear",
			button = if #toBuy == 0
				then (if inStore then "Go home" else "Place it")
				elseif inStore then "Buy all"
				else "Music Store",
			cost = if #toBuy > 0 and inStore then cost else nil,
			enabled = #toBuy == 0 or not inStore or (state.cash >= cost and not locked and not buying),
			onClick = function()
				if #toBuy > 0 and inStore then
					task.spawn(buyAll, toBuy)
					return
				end
				Panel.close()
				if #toBuy > 0 then
					TravelController.go("store")
				else
					finish(goal)
				end
			end,
		},
	}
	for _, pile in toBuy do
		local price, needs = Store.price(pile.item, state, pile.count), Store.minReputation(pile.item)
		local isLocked = state.reputation < needs
		table.insert(rows, {
			text = nameOf(pile),
			sub = if isLocked
				then string.format("Unlocks at %d reputation. You have %d.", needs, state.reputation)
				elseif inStore then pile.item.use
				else Money.short(price) .. " Cash in the Music Store",
			model = UiModels.device(pile.defId),
			button = if inStore then "Buy" else nil,
			cost = if inStore then price else nil,
			enabled = not isLocked and state.cash >= price and not buying,
			onClick = function()
				remote("RequestBuy"):FireServer(pile.item.shop, pile.count)
			end,
		})
	end
	for _, pile in piles(goal.loose) do
		table.insert(rows, {
			text = nameOf(pile),
			sub = "In your Inventory",
			model = UiModels.device(pile.defId),
			button = if inStore then nil else "Place",
			enabled = true,
			onClick = function()
				for _, item in state.items do
					if item.defId == pile.defId and not item.spot then
						Panel.close()
						WiringController.visit(goal.studioId)
						PlacementController.begin(item.id)
						return
					end
				end
			end,
		})
	end
	Panel.open(title(goal), rows)
end

-- The key of the box: the list, the way to the store and back, or everything into the room at once.
function NeedsController.press()
	local goal = StateController.needs()
	if not goal then
		return
	elseif #goal.buy > 0 then
		NeedsController.open()
	else
		finish(goal)
	end
end

function NeedsController.start()
	local wasOpen: string? = nil
	StateController.onChanged(function()
		-- An open list follows what the player buys; with everything bought it has done its work.
		local goal = StateController.needs()
		if wasOpen and Panel.isOpen(wasOpen) then
			if goal and title(goal) == wasOpen then
				NeedsController.open()
			else
				Panel.close()
			end
		end
		wasOpen = if goal then title(goal) else nil
	end)
end

return NeedsController
