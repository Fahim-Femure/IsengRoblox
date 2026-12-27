--!strict
-- The shop for Robux (GDD 8, M3 wave D, D55): a key on the HUD, the shop (ui/ShopView), and Roblox's own purchase
-- window. Without ids in config/robux there is no key and no shop, but for admins. Display only: Roblox takes the
-- money and the server hands out what was bought (PurchaseService, PassService). The Encore cases are not in it: they
-- have a place of their own in town (D57, CaseController), which asks here for their prices.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Robux = require(Shared:WaitForChild("robux"):WaitForChild("Robux") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("robux") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local HudView = require(ui:WaitForChild("HudView") :: ModuleScript) :: any
local ShopView = require(ui:WaitForChild("ShopView") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local Windows = require(ui:WaitForChild("Windows") :: ModuleScript) :: any

local NEWS_SECONDS = 7
local TABS = {
	{ id = "passes", name = "Passes", icon = "passes" },
	{ id = "cash", name = "Cash", icon = "cash" },
	{ id = "boosts", name = "Boosts", icon = "boosts" },
}
local ADMIN_NOTE = "You are an admin: this is a free try. The prices are the ones planned for Roblox."

local RobuxController = {}

type Info = { price: number?, forSale: boolean }
local infos: { [string]: Info } = {} -- by key, as Roblox told this player: prices can differ from one to another
local asking: { [string]: boolean } = {}
local missing: number? = nil -- the shop was opened because this much Cash is missing
local tab = "passes"
local onPrice: (() -> ())? = nil -- somebody else shows prices too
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
local signOf: (state: any) -> string
local drawnFor = "" -- what the page on the screen was drawn for (signOf)

local function isPass(entry: any): boolean
	return table.find(config.passes, entry) ~= nil
end

local function isOpen(): boolean
	return ShopView.isOpen(HudController.gui())
end

-- Asks Roblox for prices that are not known yet.
function RobuxController.askPrices()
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
					if isOpen() then
						render()
					elseif onPrice then
						onPrice()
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

local function buy(entry: any)
	if entry.id == 0 then
		local remotes = ReplicatedStorage:WaitForChild("Remotes")
		local ask = remotes:WaitForChild("RequestAdmin") :: RemoteEvent
		ask:FireServer(if isPass(entry) then "pass" else "product", entry.key)
	elseif isPass(entry) then
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, entry.id)
	else
		MarketplaceService:PromptProductPurchase(Players.LocalPlayer, entry.id)
	end
end

-- Calls `callback` when Roblox has told another price.
function RobuxController.onPrices(callback: () -> ())
	onPrice = callback
end

-- What stands on the key: the price Roblox told, or for an admin the planned one.
function RobuxController.priceOf(entry: any, owned: boolean): any
	local info = infos[entry.key]
	local robux = if entry.id == 0 then entry.price elseif info then info.price else nil
	return {
		robux = if owned then nil else robux,
		text = if owned then "Yours" else "Buy", -- Roblox shows the price in any case
		enabled = not owned,
		onClick = function()
			buy(entry)
		end,
	}
end

local function cardOf(entry: any, state: any): any?
	local info = infos[entry.key]
	if info and not info.forSale then
		return nil
	end
	local left = state.boosts[entry.key]
	return {
		key = entry.key,
		name = entry.name,
		about = entry.about,
		news = if left
			then "On now, " .. clock(left - (os.clock() - stateAt)) .. " left. Another one adds its time."
			else nil,
		face = Color3.fromHex(entry.face),
		art = entry.art,
		badge = entry.badge,
		gain = if entry.cash
			then "+" .. HudView.short(entry.cash * state.moneyScale) .. " Cash"
			else entry.gain,
		price = RobuxController.priceOf(entry, isPass(entry) and state.perks[entry.key] == true),
	}
end

local function cardsOf(id: string, state: any): { any }
	local cards = {}
	for _, entry in Robux.onSale(if id == "passes" then config.passes else config.products) do
		if id == "passes" or not entry.case and (entry.cash ~= nil) == (id == "cash") then
			local card = cardOf(entry, state)
			if card then
				table.insert(cards, card)
			end
		end
	end
	return cards
end

-- The product of an Encore case, if it is for sale.
function RobuxController.ofCase(productKey: string): any?
	for _, entry in Robux.onSale(config.products) do
		local info = infos[entry.key]
		if entry.key == productKey and not (info and not info.forSale) then
			return entry
		end
	end
	return nil
end

render = function()
	local state = StateController.get()
	if not state then
		return
	end
	local tabs, cards = {}, nil
	for _, one in TABS do
		local these = cardsOf(one.id, state)
		if #these > 0 then
			table.insert(tabs, one)
			if one.id == tab then
				cards = these
			end
		end
	end
	if not cards and tabs[1] then
		tab = tabs[1].id
	end
	cards = cards or cardsOf(tab, state)
	local note = nil
	if missing and tab == "cash" then
		note = "You need "
			.. HudView.short(missing)
			.. " more Cash. Clients bring it in time, a pack brings it now."
		local pack = Robux.packFor(missing / state.moneyScale)
		for i, card in cards do
			if pack and card.key == pack.key then -- the one that covers it comes first
				table.insert(cards, 1, table.remove(cards, i) :: any)
				break
			end
		end
	elseif state.admin then
		note = ADMIN_NOTE
	end
	drawnFor = signOf(state)
	Windows.opening("Shop")
	ShopView.open(HudController.gui(), {
		title = "Robux shop",
		tabs = tabs,
		tab = tab,
		note = note,
		cards = cards,
		onTab = function(id: string)
			tab, missing = id, nil
			render()
		end,
		onClose = function()
			ShopView.close(HudController.gui(), "Shop")
		end,
	})
end

-- What the open page depends on, as text: the state comes every few seconds.
signOf = function(state: any): string
	local words = { tab, tostring(state.moneyScale), tostring(state.admin ~= nil) }
	local function add(list: any)
		local keys = {}
		for key, value in list or {} do
			table.insert(keys, tostring(key) .. "=" .. tostring(value))
		end
		table.sort(keys)
		table.insert(words, table.concat(keys, ","))
	end
	add(state.perks)
	if tab == "boosts" then
		add(state.boosts) -- the time left
	end
	return table.concat(words, "|")
end

-- Whether there is a pack of Cash to buy.
function RobuxController.hasCash(): boolean
	return Robux.packFor(1) ~= nil
end

-- Opens the shop. `need`: this much Cash is missing.
function RobuxController.open(need: number?)
	if Robux.isOpen() then
		missing = need
		tab = if need then "cash" else tab
		RobuxController.askPrices()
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
		local now = signOf(state)
		if isOpen() and now ~= drawnFor then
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

Windows.register("Shop", {
	close = function()
		ShopView.close(HudController.gui(), "Shop")
	end,
	isOpen = isOpen,
})

return RobuxController
