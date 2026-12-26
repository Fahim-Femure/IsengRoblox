--!strict
-- Buy in the Music Store (D37); place, move and unplace gear anywhere (D27 K1, D36). Prices, balances and ownership are checked on the server by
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
local StoreService = require(script.Parent:WaitForChild("StoreService") :: ModuleScript) :: any
local StudioService = require(script.Parent:WaitForChild("StudioService") :: ModuleScript) :: any
local TelemetryService = require(script.Parent:WaitForChild("TelemetryService") :: ModuleScript) :: any

local MAX_ROOM = 100 -- studs; larger than any studio
local MAX_SOLD = 200 -- of one kind at once

local NEEDED = "needed" -- instead of a section of the inventory: what the studio lacks (studio/Needs)

local ShopService = {}

local function reply(player: Player, action: string, ok: boolean, err: string?, detail: any?)
	Net.remote("ActionResult"):FireClient(player, action, ok, err, detail)
end

local function onBuy(player: Player, shopItem: unknown, count: unknown)
	if not RateLimit.allow(player, "RequestBuy", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local ctx = EconomyService.context()
	local id, amount = Guard.id(shopItem), Guard.int(count, 1, ctx.economy.buyMost)
	if not (data and id and amount) then
		return
	end
	if ctx.shop[id] and not StoreService.isInside(player) then
		reply(player, "buy", false, "NOT_IN_STORE")
		return
	end
	local result, err = Actions.buy(data, ctx, id, amount)
	if not result then
		reply(player, "buy", false, err)
		return
	end
	EconomyService.logCash(player, true, result.cost, data.cash, "Shop", id)
	EconomyService.push(player)
	if result.swapped then
		StudioService.pushAll(player) -- better cables are in already
	end
	reply(player, "buy", true, nil)
end

local function onPlace(player: Player, item: unknown, studio: unknown, x: unknown, z: unknown, turn: unknown)
	if not RateLimit.allow(player, "RequestPlace", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local i, s = Guard.id(item), Guard.id(studio)
	local px, pz = Guard.number(x, 0, MAX_ROOM), Guard.number(z, 0, MAX_ROOM)
	local r = Guard.number(turn, 0, 360)
	if not (data and i and s and px and pz and r) then
		return
	end
	local ok, err = Actions.place(data, EconomyService.context(), i, s, px, pz, r)
	if ok then
		PlotService.rebuild(player)
		EconomyService.push(player)
	end
	reply(player, "place", ok, err)
end

local function onUnplace(player: Player, item: unknown)
	if not RateLimit.allow(player, "RequestUnplace", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local i = Guard.id(item)
	if not (data and i) then
		return
	end
	local studioId = Actions.unplace(data, EconomyService.context(), i)
	if studioId then
		PlotService.rebuild(player)
		EconomyService.push(player)
	end
	reply(player, "unplace", studioId ~= nil, if studioId then nil else "NOT_PLACED")
end

-- "Place all" in the inventory. `section`: only this one, or NEEDED.
local function onPlaceAll(player: Player, studio: unknown, section: unknown)
	if not RateLimit.allow(player, "RequestPlaceAll", 1, 2) then
		return
	end
	local data = SaveService.get(player)
	local s, only = Guard.id(studio), Guard.id(section)
	if not (data and s) or (section ~= nil and not only) then
		return
	end
	local ctx = EconomyService.context()
	local isFirst = Actions.canSetUp(data, ctx)
	local result, err
	if only == NEEDED then
		result, err = Actions.fill(data, ctx, s)
	else
		result, err = Actions.placeAll(data, ctx, s, only)
	end
	if result then
		if isFirst then
			TelemetryService.note(player, "setUp")
		end
		PlotService.rebuild(player)
		EconomyService.push(player)
	end
	reply(player, "placeAll", result ~= nil, err, result)
end

local function onSellGear(player: Player, device: unknown, count: unknown)
	if not RateLimit.allow(player, "RequestSellGear", 2, 4) then
		return
	end
	local data = SaveService.get(player)
	local defId, n = Guard.id(device), Guard.int(count, 1, MAX_SOLD)
	if not (data and defId and n) then
		return
	end
	local value, err = Actions.sellGear(data, EconomyService.context(), defId, n)
	if value then
		EconomyService.logCash(player, false, value, data.cash, "Shop", "sold_" .. defId)
		EconomyService.push(player)
	end
	reply(player, "sellGear", value ~= nil, err, value)
end

-- "Set up" in the opening: places the first gear for the player.
local function onSetUp(player: Player)
	if not RateLimit.allow(player, "RequestSetUp", 1, 2) then
		return
	end
	local data = SaveService.get(player)
	if not data then
		return
	end
	local count, err = Actions.setUp(data, EconomyService.context())
	if count then
		TelemetryService.note(player, "setUp")
		PlotService.rebuild(player)
		EconomyService.push(player)
	end
	reply(player, "setUp", count ~= nil, err)
end

function ShopService.start()
	Net.remote("RequestBuy").OnServerEvent:Connect(onBuy)
	Net.remote("RequestPlace").OnServerEvent:Connect(onPlace)
	Net.remote("RequestUnplace").OnServerEvent:Connect(onUnplace)
	Net.remote("RequestPlaceAll").OnServerEvent:Connect(onPlaceAll)
	Net.remote("RequestSellGear").OnServerEvent:Connect(onSellGear)
	Net.remote("RequestSetUp").OnServerEvent:Connect(onSetUp)
end

return ShopService
