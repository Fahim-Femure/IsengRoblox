--!strict
-- Player save data, version 1 (GDD 12.3). `template()` is a fresh player; `migrate(raw)` turns
-- whatever the data store returned into valid current data, or refuses data from a newer version
-- so an older server never overwrites it.
local Inventory = require("../studio/Inventory")
local economy = require("../config/economy")

export type StudioSave = { unlocked: boolean, connections: { any } }

export type Data = {
	version: number,
	cash: number,
	reputation: number,
	studios: { [string]: StudioSave },
	inventory: Inventory.Inventory,
	cables: { [string]: boolean },
	tutorial: { acks: { [string]: boolean }, done: boolean },
	stats: { sessions: number, revenue: number, purchases: number, accepted: number },
}

local CURRENT_VERSION = 1
local MAX_CASH = 1e12 -- far above any legitimate balance; a guard against corrupted values

local Schema = {}
Schema.CURRENT_VERSION = CURRENT_VERSION

function Schema.template(): Data
	local inventory = Inventory.new()
	local studios: { [string]: StudioSave } = { garage_booth = { unlocked = true, connections = {} } }
	for _, entry in economy.starterKit do
		local id = Inventory.add(inventory, entry.defId)
		local key = Inventory.slotKey(entry.studioId, entry.slotId)
		inventory.slots[key] = id
		inventory.items[id].slot = key
	end
	local cables: { [string]: boolean } = {}
	for _, cableId in economy.starterCables do
		cables[cableId] = true
	end
	return {
		version = CURRENT_VERSION,
		cash = economy.startingCash,
		reputation = 0,
		studios = studios,
		inventory = inventory,
		cables = cables,
		tutorial = { acks = {}, done = false },
		stats = { sessions = 0, revenue = 0, purchases = 0, accepted = 0 },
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
	return { version = 1, cash = raw.money, reputation = raw.rep }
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

	local fresh = Schema.template()
	local data: Data = {
		version = CURRENT_VERSION,
		cash = math.floor(number(raw.cash, fresh.cash, 0, MAX_CASH)),
		reputation = math.floor(number(raw.reputation, 0, 0, MAX_CASH)),
		studios = fresh.studios,
		inventory = fresh.inventory,
		cables = fresh.cables,
		tutorial = fresh.tutorial,
		stats = fresh.stats,
	}

	if isMap(raw.studios) then
		local studios: { [string]: StudioSave } = {}
		for id, s in raw.studios do
			if typeof(id) == "string" and isMap(s) then
				studios[id] = {
					unlocked = s.unlocked == true,
					connections = if isMap(s.connections) then s.connections else {},
				}
			end
		end
		studios.garage_booth = studios.garage_booth or { unlocked = true, connections = {} }
		studios.garage_booth.unlocked = true
		data.studios = studios
	end

	local inv = raw.inventory
	if isMap(inv) and isMap(inv.items) and isMap(inv.slots) then
		local items: { [string]: Inventory.Item } = {}
		for id, item in inv.items do
			if typeof(id) == "string" and isMap(item) and typeof(item.defId) == "string" then
				items[id] =
					{ defId = item.defId, slot = if typeof(item.slot) == "string" then item.slot else nil }
			end
		end
		local slots: { [string]: string } = {}
		for key, id in inv.slots do
			if typeof(key) == "string" and typeof(id) == "string" then
				slots[key] = id
			end
		end
		local loaded: Inventory.Inventory = {
			items = items,
			slots = slots,
			nextId = math.floor(number(inv.nextId, 1, 1, 1e9)),
		}
		-- nextId must stay above every existing "iN" id so new items never reuse one.
		for id in items do
			local n = tonumber(string.match(id, "^i(%d+)$"))
			if n and n >= loaded.nextId then
				loaded.nextId = n + 1
			end
		end
		Inventory.repair(loaded)
		data.inventory = loaded
	end

	if isMap(raw.cables) then
		for id, owned in raw.cables do
			if typeof(id) == "string" and owned == true then
				data.cables[id] = true
			end
		end
	end

	if isMap(raw.tutorial) then
		if isMap(raw.tutorial.acks) then
			for id, v in raw.tutorial.acks do
				if typeof(id) == "string" and v == true then
					data.tutorial.acks[id] = true
				end
			end
		end
		data.tutorial.done = raw.tutorial.done == true
	end

	if isMap(raw.stats) then
		data.stats.sessions = math.floor(number(raw.stats.sessions, 0, 0, 1e12))
		data.stats.revenue = math.floor(number(raw.stats.revenue, 0, 0, MAX_CASH))
		data.stats.purchases = math.floor(number(raw.stats.purchases, 0, 0, 1e12))
		data.stats.accepted = math.floor(number(raw.stats.accepted, 0, 0, 1e12))
	end

	return data, nil
end

return Schema
