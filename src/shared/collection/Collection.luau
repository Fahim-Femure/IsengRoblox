--!strict
-- The gear a player bought from special bands (GDD 16.2, 16.4): numbered pieces that are only for show, on
-- the pedestals in front of the plot. Plain tables with string keys, so all of it saves as it is.
--
-- Pure. Only game/Actions, trade/Swap and admin/Admin change a player's collection. Where a number comes from:
-- server/lib/SerialBook.
local config = require("../config/bands")
local plot = require("../config/plot")

export type Item = {
	band: string,
	serial: number,
	at: number, -- os.time() when it was bought
	bound: boolean?, -- out of the admin tools: its number is none of SerialBook, so it is never traded
}
export type State = {
	items: { [string]: Item }, -- by key: band id and number, the same nowhere else in the game
	shown: { [string]: string }, -- slot -> key
	started: boolean, -- has had a piece, whether it is still here or not: the first one costs less
}
export type Entry = { key: string, band: string, serial: number, slot: number? }
export type ShowError = "NOT_OWNED" | "WRONG_PEDESTAL" | "NO_PEDESTAL"

local Collection = {}

Collection.PEDESTALS = #plot.pedestals.x
Collection.POOL = Collection.PEDESTALS + 1 -- the place of the mythical piece (D18)

local ORDER = table.clone(plot.pedestals.order)
table.insert(ORDER, Collection.POOL)
local MAX_SERIAL = 1e9
local MAX_AT = 1e11
local RAREST_SUPPLY = 5000 -- a piece there are this many of is worth its price

local bandById: { [string]: config.Band } = {}
local gradeById: { [string]: config.Grade } = {}
local rank: { [string]: number } = {} -- the rarest first
for _, grade in config.grades do
	gradeById[grade.id] = grade
end
for i, band in config.list do
	bandById[band.id] = band
	rank[band.id] = i
	for step, grade in config.grades do
		if grade.id == band.grade then
			rank[band.id] -= step * 1000
		end
	end
end

function Collection.new(): State
	return { items = {}, shown = {}, started = false }
end

function Collection.keyOf(bandId: string, serial: number): string
	return string.format("%s_%d", bandId, serial)
end

-- Catalogue value (GDD 16.4): the price, more for what there is less of. Never taken from trades.
function Collection.worth(bandId: string): number
	local band = bandById[bandId]
	if not band then
		return 0
	end
	local grade = gradeById[band.grade]
	return math.floor(grade.price * math.sqrt(RAREST_SUPPLY / grade.supply) / 100 + 0.5) * 100
end

function Collection.slotOf(state: State, key: string): number?
	for slot, shown in state.shown do
		if shown == key then
			return tonumber(slot)
		end
	end
	return nil
end

-- Adds a piece. Returns its key, or nil if that cannot be.
function Collection.add(state: State, bandId: string, serial: number, at: number, bound: boolean?): string?
	local key = Collection.keyOf(bandId, serial)
	if not bandById[bandId] or state.items[key] then
		return nil
	end
	state.items[key] = { band = bandId, serial = serial, at = at, bound = bound }
	state.started = true
	return key
end

-- Takes a piece out of the collection, and off its pedestal.
function Collection.take(state: State, key: string): Item?
	local item = state.items[key]
	Collection.hide(state, key)
	state.items[key] = nil
	return item
end

-- Puts in a piece that was somewhere else before, as it is. Also one of a band this server does not know.
function Collection.put(state: State, item: Item)
	state.items[Collection.keyOf(item.band, item.serial)] = item
	state.started = true
end

-- Whether a piece of this band may stand there: the mythical one in the pool, the others on pedestals.
function Collection.fits(bandId: string, slot: number): boolean
	local band = bandById[bandId]
	if not band then
		return false
	end
	if band.grade == "mythical" then
		return slot == Collection.POOL
	end
	return slot >= 1 and slot <= Collection.PEDESTALS
end

function Collection.hide(state: State, key: string): boolean
	local slot = Collection.slotOf(state, key)
	if not slot then
		return false
	end
	state.shown[tostring(slot)] = nil
	return true
end

-- Puts a piece on this pedestal, in place of what is there, or without `slot` on the first free one.
function Collection.show(state: State, key: string, slot: number?): (boolean, ShowError?)
	local item = state.items[key]
	if not item or not bandById[item.band] then
		return false, "NOT_OWNED"
	end
	local at = slot
	if at == nil then
		for _, i in ORDER do
			if at == nil and not state.shown[tostring(i)] and Collection.fits(item.band, i) then
				at = i
			end
		end
		if at == nil then
			return false, "NO_PEDESTAL"
		end
	elseif not Collection.fits(item.band, at) then
		return false, "WRONG_PEDESTAL"
	end
	Collection.hide(state, key)
	state.shown[tostring(at)] = key
	return true, nil
end

-- Everything there is to see, the rarest first.
function Collection.list(state: State): { Entry }
	local list: { Entry } = {}
	for key, item in state.items do
		if bandById[item.band] then
			table.insert(list, {
				key = key,
				band = item.band,
				serial = item.serial,
				slot = Collection.slotOf(state, key),
			})
		end
	end
	table.sort(list, function(a, b)
		if a.band ~= b.band then
			return rank[a.band] < rank[b.band]
		end
		return a.serial < b.serial
	end)
	return list
end

function Collection.value(state: State): number
	local total = 0
	for _, item in state.items do
		total += Collection.worth(item.band)
	end
	return total
end

-- A piece as a save has it, or nil if it cannot be one.
function Collection.readItem(raw: any): Item?
	if typeof(raw) ~= "table" then
		return nil
	end
	local band, serial, at = raw.band, raw.serial, raw.at
	if
		typeof(band) == "string"
		and typeof(serial) == "number"
		and serial >= 1
		and serial <= MAX_SERIAL
		and serial == math.floor(serial)
	then
		local when = if typeof(at) == "number" and at == at then math.clamp(at, 0, MAX_AT) else 0
		return { band = band, serial = serial, at = when, bound = if raw.bound == true then true else nil }
	end
	return nil
end

-- What a save holds, without what cannot be right. A piece of a band this server does not know stays in the
-- save: older servers go on for a while after an update, and must not cost anybody a piece.
function Collection.restore(raw: any): State
	local state = Collection.new()
	if typeof(raw) ~= "table" then
		return state
	end
	if typeof(raw.items) == "table" then
		for key, item in raw.items do
			local read = Collection.readItem(item)
			if read and key == Collection.keyOf(read.band, read.serial) then
				state.items[key] = read
			end
		end
	end
	state.started = raw.started == true or next(state.items) ~= nil
	if typeof(raw.shown) == "table" then
		for slot, key in raw.shown do
			local at = if typeof(slot) == "string" then tonumber(slot) else nil
			if at and at == math.floor(at) and typeof(key) == "string" and state.items[key] then
				if Collection.fits(state.items[key].band, at) and not Collection.slotOf(state, key) then
					state.shown[tostring(at)] = key
				end
			end
		end
	end
	return state
end

return Collection
