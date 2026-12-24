--!strict
-- Shop panel (M1 wave B): lists shop items with the server-computed price or the reason they
-- can't be bought, and sends RequestBuy. Prices shown here are display only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("signal"):WaitForChild("Catalog") :: ModuleScript) :: any
local decorList = require(Shared:WaitForChild("config"):WaitForChild("decor") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local studioList = require(Shared:WaitForChild("config"):WaitForChild("studios") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local REASONS: { [string]: string } = {
	LOCKED = "Needs reputation %d",
	ALREADY_OWNED = "Owned",
	NEEDS_PREVIOUS_STUDIO = "Open the previous studio first",
	UNKNOWN_ITEM = "Unavailable",
}

local ShopController = {}

local catalog: any
local names: { [string]: string } = {}
local isOpen = false
local stillNeeded = 0 -- gear for the first client not bought yet

local function nameOf(entry: any): string
	if entry.kind == "cable" then
		local c = catalog.cables[entry.refId]
		return (if c then c.displayName else entry.refId) .. " (unlock)"
	end
	return names[entry.refId] or entry.refId
end

local function pictureOf(entry: any): string?
	if entry.kind == "cable" then
		local c = catalog.cables[entry.refId]
		return if c then UiModels.plugs[c.connectorA] else nil
	end
	return UiModels.device(entry.refId)
end

-- The first client's gear comes first, then what can be bought (cheapest first), then locked items by
-- reputation, then owned.
local function sorted(shop: { any }): { any }
	local function rank(entry: any): number
		if entry.needed and entry.price then
			return entry.price - 1e6
		elseif entry.price then
			return entry.price
		end
		return if entry.reason == "ALREADY_OWNED" then 1e9 else 1e6 + entry.minReputation
	end
	local list = table.clone(shop)
	table.sort(list, function(a, b)
		local ra, rb = rank(a), rank(b)
		if ra ~= rb then
			return ra < rb
		end
		return a.id < b.id
	end)
	return list
end

local function render(state: any)
	local rows = {}
	for _, entry in sorted(state.shop) do
		local affordable = entry.price ~= nil and state.cash >= entry.price
		local sub: string
		if entry.price then
			sub = string.format(
				if entry.needed then "%d Cash · for your first client" else "%d Cash",
				entry.price
			)
		else
			sub = string.format(REASONS[entry.reason] or "Unavailable", entry.minReputation)
		end
		table.insert(rows, {
			text = nameOf(entry),
			sub = sub,
			model = pictureOf(entry),
			button = if entry.price then "Buy" else "—",
			enabled = affordable,
			onClick = function()
				local remote =
					ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestBuy") :: RemoteEvent
				remote:FireServer(entry.id)
			end,
		})
	end
	Panel.open("Shop", rows)
end

function ShopController.init()
	catalog = Catalog.default()
	for id, def in catalog.devices do
		names[id] = def.displayName
	end
	for _, d in decorList do
		names[d.id] = d.displayName
	end
	for _, s in studioList do
		names[s.id] = s.displayName
	end
end

function ShopController.start()
	HudController.onShop(function()
		local state = StateController.get()
		if state then
			isOpen = true
			render(state)
		end
	end)
	StateController.onChanged(function(state)
		HudController.setWallet(state.cash, state.reputation)
		local needed = 0
		for _, entry in state.shop do
			needed += if entry.needed then 1 else 0
		end
		local complete = stillNeeded > 0 and needed == 0
		stillNeeded = needed
		if complete and isOpen and Panel.isOpen() then
			Panel.close() -- everything for the first client is bought: on to placing it
			isOpen = false
		elseif isOpen and Panel.isOpen() then
			render(state) -- refresh prices after a purchase
		else
			isOpen = false
		end
	end)
end

return ShopController
