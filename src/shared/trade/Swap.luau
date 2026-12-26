--!strict
-- What a trade does to the saves of two players (GDD 16.3). They are two entries in the data store, and nothing writes
-- both at once. So a trade goes through three steps, and each save can be read again after any of them:
--
--   begin    takes away from both what they give, and writes into both saves what is held and what they will get;
--   finish   hands over what they get, or
--   undo     gives back what they gave.
--
-- Which of the two it is, is decided once for both (server/lib/TradeBook) after both saves with the held things are in
-- the data store. `finish` and `undo` do nothing the second time.
--
-- Pure. With game/Actions and admin/Admin the only code that changes a player's data.
local Collection = require("../collection/Collection")
local Money = require("../economy/Money")
local Quests = require("../quests/Quests")
local Scale = require("../economy/Scale")
local config = require("../config/trade")

export type Offer = { items: { string }, cash: number } -- keys of pieces
export type Goods = { items: { Collection.Item }, cash: number }
export type Held = { with: number, at: number, give: Goods, get: Goods } -- with: user id
export type Entry = { id: string, with: number, at: number, gave: Goods, got: Goods }
export type State = {
	day: number, -- the day `count` and `cash` are of (quests/Quests)
	count: number, -- trades
	cash: number, -- Cash that came in
	held: { [string]: Held }, -- by the id of the trade; empty but for a few seconds
	log: { Entry }, -- the newest last
}
export type Options = { bound: boolean? } -- pieces of the admin tools too
export type SwapError =
	"TRADE_EMPTY"
	| "TRADE_FULL"
	| "TRADE_PRICE"
	| "TRADE_DAY"
	| "TRADE_BOUND"
	| "TRADE_TWICE"
	| "TRADE_SAVING"
	| "NOT_OWNED"
	| "NOT_ENOUGH_CASH"

local Swap = {}

function Swap.new(): State
	return { day = 0, count = 0, cash = 0, held = {}, log = {} }
end

-- A trade of this player is on its way.
function Swap.isBusy(data: any): boolean
	return next(data.trades.held) ~= nil
end

-- Trades and Cash of today so far. Clocks of two servers can differ a little: a save from "tomorrow" counts.
local function today(state: State, now: number): (number, number)
	if Quests.dayOf(now) > state.day then
		return 0, 0
	end
	return state.count, state.cash
end

function Swap.tradesLeft(data: any, now: number): number
	return math.max(0, config.perDay - (today(data.trades, now)))
end

-- What these pieces are worth in the Cash of `seller`.
function Swap.worth(seller: any, keys: { string }): number
	local total = 0
	for _, key in keys do
		local item = seller.collection.items[key]
		total += if item then Collection.worth(item.band) else 0
	end
	return total * Scale.of(seller)
end

-- The most Cash `payer` can put against these pieces of `seller`.
function Swap.mostCash(payer: any, seller: any, keys: { string }, now: number): number
	local _, cash = today(seller.trades, now)
	return math.max(
		0,
		math.floor(
			math.min(
				payer.cash,
				Swap.worth(seller, keys) * config.mostTimes,
				config.cashPerDay * Scale.of(seller) - cash
			)
		)
	)
end

-- Why `from` cannot give this for that.
local function sideProblem(
	from: any,
	to: any,
	give: Offer,
	get: Offer,
	now: number,
	options: Options?
): SwapError?
	if Swap.isBusy(from) then
		return "TRADE_SAVING"
	elseif Swap.tradesLeft(from, now) == 0 then
		return "TRADE_DAY"
	elseif #give.items > config.mostItems then
		return "TRADE_FULL"
	elseif #give.items == 0 and give.cash == 0 then
		return "TRADE_EMPTY"
	end
	local seen: { [string]: boolean } = {}
	for _, key in give.items do
		local item = from.collection.items[key]
		if not item or seen[key] or Collection.worth(item.band) == 0 then
			return "NOT_OWNED"
		elseif item.bound and not (options and options.bound) then
			return "TRADE_BOUND"
		elseif to.collection.items[key] then
			return "TRADE_TWICE"
		end
		seen[key] = true
	end
	local cash = give.cash
	if cash ~= cash or cash < 0 or cash ~= math.floor(cash) or cash > from.cash then
		return "NOT_ENOUGH_CASH"
	elseif cash > 0 and cash > Swap.mostCash(from, to, get.items, now) then
		return "TRADE_PRICE"
	end
	return nil
end

