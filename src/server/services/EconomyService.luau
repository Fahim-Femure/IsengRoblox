--!strict
-- Owns the player-facing state snapshot (cash, reputation, inventory, cables, studios, shop prices)
-- and economy telemetry (D27 K5). Cash only changes through Actions on the server.
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any

local City = require(Shared:WaitForChild("city"):WaitForChild("City") :: ModuleScript) :: any
local Collection =
	require(Shared:WaitForChild("collection"):WaitForChild("Collection") :: ModuleScript) :: any
local Income = require(Shared:WaitForChild("clients"):WaitForChild("Income") :: ModuleScript) :: any
local Quests = require(Shared:WaitForChild("quests"):WaitForChild("Quests") :: ModuleScript) :: any
local Scale = require(Shared:WaitForChild("economy"):WaitForChild("Scale") :: ModuleScript) :: any
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local PassService = require(script.Parent:WaitForChild("PassService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local EconomyService = {}

local ctx: any
local afterPush: { (player: Player) -> () } = {}
local beforePush: { (player: Player, data: any) -> { [string]: any }? } = {}
local cashCallbacks: { (player: Player, spent: boolean, amount: number, kind: string, sku: string) -> () } =
	{}

-- Runs after every PlayerState push (tutorial progress, etc.).
function EconomyService.onPushed(callback: (player: Player) -> ())
	table.insert(afterPush, callback)
end

-- Runs before every PlayerState push. What it returns goes into the state as well (AdminService).
function EconomyService.onPushing(callback: (player: Player, data: any) -> { [string]: any }?)
	table.insert(beforePush, callback)
end

-- Runs for every Cash change (telemetry).
function EconomyService.onCash(callback: (
	player: Player,
	spent: boolean,
	amount: number,
	kind: string,
	sku: string
) -> ())
	table.insert(cashCallbacks, callback)
end

function EconomyService.context(): any
	return ctx
end

local function snapshot(data: any, perks: { [string]: boolean }): any
	local items = {}
	for itemId, item in data.inventory.items do
		table.insert(items, { id = itemId, defId = item.defId, spot = item.spot })
	end
	table.sort(items, function(a, b)
		return a.id < b.id
	end)
	local cables = {}
	for cableId, owned in data.cables do
		if owned then
			table.insert(cables, cableId)
		end
	end
	table.sort(cables)
	local studios, sites, styles, kinds = {}, {}, {}, {}
	local stylesOpen = Actions.stylesOpen(data, ctx)
	for _, studio in Studios.owned(data.studios) do
		local saved = data.studios[studio.id]
		table.insert(studios, studio.id)
		sites[studio.id] = {
			x = saved.x,
			z = saved.z,
			r = saved.r,
			value = Actions.sellValue(data, studio.id),
			income = Income.of(data, ctx, studio.id, perks), -- Cash per second
		}
		if stylesOpen then
			styles[studio.id] = {
				style = Actions.styleOf(data, studio.id),
				cost = Actions.styleCost(data, ctx, studio.id),
			}
		end
	end
	for _, kind in Studios.types do
		table.insert(kinds, { id = kind.id, price = Actions.studioPrice(data, kind.id) })
	end
	local shop = {}
	local needed = Actions.neededGear(data, ctx)
	for shopId, item in ctx.shop do
		local price, reason = Actions.price(data, ctx, shopId)
		table.insert(shop, {
			id = shopId,
			kind = item.kind,
			refId = item.refId,
			price = price,
			reason = reason,
			minReputation = item.minReputation,
			needed = needed[shopId] == true,
		})
	end
	table.sort(shop, function(a, b)
		return a.id < b.id
	end)
	local staff = {}
	for staffId in ctx.staff do
		local step = Actions.nextLevel(data, ctx, staffId)
		table.insert(staff, {
			id = staffId,
			level = Actions.levelOf(data, staffId),
			nextPrice = if step then step.price else nil,
			nextStage = if step then step.stage else nil,
			price = Actions.staffPrice(data, ctx, staffId),
			hired = data.staff[staffId] ~= nil,
			on = Actions.onDuty(data, staffId),
		})
	end
	table.sort(staff, function(a, b)
		return a.price < b.price
	end)
	return {
		cash = data.cash,
		reputation = data.reputation,
		items = items,
		cables = cables,
		studios = studios, -- ids, small rooms first
		sites = sites, -- by studio: where it stands, what selling it brings and what it earns
		kinds = kinds, -- what the next studio of each kind costs
		stage = Actions.stageOf(data, ctx),
		styles = styles, -- by studio; empty before they open
		shop = shop,
		staff = staff,
		quests = Quests.view(data, os.time()), -- empty before they begin
		bandsMet = data.bands.met, -- times each special band came
		collection = Collection.list(data.collection), -- gear bought from them, the rarest first
		collectionValue = Collection.value(data.collection),
		priceCut = City.priceCut(data.city), -- shop prices have both already; for the tags in the store
		priceScale = City.scale(data.city),
		moneyScale = Scale.of(data), -- what packs of Cash are multiplied by
		canSetUp = Actions.canSetUp(data, ctx),
		roof = data.roof, -- whether they want to see roofs on their studios
		sound = data.sound, -- what they want to hear (sound/Songs.Mode)
		tutorialDone = data.tutorial.done, -- nothing is sold for Robux before
		perks = perks, -- passes, by key
		boosts = data.boosts, -- seconds of play left, by key
		autoWire = Actions.wiringSpeed(data, ctx, perks) ~= nil,
		city = {
			id = data.city.id,
			moves = data.city.moves,
			equity = data.city.equity,
			bonuses = data.city.bonuses,
			choices = City.choices(data.city),
			needs = City.needs(data.city, Actions.studioCount(data, ctx), data.reputation),
			ready = Actions.canMove(data, ctx),
			gain = City.equityFor(data.city), -- Brand Equity for moving now
		},
	}
end

-- Send the player's current state. Call after every change.
function EconomyService.push(player: Player)
	local data = SaveService.get(player)
	if data then
		local extra = {}
		for _, callback in beforePush do
			for key, value in callback(player, data) or {} do
				extra[key] = value
			end
		end
		local state = snapshot(data, PassService.perksOf(player))
		for key, value in extra do
			state[key] = value
		end
		Net.remote("PlayerState"):FireClient(player, state)
		for _, callback in afterPush do
			task.spawn(callback, player)
		end
	end
end

-- Records a Cash change for analytics (sink = spent, source = earned).
function EconomyService.logCash(
	player: Player,
	spent: boolean,
	amount: number,
	balance: number,
	kind: string,
	sku: string
)
	for _, callback in cashCallbacks do
		callback(player, spent, amount, kind, sku)
	end
	local ok, err = pcall(function()
		AnalyticsService:LogEconomyEvent(
			player,
			if spent then Enum.AnalyticsEconomyFlowType.Sink else Enum.AnalyticsEconomyFlowType.Source,
			"Cash",
			amount,
			balance,
			kind,
			sku
		)
	end)
	if not ok then
		warn("[EconomyService] analytics: " .. tostring(err))
	end
end

function EconomyService.init()
	ctx = Actions.context()
	Net.remote("PlayerState")
	SaveService.onLoaded(function(player)
		EconomyService.push(player)
	end)
end

return EconomyService
