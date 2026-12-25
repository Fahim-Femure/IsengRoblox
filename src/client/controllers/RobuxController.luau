--!strict
-- The shop for Robux (GDD 8, M3 wave D): a key on the HUD, the list, and Roblox's own purchase window. Without
-- ids in config/robux there is no key and no list. Display only: Roblox takes the money and the server hands
-- out what was bought (PurchaseService, PassService).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Robux = require(Shared:WaitForChild("robux"):WaitForChild("Robux") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("robux") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local HudView = require(ui:WaitForChild("HudView") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local TITLE = "Shop"
local NEWS_SECONDS = 7

local RobuxController = {}

type Info = { price: number?, forSale: boolean }
local infos: { [string]: Info } = {} -- by key, as Roblox told this player: prices can differ from one to another
local asking: { [string]: boolean } = {}
local missing: number? = nil -- the list was opened because this much Cash is missing
local stateAt = 0 -- when the last state came, for the time left of a boost

local function byKey(key: string): any?
	for _, list in { config.passes, config.products } do
		for _, entry in list do
			if entry.key == key then
				return entry
			end
		end
	end
	return nil
end

local render: () -> ()

local function isPass(entry: any): boolean
	return table.find(config.passes, entry) ~= nil
end

-- Asks Roblox for prices that are not known yet.
local function askPrices()
	for _, list in { config.passes, config.products } do
		for _, entry in Robux.onSale(list) do
			if entry.id == 0 or infos[entry.key] or asking[entry.key] then
				continue
			end
			asking[entry.key] = true
			task.spawn(function()
				local ok, info = pcall(function()
					local kind = if isPass(entry) then Enum.InfoType.GamePass else Enum.InfoType.Product
					return MarketplaceService:GetProductInfoAsync(entry.id, kind)
				end)
				asking[entry.key] = nil
				if ok and typeof(info) == "table" then
					infos[entry.key] = { price = info.PriceInRobux, forSale = info.IsForSale ~= false }
					if Panel.isOpen(TITLE) then
						render()
					end
				end
			end)
		end
	end
end

local function clock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

local function rowOf(entry: any, state: any): any?
	local info = infos[entry.key]
	if info and not info.forSale then
		return nil
	end
	local pass = isPass(entry)
	local owned = pass and state.perks[entry.key] == true
	local sub = if entry.cash
		then HudView.short(entry.cash * state.moneyScale) .. " Cash, right away. " .. entry.about
		else entry.about
	local left = state.boosts[entry.key]
	if left then
		sub = "On now, "
			.. clock(left - (os.clock() - stateAt))
			.. " left. Another one adds its time.\n"
			.. sub
	end
	return {
		text = entry.name,
		sub = sub,
		button = if owned
			then "Yours"
			elseif entry.id == 0 then "Try it" -- an admin, before it exists on Roblox
			elseif info and info.price then HudView.withCommas(info.price) .. " Robux"
			else "Buy", -- Roblox shows the price in any case
		enabled = not owned,
		onClick = function()
			if entry.id == 0 then
				local remotes = ReplicatedStorage:WaitForChild("Remotes")
				local ask = remotes:WaitForChild("RequestAdmin") :: RemoteEvent
				ask:FireServer(if pass then "pass" else "product", entry.key)
			elseif pass then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, entry.id)
			else
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, entry.id)
			end
		end,
	}
end

render = function()
	local state = StateController.get()
	if not state then
		return
	end
	local rows: { any } = {}
	local pack = if missing then Robux.packFor(missing / state.moneyScale) else nil
	if missing and pack then
		table.insert(rows, {
			text = "You need " .. HudView.short(missing) .. " more Cash",
			sub = "Clients bring it in time. A pack brings it now.",
		})
		table.insert(rows, rowOf(pack, state))
	end
	for _, list in { config.passes, config.products } do
		for _, entry in Robux.onSale(list) do
			if entry ~= pack then
				table.insert(rows, rowOf(entry, state))
			end
		end
	end
	Panel.open(TITLE, rows)
end

-- Whether there is a pack of Cash to buy.
function RobuxController.hasCash(): boolean
	return Robux.packFor(1) ~= nil
end

-- Opens the list. `need`: this much Cash is missing, so the pack that covers it comes first.
function RobuxController.open(need: number?)
	if Robux.isOpen() then
		missing = need
		askPrices()
		render()
	end
end

local function onBought(key: string)
	local entry = byKey(key)
	if not entry then
		return
	end
	local text = if entry.cash
		then "Thank you! The Cash is in your wallet."
		elseif entry.minutes then entry.name .. " is on! " .. entry.about
		else entry.name .. " is yours. Thank you!"
	HudController.showMessage(text, "success", NEWS_SECONDS)
end

function RobuxController.start()
	HudController.onShop(function()
		RobuxController.open(nil)
	end)
	StateController.onChanged(function(state)
		Robux.setPreview(state.admin ~= nil)
		HudController.setShop(Robux.isOpen() and state.tutorialDone)
		stateAt = os.clock()
		if Panel.isOpen(TITLE) then
			render()
		end
	end)
	local results = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionResult") :: RemoteEvent
	results.OnClientEvent:Connect(function(action, ok, _, key)
		if not ok or typeof(key) ~= "string" then
			return
		elseif action == "robux" then
			onBought(key)
		elseif action == "boostOver" then
			local entry = byKey(key)
			HudController.showMessage((if entry then entry.name else "Your boost") .. " is over.", "info")
		end
	end)
end

return RobuxController
