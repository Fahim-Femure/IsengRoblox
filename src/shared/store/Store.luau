--!strict
-- Where things are in the Music Store, and what a player can do with an item there (D37). Pure: the
-- server uses it to check that a buyer is in the store, the client for its cards and price tags. The
-- purchase itself is decided by game/Actions.
local City = require("../city/City")
local Economy = require("../economy/Economy")
local Money = require("../economy/Money")
local Rent = require("../clients/Rent")
local Types = require("../types")
local economy = require("../config/economy")
local plot = require("../config/plot")
local shopList = require("../config/shop")
local store = require("../config/store")

type Item = store.Item
type Section = store.Section

export type ItemState = "buy" | "needed" | "short" | "locked" | "away" | "owned" | "bought" | "soon"

-- What the server tells a player about themself (EconomyService snapshot).
export type Player = {
	cash: number,
	reputation: number,
	items: { { defId: string } },
	cables: { string },
	shop: { { id: string, needed: boolean } },
	priceCut: number?, -- share they pay less (city/City)
	priceScale: number?, -- how many times as much things cost in their city
	city: { id: string }?, -- where they live
	wanted: { [string]: string }?, -- what an empty studio of theirs still needs (studio/Needs): its name, by device
}

local Store = {}

local shop: { [string]: Types.ShopItem } = {}
for _, entry in shopList do
	shop[entry.id] = entry
end

-- World x of the lot's street side: past the first plots, facing along the street (+X).
Store.FRONT = -(3 * plot.size[1] + 2 * plot.plotGap) / 2 - store.gap

function Store.toWorld(x: number, z: number): (number, number)
	return Store.FRONT - z, store.size[1] / 2 - x
end

function Store.toLot(worldX: number, worldZ: number): (number, number)
	return store.size[1] / 2 - worldZ, Store.FRONT - worldX
end

-- Everything in one list, as the cashier shows it: a section of its own with all the others in it.
Store.ALL = "all"
local everything: Section = {
	id = Store.ALL,
	name = "Everything",
	zones = {},
	accent = "#F2A33A",
	icon = "store",
	items = {},
}
for _, section in store.sections do
	for _, item in section.items do
		table.insert(everything.items, item)
	end
end

-- The tabs of an open section; the cashier has one more.
function Store.tabs(atCashier: boolean): { Section }
	local list = if atCashier then { everything } else {}
	for _, section in store.sections do
		table.insert(list, section)
	end
	return list
end

-- On the store's lot, or within `margin` studs of it.
function Store.contains(x: number, z: number, margin: number): boolean
	return x >= -margin and x <= store.size[1] + margin and z >= -margin and z <= store.size[2] + margin
end

function Store.sectionAt(x: number, z: number): Section?
	for _, section in store.sections do
		for _, zone in section.zones do
			if x >= zone[1] and x <= zone[1] + zone[3] and z >= zone[2] and z <= zone[2] + zone[4] then
				return section
			end
		end
	end
	return nil
end

function Store.distance(item: Item, x: number, z: number): number
	return math.sqrt((item.at[1] - x) ^ 2 + (item.at[3] - z) ^ 2)
end

-- The item closest to a point, and how far that is.
function Store.nearest(x: number, z: number): (Item, number)
	local best, bestDistance = store.sections[1].items[1], math.huge
	for _, section in store.sections do
		for _, item in section.items do
			local d = Store.distance(item, x, z)
			if d < bestDistance then
				best, bestDistance = item, d
			end
		end
	end
	return best, bestDistance
end

-- The section a customer looks at: the one they stand in, or the one of the item within reach.
function Store.sectionFor(x: number, z: number): Section?
	local item, distance = Store.nearest(x, z)
	return Store.sectionAt(x, z) or (if distance < store.near then Store.sectionOf(item.id) else nil)
end

-- The item that is this device or this piece of decor.
function Store.byRef(ref: string): Item?
	for _, item in everything.items do
		if item.ref == ref then
			return item
		end
	end
	return nil
end

function Store.sectionOf(itemId: string): Section?
	for _, section in store.sections do
		for _, item in section.items do
			if item.id == itemId then
				return section
			end
		end
	end
	return nil
end

