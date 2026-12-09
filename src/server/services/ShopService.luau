--!strict
-- Buy, place and unplace (D27 K1, K3). Prices, balances and ownership are checked on the server by
-- Actions; the client only names what it wants. Every change is saved (ProfileStore) and pushed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Actions = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("game"):WaitForChild("Actions") :: ModuleScript
) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any
local TelemetryService = require(script.Parent:WaitForChild("TelemetryService") :: ModuleScript) :: any

local ShopService = {}

local function reply(player: Player, action: string, ok: boolean, err: string?)
	Net.remote("ActionResult"):FireClient(player, action, ok, err)
end

local function onBuy(player: Player, shopItem: unknown)
	if not RateLimit.allow(player, "RequestBuy", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local id = Guard.id(shopItem)
	if not (data and id) then
		return
	end
	local ctx = EconomyService.context()
	local result, err = Actions.buy(data, ctx, id)
	if not result then
		reply(player, "buy", false, err)
		return
	end
	local item = ctx.shop[id]
	EconomyService.logCash(player, true, result.cost, data.cash, "Shop", id)
	TelemetryService.purchase(player, data.stats.purchases)
	if item.kind == "studio" then
		PlotService.rebuild(player) -- new land and room
	end
	EconomyService.push(player)
	reply(player, "buy", true, nil)
end

local function onPlace(player: Player, item: unknown, studio: unknown, slot: unknown)
	if not RateLimit.allow(player, "RequestPlace", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local i, s, sl = Guard.id(item), Guard.id(studio), Guard.id(slot)
	if not (data and i and s and sl) then
		return
	end
	local ok, err = Actions.place(data, EconomyService.context(), i, s, sl)
	if ok then
		PlotService.rebuild(player)
		EconomyService.push(player)
	end
	reply(player, "place", ok, err)
end

local function onUnplace(player: Player, studio: unknown, slot: unknown)
	if not RateLimit.allow(player, "RequestUnplace", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local s, sl = Guard.id(studio), Guard.id(slot)
	if not (data and s and sl) then
		return
	end
	local itemId = Actions.unplace(data, EconomyService.context(), s, sl)
	if itemId then
		PlotService.rebuild(player)
		EconomyService.push(player)
	end
	reply(player, "unplace", itemId ~= nil, if itemId then nil else "EMPTY_SLOT")
end

function ShopService.start()
	Net.remote("RequestBuy").OnServerEvent:Connect(onBuy)
	Net.remote("RequestPlace").OnServerEvent:Connect(onPlace)
	Net.remote("RequestUnplace").OnServerEvent:Connect(onUnplace)
end

return ShopService
