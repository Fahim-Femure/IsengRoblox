--!strict
-- Who comes back because they liked it here (GDD 4.3): great sessions with each client of the town, in this city. Pure;
-- game/Actions counts them, ClientService asks who comes next. Special bands have a list of their own (clients/Encore).
local config = require("../config/regulars")
local npcs = require("../config/npcs")
local Types = require("../types")

export type State = { [string]: number } -- great sessions, by the id of whoever speaks for the client (config/npcs)
export type Level = config.Level

local MOST = 1e6

local Regulars = {}

local known: { [string]: boolean } = {}
local players: { [string]: { string } } = {} -- npc ids by archetype
for _, npc in npcs do
	known[npc.id] = true
	players[npc.archetypeId] = players[npc.archetypeId] or {}
	table.insert(players[npc.archetypeId], npc.id)
end

-- Who can speak for a client of this kind: whoever the player gets to know.
function Regulars.speakers(archetype: Types.Archetype): { string }
	return if archetype.members then archetype.members[1].npcs else players[archetype.id] or {}
end

function Regulars.new(): State
	return {}
end

-- What a save holds, without what cannot be right.
function Regulars.restore(raw: any): State
	local state = Regulars.new()
	for id, visits in if typeof(raw) == "table" then raw else {} do
		if typeof(id) == "string" and known[id] and typeof(visits) == "number" and visits >= 1 then
			state[id] = math.floor(math.min(visits, MOST))
		end
	end
	return state
end

-- 0 for a stranger, then the place in config/regulars.
function Regulars.rank(state: State, npcId: string?): number
	local visits = if npcId then state[npcId] or 0 else 0
	local rank = 0
	for i, level in config.levels do
		rank = if visits >= level.visits then i else rank
	end
	return rank
end

function Regulars.level(rank: number?): Level?
	return config.levels[rank or 0]
end

-- The share somebody of this rank pays on top.
function Regulars.pay(rank: number?): number
	local level = Regulars.level(rank)
	return if level then level.pay else 0
end

-- Counts a great session. Returns the rank if it is a new one.
function Regulars.note(state: State, npcId: string): number?
	if not known[npcId] then
		return nil
	end
	local before = Regulars.rank(state, npcId)
	state[npcId] = math.min((state[npcId] or 0) + 1, MOST)
	local after = Regulars.rank(state, npcId)
	return if after > before then after else nil
end

-- How many people are at least regulars.
function Regulars.count(state: State): number
	local n = 0
	for id in state do
		n += if Regulars.rank(state, id) > 0 then 1 else 0
	end
	return n
end

-- One of `list` (npc ids) for the client with this number, somebody who is not here already if there is one: they take
-- turns, and every so often it is whoever knows the player best.
function Regulars.choose(list: { string }, number: number, busy: { [string]: boolean }, state: State?): string
	local met = state ~= nil and next(state) ~= nil
	-- The turns in between go round everybody. They are counted by themselves, or some would never have one.
	local turn = if met then number - number // config.sooner else number
	local first: string? = nil
	for i = 0, #list - 1 do
		local id = list[(turn - 1 + i) % #list + 1]
		first = if first == nil and not busy[id] then id else first
	end
	if state and met and number % config.sooner == 0 then
		local best, most = nil, 0
		for _, id in list do
			if not busy[id] and (state[id] or 0) > most then
				best, most = id, state[id]
			end
		end
		first = best or first
	end
	return first or list[(turn - 1) % #list + 1]
end

return Regulars
