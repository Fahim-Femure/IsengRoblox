--!strict
-- Player actions on save data (M1 wave B): buy, place, unplace, connect, disconnect, and building
-- a studio's signal graph from what is placed. Pure: no Instances, no remotes. Server services call
-- these after validating the request; with admin/Admin and trade/Swap they are the only code that changes a player's data.
local Acoustics = require("../studio/Acoustics")
local Arrange = require("../studio/Arrange")
local Bands = require("../clients/Bands")
local Catalog = require("../signal/Catalog")
local Fame = require("../clients/Fame")
local Cases = require("../cases/Cases")
local City = require("../city/City")
local Collection = require("../collection/Collection")
local Comfort = require("../studio/Comfort")
local Economy = require("../economy/Economy")
local Fit = require("../clients/Fit")
local Graph = require("../signal/Graph")
local Inventory = require("../studio/Inventory")
local Layout = require("../studio/Layout")
local Needs = require("../studio/Needs")
local Quests = require("../quests/Quests")
local Regulars = require("../clients/Regulars")
local Robux = require("../robux/Robux")
local Satisfaction = require("../clients/Satisfaction")
local Scale = require("../economy/Scale")
local Score = require("../signal/Score")
local Site = require("../plot/Site")
local Songs = require("../sound/Songs")
local Stock = require("../studio/Stock")
local Studios = require("../studio/Studios")
local Rent = require("../clients/Rent")
local Style = require("../clients/Style")
local Swap = require("../trade/Swap")
local Types = require("../types")
local Wiring = require("../signal/Wiring")
local decorList = require("../config/decor")
local economyConfig = require("../config/economy")
local shopList = require("../config/shop")
local staffList = require("../config/staff")
local stylesConfig = require("../config/styles")

export type Context = {
	catalog: Types.Catalog,
	shop: { [string]: Types.ShopItem },
	studios: { [string]: Types.StudioDef }, -- the kinds, and any single studio by its id (studio/Studios)
	decor: { [string]: Types.DecorDef },
	staff: { [string]: Types.StaffDef },
	economy: any,
}

export type SavedConnection = { from: Types.PortRef, to: Types.PortRef, cableId: string }

export type ActionError =
	"UNKNOWN_ITEM"
	| "LOCKED"
	| "OTHER_CITY"
	| "ALREADY_OWNED"
	| "NOT_ENOUGH_CASH"
	| "SAVE_FOR_FIRST_CLIENT"
	| "LAST_STUDIO"
	| "FULL"
	| "STUDIO_LOCKED"
	| "NOT_OWNED"
	| "NOT_A_DEVICE"
	| "CABLE_LOCKED"
	| "NEEDS_LOBBY"
	| "NEEDS_BAND_ROOM"
	| "SAME_STYLE"
	| "TOP_LEVEL"
	| "NEEDS_BIGGER_STUDIO"
	| "BUSY"
	| "BAD_STATE"
	| "NOT_ENOUGH_EQUITY"
	| "NOT_READY_TO_MOVE"
	| "NOTHING_LOOSE"
	| "NO_ROOM"
	| "TRADE_SAVING"
	| Collection.ShowError
	| Layout.LayoutError
	| Site.SiteError

local Actions = {}

local function byId<T>(list: { T }): { [string]: T }
	local map = {}
	for _, entry in list do
		map[(entry :: any).id] = entry
	end
	return map
end

local function studioDefs(): { [string]: Types.StudioDef }
	local kinds = {}
	for _, kind in Studios.types do
		kinds[kind.id] = Studios.def(kind.id)
	end
	return setmetatable(kinds, {
		__index = function(_, id: any)
			return if typeof(id) == "string" then Studios.def(id) else nil
		end,
	}) :: any
end

function Actions.context(): Context
	return {
		catalog = Catalog.default(),
		shop = byId(shopList),
		studios = studioDefs(),
		decor = byId(decorList),
		staff = byId(staffList),
		economy = economyConfig,
	}
end

local function studioUnlocked(data: any, studioId: string): boolean
	local s = data.studios[studioId]
	return s ~= nil and s.unlocked == true
end

-- How far the player is: the stage of their largest studio, and at least 2 with two of them.
function Actions.stageOf(data: any, _ctx: Context): number
	return Studios.stage(data.studios)
end

-- The lobby, where people work, comes with the second studio.
function Actions.hasLobby(data: any): boolean
	return Studios.stage(data.studios) >= 2
end

-- How many of something are sold in one go when `count` were asked for: a cable is bought once.
local function amountOf(ctx: Context, item: Types.ShopItem, count: number?): number
	return if item.kind == "cable" then 1 else math.clamp(math.floor(count or 1), 1, ctx.economy.buyMost)
end

-- Price of the next `count` (1) of this shop item together, or nil with the reason it can't be bought.
function Actions.price(data: any, ctx: Context, shopItemId: string, count: number?): (number?, ActionError?)
	local item = ctx.shop[shopItemId]
	if not item then
		return nil, "UNKNOWN_ITEM"
	end
	if item.city and item.city ~= data.city.id then
		return nil, "OTHER_CITY"
	elseif data.reputation < item.minReputation then
		return nil, "LOCKED"
	end
	if item.kind == "cable" then
		if data.cables[item.refId] then
			return nil, "ALREADY_OWNED"
		end
		return Economy.itemCost(item.baseCost * City.scale(data.city), 1, 0, City.priceCut(data.city)), nil
	end
	local owned = Inventory.count(data.inventory, item.refId)
	local base = item.baseCost * City.scale(data.city)
	return Economy.itemsCost(base, item.growth, owned, amountOf(ctx, item, count), City.priceCut(data.city)),
		nil
