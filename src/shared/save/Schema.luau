--!strict
-- Player save data, version 12 (GDD 4.3, 12.3, 16.3, D35, D36, D38, D47, D54, D56, D57, D63, D71, D77). `template()` is a fresh player; `migrate(raw)` turns
-- whatever the data store returned into valid current data, or refuses data from a newer version
-- so an older server never overwrites it.
local Achievements = require("../collection/Achievements")
local Cases = require("../cases/Cases")
local Charts = require("../collection/Charts")
local City = require("../city/City")
local Collection = require("../collection/Collection")
local Encore = require("../clients/Encore")
local Inventory = require("../studio/Inventory")
local Layout = require("../studio/Layout")
local Money = require("../economy/Money")
local Quests = require("../quests/Quests")
local Receipts = require("../robux/Receipts")
local Regulars = require("../clients/Regulars")
local Robux = require("../robux/Robux")
local Site = require("../plot/Site")
local Songs = require("../sound/Songs")
local Studios = require("../studio/Studios")
local Style = require("../clients/Style")
local Swap = require("../trade/Swap")
local economy = require("../config/economy")
local legacySlots = require("./legacySlots")
local plot = require("../config/plot")
local staffList = require("../config/staff")

export type StudioSave = {
	unlocked: boolean,
	connections: { any },
	style: string?, -- (version 4)
	x: number, -- where it stands on the plot (plot/Site; version 6)
	z: number,
	r: number,
}

export type Data = {
	version: number,
	cash: number,
	reputation: number,
	studios: { [string]: StudioSave }, -- by id (studio/Studios); empty until the first one is built
	inventory: Inventory.Inventory,
	cables: { [string]: boolean },
	tutorial: { done: boolean },
	stats: {
		sessions: number,
		revenue: number,
		purchases: number,
		accepted: number,
		seconds: number, -- played, in all sessions together (version 4)
	},
	plot: number?, -- the plot the player chose last (0-based); nil = has not chosen yet
	funded: boolean, -- the starting Cash was handed out
	staff: { [string]: { on: boolean, level: number } }, -- who is hired; on = not on a break (version 4)
	quests: Quests.State, -- (version 4)
	bands: Encore.State, -- when special bands come, and who has been here (version 5)
	collection: Collection.State, -- the gear they sold, and what is on show (version 5)
	city: City.State, -- where the player is, and what stays when they move (version 5)
	boosts: Robux.Boosts, -- bought, seconds left of each (version 5)
	receipts: { string }, -- purchases paid out already, the newest last (version 5)
	cases: Cases.State, -- what came out of the Encore cases, and what is on the stage (version 7)
	roof: boolean, -- whether they want to see roofs on their studios (version 9)
	trades: Swap.State, -- with other players: what is held right now, and today's share (version 10)
	regulars: Regulars.State, -- who comes back because they liked it here, in this city (version 11)
	achieved: Achievements.State, -- what they can be proud of (version 11)
	week: Charts.Week, -- sessions this week, for the board in the park (version 11)
	sound: Songs.Mode, -- what they want to hear (version 12)
}

local CURRENT_VERSION = 12
local MAX_CASH = Money.MOST -- far above any legitimate balance; a guard against corrupted values

local Schema = {}
Schema.CURRENT_VERSION = CURRENT_VERSION

function Schema.template(): Data
	local cables: { [string]: boolean } = {}
	for _, cableId in economy.starterCables do
		cables[cableId] = true
	end
	return {
		version = CURRENT_VERSION,
		cash = 0,
		reputation = 0,
		studios = {},
		inventory = Inventory.new(),
		cables = cables,
		tutorial = { done = false },
		stats = { sessions = 0, revenue = 0, purchases = 0, accepted = 0, seconds = 0 },
		plot = nil,
		funded = false,
		staff = {},
		quests = Quests.new(),
		bands = Encore.new(),
		collection = Collection.new(),
		city = City.new(),
		boosts = {},
		receipts = {},
		cases = Cases.new(),
		roof = true,
		trades = Swap.new(),
		regulars = Regulars.new(),
		achieved = Achievements.new(),
		week = Charts.new(),
		sound = "all",
	}
end