-- Why these two cannot trade this; nil if they can. The second value says on whose side it is: 1 or 2.
function Swap.problem(
	a: any,
	b: any,
	offerA: Offer,
	offerB: Offer,
	now: number,
	options: Options?
): (SwapError?, number?)
	local err = sideProblem(a, b, offerA, offerB, now, options)
	if err then
		return err, 1
	end
	err = sideProblem(b, a, offerB, offerA, now, options)
	return err, if err then 2 else nil
end

local function goodsOf(data: any, offer: Offer): Goods
	local items = {}
	for _, key in offer.items do
		table.insert(items, table.clone(data.collection.items[key]))
	end
	return { items = items, cash = offer.cash }
end

local function copy(goods: Goods): Goods
	local items = {}
	for _, item in goods.items do
		table.insert(items, table.clone(item))
	end
	return { items = items, cash = goods.cash }
end

local function take(data: any, id: string, with: number, give: Goods, get: Goods, now: number)
	for _, item in give.items do
		Collection.take(data.collection, Collection.keyOf(item.band, item.serial))
	end
	data.cash -= give.cash
	data.trades.held[id] = { with = with, at = now, give = give, get = copy(get) }
end

local function give(data: any, goods: Goods)
	for _, item in goods.items do
		Collection.put(data.collection, item)
	end
	data.cash = math.min(Money.MOST, data.cash + goods.cash)
end

-- The first step, for both or for none. `users`: their user ids.
function Swap.begin(
	a: any,
	b: any,
	id: string,
	users: { number },
	offerA: Offer,
	offerB: Offer,
	now: number,
	options: Options?
): (boolean, SwapError?, number?)
	local err, side = Swap.problem(a, b, offerA, offerB, now, options)
	if err then
		return false, err, side
	end
	local fromA, fromB = goodsOf(a, offerA), goodsOf(b, offerB)
	take(a, id, users[2], fromA, fromB, now)
	take(b, id, users[1], fromB, fromA, now)
	return true, nil, nil
end

-- Hands over what was agreed on. Returns what this player got, or nil if nothing is held.
function Swap.finish(data: any, id: string, now: number): Held?
	local state: State = data.trades
	local held = state.held[id]
	if not held then
		return nil
	end
	state.held[id] = nil
	give(data, held.get)
	local count, cash = today(state, now)
	state.day = math.max(state.day, Quests.dayOf(now))
	state.count, state.cash = count + 1, cash + held.get.cash
	table.insert(state.log, { id = id, with = held.with, at = held.at, gave = held.give, got = held.get })
	while #state.log > config.keepLog do
		table.remove(state.log, 1)
	end
	return held
end

-- Gives back what was held. Returns it, or nil if nothing is.
function Swap.undo(data: any, id: string): Held?
	local held = data.trades.held[id]
	if not held then
		return nil
	end
	data.trades.held[id] = nil
	give(data, held.give)
	return held
end

-- Reading a save ---------------------------------------------------------------------

local function whole(value: any, most: number): number
	if typeof(value) ~= "number" or value ~= value then
		return 0
	end
	return math.floor(math.clamp(value, 0, most))
end

local function isId(value: any): boolean
	return typeof(value) == "string" and #value <= 50 and string.match(value, "^%w+$") ~= nil
end

local function readGoods(raw: any): Goods
	local goods: Goods = { items = {}, cash = 0 }
	if typeof(raw) == "table" then
		goods.cash = whole(raw.cash, Money.MOST)
		for _, value in if typeof(raw.items) == "table" then raw.items else {} do
			local item = Collection.readItem(value)
			if item then
				table.insert(goods.items, item)
			end
		end
	end
	return goods
end

-- What a save holds, without what cannot be right.
function Swap.restore(raw: any): State
	local state = Swap.new()
	if typeof(raw) ~= "table" then
		return state
	end
	state.day, state.count = whole(raw.day, 1e7), whole(raw.count, 1e6)
	state.cash = whole(raw.cash, Money.MOST)
	for id, held in if typeof(raw.held) == "table" then raw.held else {} do
		if isId(id) and typeof(held) == "table" then
			state.held[id] = {
				with = if typeof(held.with) == "number" then held.with else 0,
				at = whole(held.at, 1e11),
				give = readGoods(held.give),
				get = readGoods(held.get),
			}
		end
	end
	for _, entry in if typeof(raw.log) == "table" then raw.log else {} do
		if typeof(entry) == "table" and isId(entry.id) and #state.log < config.keepLog then
			table.insert(state.log, {
				id = entry.id,
				with = if typeof(entry.with) == "number" then entry.with else 0,
				at = whole(entry.at, 1e11),
				gave = readGoods(entry.gave),
				got = readGoods(entry.got),
			})
		end
	end
	return state
end

return Swap