end

-- Shop ids of the gear the first client needs and the player does not own yet. Empty once a session
-- has been played in this city.
function Actions.neededGear(data: any, ctx: Context): { [string]: boolean }
	local needed = {}
	if data.city.sessions > 0 then
		return needed
	end
	for _, defId in ctx.economy.firstGear do
		if Inventory.count(data.inventory, defId) == 0 then
			for shopId, item in ctx.shop do
				if item.kind == "device" and item.refId == defId then
					needed[shopId] = true
				end
			end
		end
	end
	return needed
end

-- True if spending `cost` on something else would leave too little for the first gear. Nothing earns
-- Cash before the first session, so allowing it would leave the player stuck for good.
local function breaksFirstGear(data: any, ctx: Context, shopItemId: string, cost: number): boolean
	local first, rest = 0, 0 -- the first of this one is needed as well, more of it are not
	for shopId in Actions.neededGear(data, ctx) do
		local price = Actions.price(data, ctx, shopId) or 0
		if shopId == shopItemId then
			first = price
		else
			rest += price
		end
	end
	return data.cash - first >= rest and data.cash - cost < rest
end

-- The player takes a plot. The first time this also hands out the starting Cash (returned).
function Actions.claim(data: any, ctx: Context, plotIndex: number): number
	data.plot = plotIndex
	if data.funded then
		return 0
	end
	data.funded = true
	data.cash += ctx.economy.startingCash
	return ctx.economy.startingCash
end

export type BuyResult = { cost: number, itemId: string?, swapped: number? } -- itemId: the first of them; swapped: cables

-- A better cable takes the place of every plainer one with the same plugs, in all studios: nobody would want it any
-- other way (audit C9). Returns how many.
local function swapCables(data: any, ctx: Context, cableId: string): number
	local new, count = ctx.catalog.cables[cableId], 0
	for _, studio in data.studios do
		for _, conn in studio.connections do
			local old = ctx.catalog.cables[conn.cableId]
			local same = old and old.connectorA == new.connectorA and old.connectorB == new.connectorB
			if same and old.tier < new.tier then
				conn.cableId = cableId
				count += 1
			end
		end
	end
	return count
end

-- Buys `count` (1) of something, all or none.
function Actions.buy(data: any, ctx: Context, shopItemId: string, count: number?): (BuyResult?, ActionError?)
	local cost, err = Actions.price(data, ctx, shopItemId, count)
	if cost == nil then
		return nil, err
	end
	if not Economy.canAfford(data.cash, cost) then
		return nil, "NOT_ENOUGH_CASH"
	end
	if breaksFirstGear(data, ctx, shopItemId, cost) then
		return nil, "SAVE_FOR_FIRST_CLIENT"
	end
	local item = ctx.shop[shopItemId]
	local amount = amountOf(ctx, item, count)
	data.cash -= cost
	data.stats.purchases += amount
	if item.kind == "cable" then
		data.cables[item.refId] = true
		return { cost = cost, itemId = nil, swapped = swapCables(data, ctx, item.refId) }, nil
	end
	local first = Inventory.add(data.inventory, item.refId)
	for _ = 2, amount do
		Inventory.add(data.inventory, item.refId)
	end
	return { cost = cost, itemId = first }, nil
end

-- What the Music Store gives for `count` (1) of these, the last ones bought first: half of what they cost, so buying and
-- selling never earns anything. Nil for what it does not sell.
function Actions.gearValue(data: any, ctx: Context, defId: string, count: number?): number?
	for _, item in ctx.shop do
		if item.refId == defId and item.kind ~= "cable" then
			local n = math.max(1, math.floor(count or 1))
			local before = math.max(0, Inventory.count(data.inventory, defId) - n)
			local base = item.baseCost * City.scale(data.city)
			local cost = Economy.itemsCost(base, item.growth, before, n, City.priceCut(data.city))
			return math.floor(cost * ctx.economy.gearBack)
		end
	end
	return nil
end

-- Sells `count` pieces that stand nowhere (audit C14). Returns the Cash for them. Not before the first session of a city:
-- without the first gear nothing earns.
function Actions.sellGear(data: any, ctx: Context, defId: string, count: number): (number?, ActionError?)
	if data.city.sessions == 0 then
		return nil, "SAVE_FOR_FIRST_CLIENT"
	end
	local loose: { string } = {}
	for itemId, item in data.inventory.items do
		if item.defId == defId and not item.spot then
			table.insert(loose, itemId)
		end
	end
	if count < 1 or #loose < count then
		return nil, "NOT_OWNED"
	end
	local value = Actions.gearValue(data, ctx, defId, count)
	if not value then
		return nil, "UNKNOWN_ITEM"
	end
	for i = 1, count do
		data.inventory.items[loose[i]] = nil
	end
	data.cash += value
	return value, nil
end

-- Studios (D54) --------------------------------------------------------------------

-- What the player pays for the next studio of a kind.
function Actions.studioPrice(data: any, typeId: string): number
	return Studios.price(typeId, Studios.count(data.studios, typeId)) * City.scale(data.city)
end

export type Built = { cost: number, studioId: string }