local function number(value: any, fallback: number, minimum: number, maximum: number): number
	if typeof(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.clamp(value, minimum, maximum)
end

local function isMap(value: any): boolean
	return typeof(value) == "table"
end

-- Version 0 = an early draft shape: { money = n, rep = n } (kept so migration has a tested path).
local function from0(raw: any): any
	return { version = 1, cash = raw.money, reputation = raw.rep, tutorial = { done = true } }
end

-- Version 1 gave every new player a furnished studio. Someone who never finished a session starts
-- over with the new opening; everyone else keeps what they have.
local function playedInV1(raw: any): boolean
	local tutorialDone = isMap(raw.tutorial) and raw.tutorial.done == true
	return tutorialDone or (isMap(raw.stats) and number(raw.stats.sessions, 0, 0, 1e12) > 0)
end

-- The studios of a save, each on its spot. Before version 6 there was one of each kind at most, on a place of
-- its own, and the Garage Booth came with the plot. A spot that is not allowed (any more) becomes the nearest
-- free one.
local function readStudios(raw: any, version: number): { [string]: StudioSave }
	local found: { [string]: any } = {}
	local ids = {}
	for id, s in if isMap(raw) then raw else {} do
		if typeof(id) == "string" and isMap(s) and s.unlocked == true and Studios.def(id) then
			found[id] = s
			table.insert(ids, id)
		end
	end
	if version < 6 and not found.garage_booth then
		found.garage_booth = {}
		table.insert(ids, "garage_booth")
	end
	local studios: { [string]: StudioSave } = {}
	for _, id in Studios.sorted(ids) do
		local s = found[id]
		local wish = Site.read(id, s) or (plot.usual :: any)[Studios.typeOf(id)]
		local spot = Site.nearest(id, wish, Site.list(studios)) or wish
		studios[id] = {
			unlocked = true,
			connections = if isMap(s.connections) then s.connections else {},
			style = if typeof(s.style) == "string" and Style.get(s.style) then s.style else nil,
			x = spot.x,
			z = spot.z,
			r = spot.r,
		}
	end
	return studios
end

-- The studios were smaller before version 8: x, z, and where the control room ended.
local SMALLER: { [string]: { number } } = {
	garage_booth = { 24, 24, 0 },
	practice_room = { 28, 24, 0 },
	band_room = { 32, 28, 0 },
	recording_studio = { 40, 32, 12 },
	pro_studio = { 48, 36, 13 },
}

-- Where something in a smaller studio stands in the larger one: as far from the middle as before, and what hung on a
-- wall hangs on it again.
local function moveOut(defId: string, x: number, z: number, studio: any): (number, number)
	local old = SMALLER[studio.typeId]
	local wide, deep = studio.size[1] - old[1], studio.size[2] - old[2]
	if Layout.isWallItem(defId) then
		return if x > old[1] / 2 then x + wide else x, if z > old[2] - 2 then z + deep else z
	end
	return x + wide / 2, if z > old[3] then z + (studio.control or old[3]) - old[3] else z
end

-- A saved position, or nil if it is not one inside a studio of this player.
local function readSpot(
	raw: any,
	studios: { [string]: StudioSave },
	defId: string,
	version: number
): Inventory.Spot?
	local studio = isMap(raw)
		and typeof(raw.studio) == "string"
		and studios[raw.studio]
		and Studios.def(raw.studio)
	if not studio then
		return nil
	end
	local x, z = number(raw.x, -1, -1, 1e6), number(raw.z, -1, -1, 1e6)
	if x < 0 or z < 0 or x > studio.size[1] or z > studio.size[2] then
		return nil
	end
	if version < 8 then
		x, z = moveOut(defId, x, z, studio)
	end
	return { studio = raw.studio, x = x, z = z, r = number(raw.r, 0, 0, 359) }
end

-- Version 2 had fixed slots: "studio/slot" on the item and in a map the other way round. The gear stays
-- where its slot was, or as near as the rules for free placement allow; what finds no room goes back
-- to the player's gear.
local function placeFromSlots(inv: Inventory.Inventory, rawItems: any, slots: any)
	local ids = {}
	for id in inv.items do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local key = rawItems[id].slot
		local at = if typeof(key) == "string" and slots[key] == id then legacySlots[key] else nil
		local studioId = if at then string.match(key, "^(.-)/") else nil
		local studio = studioId and Studios.def(studioId)
		if at and studioId and studio then
			local others = {}
			for _, placed in Inventory.placedIn(inv, studioId) do
				table.insert(others, { defId = placed.defId, spot = placed.spot })
			end
			local item = inv.items[id]
			local spot = Layout.nearest(studio, item.defId, { x = at[1], z = at[2], r = 0 }, others)
			if spot then
				item.spot = { studio = studioId, x = spot.x, z = spot.z, r = spot.r }
			end
		end
	end
end

-- Returns (data, nil) or (nil, "FUTURE_VERSION").
function Schema.migrate(raw: any): (Data?, string?)
	if not isMap(raw) then
		return Schema.template(), nil
	end
	local version = if typeof(raw.version) == "number" then raw.version else 0
	if version > CURRENT_VERSION then
		return nil, "FUTURE_VERSION"
	end
	if version < 1 then
		raw = from0(raw)
	end
	if version < 2 and not playedInV1(raw) then
		return Schema.template(), nil
	end

	local fresh = Schema.template()
	local data: Data = {
		version = CURRENT_VERSION,
		cash = math.floor(number(raw.cash, fresh.cash, 0, MAX_CASH)),
		reputation = math.floor(number(raw.reputation, 0, 0, MAX_CASH)),
		studios = readStudios(raw.studios, version),
		inventory = fresh.inventory,
		cables = fresh.cables,
		tutorial = fresh.tutorial,
		stats = fresh.stats,
		plot = nil,
		funded = false,
		staff = fresh.staff,
		quests = Quests.restore(raw.quests),
		bands = Encore.restore(raw.bands),
		collection = Collection.restore(raw.collection),
		city = City.new(),
		boosts = Robux.restoreBoosts(raw.boosts),
		receipts = Robux.restoreReceipts(raw.receipts, Receipts.KEEP),
		cases = Cases.restore(raw.cases),
		roof = raw.roof ~= false,
		trades = Swap.restore(raw.trades),
		regulars = Regulars.restore(raw.regulars),
		achieved = Achievements.restore(raw.achieved),
		week = Charts.restore(raw.week),
		sound = if Songs.isMode(raw.sound) then raw.sound else "all",
	}

	local inv = raw.inventory
	if isMap(inv) and isMap(inv.items) then
		local items: { [string]: Inventory.Item } = {}
		for id, item in inv.items do
			if typeof(id) == "string" and isMap(item) and typeof(item.defId) == "string" then
				items[id] =
					{ defId = item.defId, spot = readSpot(item.spot, data.studios, item.defId, version) }
			end
		end
		local loaded: Inventory.Inventory = {
			items = items,
			nextId = math.floor(number(inv.nextId, 1, 1, 1e9)),
		}
		-- nextId must stay above every existing "iN" id so new items never reuse one.
		for id in items do
			local n = tonumber(string.match(id, "^i(%d+)$"))
			if n and n >= loaded.nextId then
				loaded.nextId = n + 1
			end
		end
		if version < 3 and isMap(inv.slots) then
			placeFromSlots(loaded, inv.items, inv.slots)
		end
		data.inventory = loaded
		-- A save whose gear was lost gets the starting Cash again, or it could never earn.
		data.funded = version < 2 or raw.funded == true
	end

	if isMap(raw.cables) then
		for id, owned in raw.cables do
			if typeof(id) == "string" and owned == true then
				data.cables[id] = true
			end
		end
	end

	if isMap(raw.tutorial) then
		data.tutorial.done = raw.tutorial.done == true
	end

	if isMap(raw.stats) then
		data.stats.sessions = math.floor(number(raw.stats.sessions, 0, 0, 1e12))
		data.stats.revenue = math.floor(number(raw.stats.revenue, 0, 0, MAX_CASH))
		data.stats.purchases = math.floor(number(raw.stats.purchases, 0, 0, 1e12))
		data.stats.seconds = math.floor(number(raw.stats.seconds, 0, 0, 1e12))
		data.stats.accepted = math.floor(number(raw.stats.accepted, 0, 0, 1e12))
	end

	data.city = City.restore(raw.city, data.stats.sessions, data.stats.revenue)

	if isMap(raw.staff) then
		for _, person in staffList do
			local saved = raw.staff[person.id]
			if isMap(saved) then
				local level = math.floor(number(saved.level, 1, 1, #person.work))
				data.staff[person.id] = { on = saved.on ~= false, level = level }
			end
		end
	end

	local chosen = number(raw.plot, -1, -1, 1000)
	if chosen >= 0 then
		data.plot = math.floor(chosen)
	end

	return data, nil
end

return Schema