function Store.owned(item: Item, player: Player): number
	if table.find(player.cables, item.ref or "") then
		return 1
	end
	local n = 0
	for _, owned in player.items do
		n += if owned.defId == item.ref then 1 else 0
	end
	return n
end

-- How many are sold when `count` are asked for: a cable is bought once, and the store has a limit.
function Store.amount(item: Item, count: number?): number
	local entry = shop[item.shop or ""]
	if not entry or entry.kind == "cable" then
		return 1
	end
	return math.clamp(math.floor(count or 1), 1, economy.buyMost)
end

-- Price of the next `count` (1) together, also while it is still locked; 0 for what is not for sale.
function Store.price(item: Item, player: Player, count: number?): number
	local entry = shop[item.shop or ""]
	if not entry then
		return 0
	end
	local owned = if entry.kind == "cable" then 0 else Store.owned(item, player)
	local base = entry.baseCost * (player.priceScale or 1)
	return Economy.itemsCost(base, entry.growth, owned, Store.amount(item, count), player.priceCut)
end

-- What the store gives for `count` of a device or a piece of decor the player has, the last ones first; the server works
-- it out the same way (game/Actions.gearValue). 0 for what it does not sell.
function Store.sellPrice(ref: string, player: Player, count: number): number
	local item = Store.byRef(ref)
	local entry = if item then shop[item.shop or ""] else nil
	if not (item and entry) or entry.kind == "cable" then
		return 0
	end
	local before = math.max(0, Store.owned(item, player) - count)
	local base = entry.baseCost * (player.priceScale or 1)
	return math.floor(
		Economy.itemsCost(base, entry.growth, before, count, player.priceCut) * economy.gearBack
	)
end

-- The name of the only city it is sold in, nil for what is sold everywhere.
function Store.cityOf(item: Item): string?
	local entry = shop[item.shop or ""]
	local city = if entry and entry.city then City.get(entry.city) else nil
	return if city then city.name else nil
end

-- The section with the instruments of all cities begins with the one that is sold to this player.
function Store.forPlayer(section: Section, player: Player): Section
	local mine, others = {}, {}
	for _, item in section.items do
		if not Store.cityOf(item) then
			return section
		end
		table.insert(if Store.stateOf(item, player) == "away" then others else mine, item)
	end
	local sorted = table.clone(section)
	sorted.items = table.move(others, 1, #others, #mine + 1, mine)
	return sorted
end

function Store.minReputation(item: Item): number
	local entry = shop[item.shop or ""]
	return if entry then entry.minReputation else 0
end

-- `justBought`: the item to show as bought for a moment. `count`: how many the player wants (1).
function Store.stateOf(item: Item, player: Player, justBought: string?, count: number?): ItemState
	local entry = shop[item.shop or ""]
	if not entry then
		return "soon"
	elseif justBought == item.id then
		return "bought"
	elseif entry.kind == "cable" and Store.owned(item, player) > 0 then
		return "owned"
	elseif entry.city and player.city and player.city.id ~= entry.city then
		return "away"
	elseif player.reputation < entry.minReputation then
		return "locked"
	elseif player.cash < Store.price(item, player, count) then
		return "short"
	end
	for _, known in player.shop do
		if known.id == entry.id and known.needed then
			return "needed"
		end
	end
	return if player.wanted and player.wanted[item.ref or ""] then "needed" else "buy"
end

-- What is good about an item, in a few words: the largest thing on its card after the name.
function Store.gain(item: Item): string?
	return Rent.text(item.ref or "") or item.gain
end

-- The small line on a card.
function Store.note(item: Item, player: Player, state: ItemState, count: number?): string
	local entry = shop[item.shop or ""]
	if state == "soon" then
		return "In a later update"
	elseif state == "away" then
		return "For studios in " .. (Store.cityOf(item) or "another city")
	elseif state == "needed" then
		local room = player.wanted and player.wanted[item.ref or ""]
		return if room then "For your " .. room else "For your first client"
	elseif state == "short" then
		return "Price " .. Money.short(Store.price(item, player, count))
	elseif state == "locked" then
		return "Price " .. Money.short(Store.price(item, player))
	elseif entry and entry.kind == "cable" and state ~= "buy" then
		return "Used on every cable"
	end
	return "You own " .. Store.owned(item, player)
end

function Store.withCommas(n: number): string
	local text = tostring(math.floor(n))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

return Store