-- Buys a studio and puts it on the plot: any kind, any number, wherever there is room (plot/Site).
function Actions.build(data: any, ctx: Context, typeId: string, spot: Site.Spot): (Built?, ActionError?)
	if not Studios.type(typeId) then
		return nil, "UNKNOWN_ITEM"
	end
	local cost = Actions.studioPrice(data, typeId)
	local studioId = Studios.nextId(data.studios, typeId)
	if not Studios.def(studioId) then
		return nil, "FULL"
	elseif not Economy.canAfford(data.cash, cost) then
		return nil, "NOT_ENOUGH_CASH"
	elseif breaksFirstGear(data, ctx, "", cost) then
		return nil, "SAVE_FOR_FIRST_CLIENT"
	end
	local ok, problem = Site.check(studioId, spot, Site.list(data.studios))
	if not ok then
		return nil, problem
	end
	data.cash -= cost
	data.stats.purchases += 1
	data.studios[studioId] = { unlocked = true, connections = {}, x = spot.x, z = spot.z, r = spot.r }
	return { cost = cost, studioId = studioId }, nil
end

-- Moves a studio with everything in it. `busy`: a client is in it, or on the way.
function Actions.relocate(
	data: any,
	studioId: string,
	spot: Site.Spot,
	busy: boolean
): (boolean, ActionError?)
	if not studioUnlocked(data, studioId) then
		return false, "STUDIO_LOCKED"
	elseif busy then
		return false, "BUSY"
	end
	local ok, problem = Site.check(studioId, spot, Site.list(data.studios, studioId))
	if not ok then
		return false, problem
	end
	local studio = data.studios[studioId]
	studio.x, studio.z, studio.r = spot.x, spot.z, spot.r
	return true, nil
end

-- What the player gets back for a studio: half of what the last one of its kind cost.
function Actions.sellValue(data: any, studioId: string): number
	local typeId = Studios.typeOf(studioId)
	local last = Studios.price(typeId, Studios.count(data.studios, typeId) - 1)
	return math.floor(last * City.scale(data.city) / 2)
end

-- Sells a studio. The gear in it goes back to the player. Returns the Cash for it.
function Actions.sell(data: any, studioId: string, busy: boolean): (number?, ActionError?)
	if not studioUnlocked(data, studioId) then
		return nil, "STUDIO_LOCKED"
	elseif #Studios.owned(data.studios) < 2 then
		return nil, "LAST_STUDIO"
	elseif busy then
		return nil, "BUSY"
	end
	local value = Actions.sellValue(data, studioId)
	for _, item in data.inventory.items do
		if item.spot and item.spot.studio == studioId then
			item.spot = nil
		end
	end
	data.studios[studioId] = nil
	data.cash += value
	return value, nil
end

-- Whether the player wants to see roofs on their studios. False if that is so already.
function Actions.setRoof(data: any, on: boolean): boolean
	if data.roof == on then
		return false
	end
	data.roof = on
	return true
end

-- What the player wants to hear (sound/Songs.Mode). False if that is so already, or if there is no such choice.
function Actions.setSound(data: any, mode: any): boolean
	if data.sound == mode or not Songs.isMode(mode) then
		return false
	end
	data.sound = mode
	return true
end

-- Staff ----------------------------------------------------------------------------

-- What it costs to hire somebody.
function Actions.staffPrice(data: any, ctx: Context, staffId: string): number
	return ctx.staff[staffId].price * City.scale(data.city)
end

-- Hires somebody for the lobby, for good. Returns the price, or nil with the reason.
function Actions.hire(data: any, ctx: Context, staffId: string): (number?, ActionError?)
	local person = ctx.staff[staffId]
	if not person then
		return nil, "UNKNOWN_ITEM"
	elseif data.staff[staffId] then
		return nil, "ALREADY_OWNED"
	end
	if not Actions.hasLobby(data) then
		return nil, "NEEDS_LOBBY"
	end
	local price = Actions.staffPrice(data, ctx, staffId)
	if not Economy.canAfford(data.cash, price) then
		return nil, "NOT_ENOUGH_CASH"
	end
	data.cash -= price
	data.staff[staffId] = { on = true, level = 1 }
	return price, nil
end

-- Sends hired staff on a break or back to work. False if they are not hired.
function Actions.setDuty(data: any, staffId: string, on: boolean): boolean
	local person = data.staff[staffId]
	if not person then
		return false
	end
	person.on = on
	return true
end

-- 0 before they are hired.
function Actions.levelOf(data: any, staffId: string): number
	local person = data.staff[staffId]
	return if person then person.level else 0
end

-- What somebody gets done at their level (config/staff `work`).
function Actions.workOf(data: any, ctx: Context, staffId: string): number
	return ctx.staff[staffId].work[math.max(1, Actions.levelOf(data, staffId))]
end

-- The next level of somebody who is hired: its price and the studio stage it takes. Nil at the top.
function Actions.nextLevel(data: any, ctx: Context, staffId: string): { price: number, stage: number }?
	local level = Actions.levelOf(data, staffId)
	local step = if level > 0 then ctx.staff[staffId].upgrades[level] else nil
	return if step then { price = step.price * City.scale(data.city), stage = step.stage } else nil
end

-- Trains hired staff to the next level. Returns the price, or nil with the reason.
function Actions.train(data: any, ctx: Context, staffId: string): (number?, ActionError?)
	if not ctx.staff[staffId] then
		return nil, "UNKNOWN_ITEM"
	elseif not data.staff[staffId] then
		return nil, "NOT_OWNED"
	end
	local step = Actions.nextLevel(data, ctx, staffId)
	if not step then
		return nil, "TOP_LEVEL"
	elseif Actions.stageOf(data, ctx) < step.stage then
		return nil, "NEEDS_BIGGER_STUDIO"
	elseif not Economy.canAfford(data.cash, step.price) then
		return nil, "NOT_ENOUGH_CASH"
	end
	data.cash -= step.price
	data.staff[staffId].level += 1
	return step.price, nil
end

function Actions.onDuty(data: any, staffId: string): boolean
	local person = data.staff[staffId]
	return person ~= nil and person.on
end

-- The people who come along from city to city (city/City) are on the job, if they were not already.
local function gatherCrew(data: any)
	for staffId, level in City.crew(data.city) do
		local person = data.staff[staffId]
		if person then
			person.level = math.max(person.level, level)
		else
			data.staff[staffId] = { on = true, level = level }
		end
	end
end

-- Buys the next level of a bonus that stays for good. It counts at once. Returns the Brand Equity it cost.
function Actions.buyBonus(data: any, bonusId: string): (number?, ActionError?)
	if not City.isBonus(bonusId) then
		return nil, "UNKNOWN_ITEM"
	end
	local cost = City.nextCost(data.city, bonusId)
	if not cost then
		return nil, "TOP_LEVEL"
	elseif data.city.equity < cost then
		return nil, "NOT_ENOUGH_EQUITY"
	end
	local before = City.startCash(data.city)
	data.city.equity -= cost
	data.city.bonuses[bonusId] = City.level(data.city, bonusId) + 1
	data.cash += City.startCash(data.city) - before
	gatherCrew(data)
	return cost, nil
end

-- The Cash in a pack: it grows with what the player earns, or it would be worth nothing after a while.
function Actions.packCash(data: any, productKey: string): number
	local product = Robux.get(productKey)
	return (product and product.cash or 0) * Scale.of(data)
end

-- What a product bought for Robux brings (config/robux). Once per call: robux/Receipts sees to it that a
-- purchase calls it once. Never yields. `chance`: 0 to 1, for an Encore case; the second value is what was in it.
function Actions.grantProduct(data: any, productKey: string, chance: number?): (boolean, string?)
	local product = Robux.get(productKey)
	if not product then
		return false, nil
	end
	if product.case then
		local itemId = Cases.open(data.cases, product.case, chance or 0)
		if not itemId then -- they have all twelve: nobody pays for nothing
			data.cash += Actions.packCash(data, "cash_large")
		end
		return true, itemId
	end
	data.cash += Actions.packCash(data, productKey)
	if product.minutes then
		data.boosts[productKey] = (data.boosts[productKey] or 0) + product.minutes * 60
	end
	return true, nil
end

-- Runs the boosts down while the player plays. Returns the ones that ended.
function Actions.tickBoosts(data: any, seconds: number): { string }
	local over = {}
	for key, left in data.boosts do
		if left > seconds then
			data.boosts[key] = left - seconds
		else
			table.insert(over, key)
		end
	end
	for _, key in over do
		data.boosts[key] = nil
	end
	return over
end

-- Cables per second that somebody else plugs in for the player: the technician, or the Auto-Patch pass once
-- the first session has taught them how. Nil if they do it themselves.
function Actions.wiringSpeed(data: any, ctx: Context, perks: Robux.Perks): number?
	if perks.autopatch and data.stats.sessions > 0 then
		local work = ctx.staff.technician.work
		return work[#work]
	end
	return if Actions.onDuty(data, "technician") then Actions.workOf(data, ctx, "technician") else nil
end

function Actions.studioCount(data: any, _ctx: Context): number
	return #Studios.owned(data.studios)
end

function Actions.canMove(data: any, ctx: Context): boolean
	return City.isReady(data.city, Actions.studioCount(data, ctx), data.reputation)
end

-- Why the player cannot move to this city now, nil if they can.
function Actions.moveProblem(data: any, ctx: Context, cityId: string): ActionError?
	if not table.find(City.choices(data.city), cityId) then
		return "UNKNOWN_ITEM"
	elseif Swap.isBusy(data) then
		return "TRADE_SAVING" -- the Cash on its way is that of this city
	elseif not Actions.canMove(data, ctx) then
		return "NOT_READY_TO_MOVE"
	end
	return nil
end

-- What somebody begins a city with.
function Actions.startingCash(data: any, ctx: Context): number
	return ctx.economy.startingCash * City.scale(data.city) + City.startCash(data.city)
end

-- Leaves for another city (GDD 6): studios, gear, cables, staff, Cash, reputation, quests and regulars are gone, and
-- the player starts over with the Cash everybody starts with. Brand Equity and bonuses, the collection, who
-- they have met and what they did in all stay. Returns the Brand Equity earned.
function Actions.move(data: any, ctx: Context, cityId: string): (number?, ActionError?)
	local problem = Actions.moveProblem(data, ctx, cityId)
	if problem then
		return nil, problem
	end
	local unclaimed = Quests.close(data)
	local gained = City.equityFor(data.city)
	data.city.equity += gained
	data.city.id = cityId
	data.city.moves += 1
	data.city.sessions, data.city.revenue = 0, 0
	data.studios = {} -- the first Garage Booth costs nothing (config/studios)
	data.inventory = Inventory.new()
	data.cables = {}
	for _, cableId in ctx.economy.starterCables do
		data.cables[cableId] = true
	end
	data.staff = {}
	data.regulars = Regulars.new()
	data.reputation = 0
	data.cash = Actions.startingCash(data, ctx) + unclaimed
	gatherCrew(data)
	return gained, nil
end

-- What a special band asks this player for its gear; nil if it is no such band.
function Actions.bandGearCost(data: any, bandId: string): number?
	local grade = Bands.gradeOf(bandId)
	if not grade then
		return nil
	end
	local price = if data.collection.started then grade.price else grade.firstPrice or grade.price
	return price * Scale.of(data)
end

-- The same, or nil with the reason it cannot be bought.
function Actions.bandGearPrice(data: any, bandId: string): (number?, ActionError?)
	local cost = Actions.bandGearCost(data, bandId)
	if not cost then
		return nil, "UNKNOWN_ITEM"
	elseif not Economy.canAfford(data.cash, cost) then
		return nil, "NOT_ENOUGH_CASH"
	end
	return cost, nil
end

-- Buys a piece of band gear with a number that nobody else has (collection/Deal). Returns its key.
function Actions.buyBandGear(data: any, bandId: string, serial: number, time: number): (string?, ActionError?)
	local price, err = Actions.bandGearPrice(data, bandId)
	if not price then
		return nil, err
	end
	local key = Collection.add(data.collection, bandId, serial, time)
	if not key then
		return nil, "ALREADY_OWNED"
	end
	data.cash -= price
	return key, nil
end

-- Puts a piece on a pedestal in front of the plot: `slot`, 0 to take it down, nil for the first free one.
function Actions.display(data: any, key: string, slot: number?): (boolean, ActionError?)
	if slot == 0 then
		if Collection.hide(data.collection, key) then
			return true, nil
		end
		return false, "NOT_OWNED"
	end
	return Collection.show(data.collection, key, slot)
end

-- What the studio is known for (config/styles), nil before the player chose.
function Actions.styleOf(data: any, studioId: string): string?
	local studio = data.studios[studioId]
	return if studio then studio.style else nil
end

function Actions.stylesOpen(data: any, ctx: Context): boolean
	return Actions.stageOf(data, ctx) >= stylesConfig.unlockStage
end

-- Cash for giving this studio a style now: nothing the first time.
function Actions.styleCost(data: any, ctx: Context, studioId: string): number
	if not Actions.styleOf(data, studioId) then
		return 0
	end
	local share = Style.switchCost(ctx.studios[studioId].price)
	return math.max(share * City.scale(data.city), stylesConfig.switchMin * Scale.of(data))
end

-- Gives a studio a style. `busy`: a client is in it, who came for what it is known for now. Returns the
-- price, or nil with the reason.
function Actions.setStyle(
	data: any,
	ctx: Context,
	studioId: string,
	styleId: string,
	busy: boolean
): (number?, ActionError?)
	if not ctx.studios[studioId] or not studioUnlocked(data, studioId) then
		return nil, "STUDIO_LOCKED"
	elseif not Style.get(styleId) then
		return nil, "UNKNOWN_ITEM"
	elseif not Actions.stylesOpen(data, ctx) then
		return nil, "NEEDS_BAND_ROOM"
	elseif Actions.styleOf(data, studioId) == styleId then
		return nil, "SAME_STYLE"
	elseif busy then
		return nil, "BUSY"
	end
	local cost = Actions.styleCost(data, ctx, studioId)
	if not Economy.canAfford(data.cash, cost) then
		return nil, "NOT_ENOUGH_CASH"
	end
	data.cash -= cost
	data.studios[studioId].style = styleId
	return cost, nil
end

-- The archetypes that like one of the player's studios, or the city.
function Actions.drawn(data: any, archetypes: { Types.Archetype }): { [string]: boolean }
	local set = {}
	for studioId, studio in data.studios do
		for _, archetype in archetypes do
			if studio.unlocked and Style.isLiked(Actions.styleOf(data, studioId), archetype.id) then
				set[archetype.id] = true
			end
		end
	end
	local city = City.get(data.city.id)
	for _, id in if city then city.likes else {} do
		set[id] = true
	end
	return set
end

local function touches(conn: SavedConnection, deviceId: string): boolean
	return conn.from.deviceId == deviceId or conn.to.deviceId == deviceId
end

local function unplugAll(data: any, studioId: string, itemId: string)
	local studio = data.studios[studioId]
	if not studio then
		return
	end
	local kept = {}
	for _, conn in studio.connections do
		if not touches(conn, itemId) then
			table.insert(kept, conn)
		end
	end
	studio.connections = kept
end

-- Items in a studio as Layout sees them, without `exceptId`.
local function gearIn(data: any, studioId: string, exceptId: string?): { Layout.Placed }
	local list = {}
	for _, placed in Inventory.placedIn(data.inventory, studioId) do
		if placed.itemId ~= exceptId then
			table.insert(list, { defId = placed.defId, spot = placed.spot })
		end
	end
	return list
end

-- Put an owned item somewhere in a studio, or move it (D36). Its cables stay plugged in while it stays
-- in the same studio.
function Actions.place(
	data: any,
	ctx: Context,
	itemId: string,
	studioId: string,
	x: number,
	z: number,
	turn: number
): (boolean, ActionError?)
	local studio = ctx.studios[studioId]
	if not studio or not studioUnlocked(data, studioId) then
		return false, "STUDIO_LOCKED"
	end
	local item = data.inventory.items[itemId]
	if not item then
		return false, "NOT_OWNED"
	end
	if not (ctx.catalog.devices[item.defId] or ctx.decor[item.defId]) then
		return false, "UNKNOWN_ITEM"
	end
	local spot = Layout.fit(studio, item.defId, { x = x, z = z, r = turn })
	local ok, err = Layout.check(studio, item.defId, spot, gearIn(data, studioId, itemId))
	if not ok then
		return false, err
	end
	if item.spot and item.spot.studio ~= studioId then
		unplugAll(data, item.spot.studio, itemId)
	end
	item.spot = { studio = studioId, x = spot.x, z = spot.z, r = spot.r }
	return true, nil
end

-- Places the first gear that the player owns and has not placed, for whoever would rather get on with
-- the first client. Only before the first session in a city. Returns how many items were placed.
function Actions.setUp(data: any, ctx: Context): (number?, ActionError?)
	local spots = ctx.economy.firstSpots
	local studio = Studios.owned(data.studios)[1]
	local count = 0
	for _, defId in if studio and data.city.sessions == 0 then ctx.economy.firstGear else {} do
		local loose: string? = nil
		local standing = false
		for itemId, item in data.inventory.items do
			if item.defId == defId then
				standing = standing or item.spot ~= nil
				-- The oldest copy, so that the result does not depend on the order of the table.
				if loose == nil or Inventory.numberOf(itemId) < Inventory.numberOf(loose) then
					loose = itemId
				end
			end
		end
		if loose and not standing then
			local at = spots[defId]
			local wish = { x = at[1], z = at[2], r = 0 }
			local spot = Layout.nearest(studio, defId, wish, gearIn(data, studio.id, nil))
			if spot and Actions.place(data, ctx, loose, studio.id, spot.x, spot.z, spot.r) then
				count += 1
			end
		end
	end
	if count == 0 then
		return nil, "BAD_STATE"
	end
	return count, nil
end

export type PlacedAll = { placed: number, left: number } -- left: found no room

-- The oldest first.
local function byNumber(itemIds: { string })
	table.sort(itemIds, function(a, b)
		return Inventory.numberOf(a) < Inventory.numberOf(b)
	end)
end

-- Puts these pieces into a studio, next to `placed` that were put there before.
local function putAll(
	data: any,
	ctx: Context,
	studio: Types.StudioDef,
	loose: { string },
	placed: number
): (PlacedAll?, ActionError?)
	byNumber(loose)
	local defIds = {}
	for i = 1, math.min(#loose, ctx.economy.placeMost) do
		defIds[i] = data.inventory.items[loose[i]].defId
	end
	local left = #loose
	for i, spot in Arrange.spots(studio, defIds, gearIn(data, studio.id, nil)) do
		if Actions.place(data, ctx, loose[i], studio.id, spot.x, spot.z, spot.r) then
			placed += 1
			left -= 1
		end
	end
	if placed == 0 then
		return nil, "NO_ROOM"
	end
	return { placed = placed, left = left }, nil
end

-- Puts everything from the inventory into a studio (studio/Arrange), or only what is in one section of it
-- (config/gearSections). What stands there stays where it is.
function Actions.placeAll(
	data: any,
	ctx: Context,
	studioId: string,
	sectionId: string?
): (PlacedAll?, ActionError?)
	local studio = ctx.studios[studioId]
	if not studio or not studioUnlocked(data, studioId) then
		return nil, "STUDIO_LOCKED"
	end
	local placed = 0
	-- The first gear has spots of its own, where its cables are short.
	if not sectionId and Studios.owned(data.studios)[1].id == studioId and Actions.canSetUp(data, ctx) then
		placed = Actions.setUp(data, ctx) or 0
	end
	local loose: { string } = {}
	for itemId, item in data.inventory.items do
		local known = ctx.catalog.devices[item.defId] or ctx.decor[item.defId]
		if known and not item.spot and (sectionId == nil or Stock.sectionOf(item.defId) == sectionId) then
			table.insert(loose, itemId)
		end
	end
	if #loose == 0 and placed == 0 then
		return nil, "NOTHING_LOOSE"
	end
	return putAll(data, ctx, studio, loose, placed)
end

-- The same with only what the studio still lacks for the client it is meant for (studio/Needs).
function Actions.fill(data: any, ctx: Context, studioId: string): (PlacedAll?, ActionError?)
	local studio = ctx.studios[studioId]
	if not studio or not studioUnlocked(data, studioId) then
		return nil, "STUDIO_LOCKED"
	end
	local ids: { string }, defIds: { string } = {}, {}
	for itemId, item in data.inventory.items do
		if ctx.catalog.devices[item.defId] and not item.spot then
			table.insert(ids, itemId)
		end
	end
	byNumber(ids)
	for i, itemId in ids do
		defIds[i] = data.inventory.items[itemId].defId
	end
	local archetype = Needs.clientOf(studio)
	local loose: { string } = {}
	for _, i in if archetype then Needs.choose(Actions.placedDefs(data, studioId), defIds, archetype) else {} do
		table.insert(loose, ids[i])
	end
	if #loose == 0 then
		return nil, "NOTHING_LOOSE"
	end
	return putAll(data, ctx, studio, loose, 0)
end

-- Take an item back into the player's gear, unplugging its cables. Returns the studio it stood in.
function Actions.unplace(data: any, _ctx: Context, itemId: string): string?
	local item = data.inventory.items[itemId]
	local spot = item and item.spot
	if not spot then
		return nil
	end
	item.spot = nil
	unplugAll(data, spot.studio, itemId)
	return spot.studio
end

-- Plug every powered device into a free strip socket (D27 K2 auto power). Not saved.
local function autoPower(graph: Types.Graph)
	for _, deviceId in graph.deviceOrder do
		if not Graph.isPowered(graph, deviceId) then
			local def = Graph.getDef(graph, deviceId) :: Types.DeviceDef
			local powerIn: string? = nil
			for _, port in def.ports do
				if port.signalClass == "POWER" and port.direction == "in" then
					powerIn = port.id
				end
			end
			if powerIn then
				for _, stripId in graph.deviceOrder do
					local stripDef = Graph.getDef(graph, stripId) :: Types.DeviceDef
					if stripDef.kind == "power" then
						local done = false
						for _, socket in stripDef.ports do
							local r = Wiring.connect(
								graph,
								{ deviceId = stripId, portId = socket.id },
								{ deviceId = deviceId, portId = powerIn },
								"power_cord"
							)
							if r.ok then
								done = true
								break
							end
						end
						if done then
							break
						end
					end
				end
			end
		end
	end
end

-- The studio's live signal graph: placed devices (device id = inventory item id) and saved cables.
-- Saved cables that no longer pass the rules are dropped from the save.
function Actions.buildGraph(data: any, ctx: Context, studioId: string): Types.Graph
	local graph = Graph.new(ctx.catalog)
	for _, placed in Inventory.placedIn(data.inventory, studioId) do
		if ctx.catalog.devices[placed.defId] then
			Graph.addDevice(graph, placed.itemId, placed.defId)
		end
	end
	local studio = data.studios[studioId]
	if studio then
		local kept = {}
		for _, conn in studio.connections do
			local r = Wiring.connect(graph, conn.from, conn.to, conn.cableId)
			if r.ok then
				table.insert(kept, conn)
			end
		end
		studio.connections = kept
	end
	if ctx.economy.autoPower then
		autoPower(graph)
	end
	return graph
end

-- Connect two ports in a studio with an unlocked cable. Saves the cable on success.
function Actions.connect(
	data: any,
	ctx: Context,
	studioId: string,
	a: Types.PortRef,
	b: Types.PortRef,
	cableId: string
): (Types.CheckResult?, ActionError?)
	if not studioUnlocked(data, studioId) then
		return nil, "STUDIO_LOCKED"
	end
	if not data.cables[cableId] then
		return nil, "CABLE_LOCKED"
	end
	local graph = Actions.buildGraph(data, ctx, studioId)
	local before = #graph.connections
	local result = Wiring.connect(graph, a, b, cableId)
	if result.ok then
		local conn = graph.connections[before + 1]
		table.insert(data.studios[studioId].connections, {
			from = { deviceId = conn.from.deviceId, portId = conn.from.portId },
			to = { deviceId = conn.to.deviceId, portId = conn.to.portId },
			cableId = cableId,
		})
	end
	return result, nil
end

-- Remove the saved cable on this port, if any.
function Actions.disconnect(data: any, studioId: string, ref: Types.PortRef): boolean
	local studio = data.studios[studioId]
	if not studio then
		return false
	end
	for index, conn in studio.connections do
		if
			(conn.from.deviceId == ref.deviceId and conn.from.portId == ref.portId)
			or (conn.to.deviceId == ref.deviceId and conn.to.portId == ref.portId)
		then
			table.remove(studio.connections, index)
			return true
		end
	end
	return false
end

-- What the room does for the signal (studio/Acoustics); 1 = nothing.
function Actions.roomFactor(data: any, ctx: Context, studioId: string): number
	return Acoustics.factor(ctx.studios[studioId], gearIn(data, studioId, nil))
end

-- How well a studio is wired for these needs, room included.
function Actions.evaluate(
	data: any,
	ctx: Context,
	studioId: string,
	requirement: Types.ClientRequirement
): Types.Evaluation
	local graph = Actions.buildGraph(data, ctx, studioId)
	return Score.evaluate(graph, requirement, { roomFactor = Actions.roomFactor(data, ctx, studioId) })
end

-- Devices placed in a studio, as def ids (for Satisfaction.canServe).
function Actions.placedDefs(data: any, studioId: string): { string }
	local list = {}
	for _, placed in Inventory.placedIn(data.inventory, studioId) do
		table.insert(list, placed.defId)
	end
	return list
end

-- True once every piece of the first gear stands in a studio: it can take its first client.
function Actions.firstGearPlaced(data: any, ctx: Context): boolean
	for _, defId in ctx.economy.firstGear do
		local found = false
		for _, item in data.inventory.items do
			found = found or (item.defId == defId and item.spot ~= nil)
		end
		if not found then
			return false
		end
	end
	return true
end

-- Whether clients come to this player. Their very first one waits for the whole first set (the tutorial); in a
-- city they moved to, somebody comes as soon as a studio can take them. `servable`: Actions.servable.
function Actions.isOpen(data: any, ctx: Context, servable: { [string]: boolean }): boolean
	if data.stats.sessions == 0 then
		return Actions.firstGearPlaced(data, ctx)
	end
	return data.city.sessions > 0 or next(servable) ~= nil
end

-- Whether Actions.setUp has something to do: before the first session in a city.
function Actions.canSetUp(data: any, ctx: Context): boolean
	return data.city.sessions == 0
		and next(data.studios) ~= nil
		and next(Actions.neededGear(data, ctx)) == nil
		and not Actions.firstGearPlaced(data, ctx)
end

-- True when every device the client needs has a complete path to the output.
function Actions.isReady(evaluation: Types.Evaluation): boolean
	for _, item in evaluation.items do
		if not (item.path and item.path.complete) then
			return false
		end
	end
	return #evaluation.items > 0
end

-- True when at least one of them reaches the output.
function Actions.isHeard(evaluation: Types.Evaluation): boolean
	for _, item in evaluation.items do
		if item.path and item.path.complete then
			return true
		end
	end
	return false
end

export type Settlement = {
	pay: number,
	reputationDelta: number, -- the change that really happened (reputation stops at 0)
	satisfaction: number,
	tier: string,
	signalFit: number,
	equipmentFit: number,
	environmentFit: number,
	remark: Satisfaction.Remark,
	regular: number?, -- they are this much of a regular from now on (clients/Regulars)
}

-- Pays a finished session (GDD 4.2, 7.2): satisfaction from the studio's evaluation for this
-- archetype (as clients/Style gives it) and the studio's comfort, then Cash, reputation (never below 0)
-- and stats. `perks`: the passes the player has now (robux/Robux). They and boosts bring Cash, but neither
-- reputation nor anything towards Brand Equity. The instruments out of Encore cases bring reputation, and only that.
-- `npcId`: who speaks for the client, nil for a special band; whoever knows the player pays more.
function Actions.settle(
	data: any,
	ctx: Context,
	archetype: Types.Archetype,
	evaluation: Types.Evaluation,
	comfort: number,
	perks: Robux.Perks?,
	npcId: string?
): Settlement
	local r = Satisfaction.evaluate(evaluation, archetype, comfort, ctx.economy)
	local basePay = archetype.basePay
		* (1 + Style.overshoot(archetype, evaluation.signalScore))
		* (1 + Rent.played(evaluation))
		* (1 + Regulars.pay(Regulars.rank(data.regulars, npcId)))
		* City.scale(data.city)
	local mods: Economy.PayoutMods = { prestige = City.payBonus(data.city) }
	local earned = Economy.payout(basePay, r.satisfaction, ctx.economy.satisfactionMult, mods)
	mods.pass = Robux.payShare(perks or {}, data.boosts)
	local pay = Economy.payout(basePay, r.satisfaction, ctx.economy.satisfactionMult, mods)
	local before = data.reputation
	data.cash += pay
	local change = Fame.of(archetype, r.tier, ctx.economy)
	if change > 0 then
		change += City.moreReputation(data.city, change, Cases.reputation(data.cases.owned))
	end
	data.reputation = math.max(0, before + change)
	data.stats.sessions += 1
	data.stats.revenue += pay
	data.city.sessions += 1
	data.city.revenue += earned
	local risen = if npcId and r.tier == "bonus" then Regulars.note(data.regulars, npcId) else nil
	return {
		pay = pay,
		reputationDelta = data.reputation - before,
		satisfaction = r.satisfaction,
		tier = r.tier,
		signalFit = r.signalFit,
		equipmentFit = r.equipmentFit,
		environmentFit = r.environmentFit,
		remark = Satisfaction.remark(r, ctx.economy.weights),
		regular = risen,
	}
end

-- The archetypes a free studio of the player is fit for (clients/Fit), or any studio if all are taken.
-- `busy`: the studios with a client in them, by id.
function Actions.servable(
	data: any,
	archetypes: { Types.Archetype },
	busy: { [string]: any }
): { [string]: boolean }
	local set = {}
	local anyFree = false
	for studioId, studio in data.studios do
		anyFree = anyFree or (studio.unlocked and not busy[studioId])
	end
	for studioId, studio in data.studios do
		if studio.unlocked and not (anyFree and busy[studioId]) then
			local defIds = Actions.placedDefs(data, studioId)
			for _, archetype in archetypes do
				if Fit.check(defIds, archetype) == "OK" then
					set[archetype.id] = true
				end
			end
		end
	end
	return set
end

-- Whose needs a studio without a client shows: the best paying one it is ready to take, or the one it is
-- meant for as long as there is none.
function Actions.guideFor(
	data: any,
	ctx: Context,
	studioId: string,
	archetypes: { Types.Archetype }
): Types.Archetype
	local defIds = Actions.placedDefs(data, studioId)
	local style = Actions.styleOf(data, studioId)
	local guide: Types.Archetype, best: Types.Archetype? = archetypes[1], nil
	for _, plain in archetypes do
		local archetype = Style.apply(plain, style, studioId)
		if archetype.id == ctx.studios[studioId].guide then
			guide = archetype
		end
		if
			data.reputation >= archetype.minReputation
			and (best == nil or archetype.basePay > best.basePay)
			and Fit.check(defIds, archetype) == "OK"
		then
			best = archetype
		end
	end
	return best or guide
end

-- Comfort points of the decor placed in a studio (GDD 4.2 environmentFit).
function Actions.comfort(data: any, _ctx: Context, studioId: string): number
	return Comfort.of(Actions.placedDefs(data, studioId))
end

return Actions
