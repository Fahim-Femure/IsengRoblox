--!strict
-- The city a player is in, the Brand Equity they earned by moving, and the bonuses they bought with it
-- (GDD 6). Pure rules; game/Actions changes the save with them.
local Types = require("../types")
local archetypes = require("../config/archetypes")
local config = require("../config/cities")
local shop = require("../config/shop")

export type State = {
	id: string, -- config/cities
	sessions: number, -- finished in this city
	revenue: number, -- Cash clients paid in this city
	moves: number, -- how often the player moved, in all
	equity: number, -- Brand Equity to spend
	bonuses: { [string]: number }, -- id -> level
}
export type Need = { id: string, have: number, need: number }

local MAX = 1e63

local City = {}

local cityById: { [string]: config.City } = {}
local bonusById: { [string]: config.Bonus } = {}
for _, city in config.list do
	cityById[city.id] = city
end
for _, bonus in config.bonuses do
	bonusById[bonus.id] = bonus
end

City.MAX_LEVEL = #config.costs

function City.new(): State
	return { id = config.list[1].id, sessions = 0, revenue = 0, moves = 0, equity = 0, bonuses = {} }
end

function City.get(cityId: string): config.City?
	return cityById[cityId]
end

-- Who lives in a city: everybody but the clients of the others. The same table every time.
local clientsOf: { [string]: { Types.Archetype } } = {}
for _, city in config.list do
	clientsOf[city.id] = {}
	for _, archetype in archetypes do
		if archetype.city == nil or archetype.city == city.id then
			table.insert(clientsOf[city.id], archetype)
		end
	end
end
function City.clients(cityId: string): { Types.Archetype }
	return clientsOf[cityId] or clientsOf[config.list[1].id]
end

-- The client that only this city has.
function City.own(cityId: string): Types.Archetype?
	for _, archetype in archetypes do
		if archetype.city == cityId then
			return archetype
		end
	end
	return nil
end

-- The instrument that is only sold there.
function City.sells(cityId: string): string?
	for _, entry in shop do
		if entry.city == cityId then
			return entry.refId
		end
	end
	return nil
end

local function whole(value: any, fallback: number): number
	if typeof(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.floor(math.clamp(value, 0, MAX))
end

-- What a save holds, without what cannot be right. `sessions` and `revenue`: everything the player ever did,
-- for a save from before there were cities.
function City.restore(raw: any, sessions: number, revenue: number): State
	local state = City.new()
	if typeof(raw) ~= "table" then
		state.sessions, state.revenue = sessions, revenue
		return state
	end
	if typeof(raw.id) == "string" and cityById[raw.id] then
		state.id = raw.id
	end
	state.sessions, state.revenue = whole(raw.sessions, 0), whole(raw.revenue, 0)
	state.moves, state.equity = whole(raw.moves, 0), whole(raw.equity, 0)
	if typeof(raw.bonuses) == "table" then
		for id in bonusById do
			local level = math.min(whole(raw.bonuses[id], 0), City.MAX_LEVEL)
			if level > 0 then
				state.bonuses[id] = level
			end
		end
	end
	return state
end

-- Bonuses --------------------------------------------------------------------------

function City.level(state: State, bonusId: string): number
	return state.bonuses[bonusId] or 0
end

function City.isBonus(bonusId: string): boolean
	return bonusById[bonusId] ~= nil
end

-- Brand Equity for the next level, nil at the last one.
function City.nextCost(state: State, bonusId: string): number?
	return config.costs[City.level(state, bonusId) + 1]
end

local function sum(state: State, bonusId: string): number
	return City.level(state, bonusId) * (bonusById[bonusId].each or 0)
end

-- Share that clients pay on top, and that reputation grows faster (moreReputation).
function City.payBonus(state: State): number
	return sum(state, "pay")
end

-- Reputation on top of `usual` for the session that is just over. Whole numbers: the share is spread over the
-- sessions in this city, so three sessions with 0.33 each give one more in one of them. `also`: a share from somewhere
-- else (cases/Cases.reputation).
function City.moreReputation(state: State, usual: number, also: number?): number
	local each = usual * (City.payBonus(state) + (also or 0))
	return math.floor(each * (state.sessions + 1) + 1e-9) - math.floor(each * state.sessions + 1e-9)
end

-- Share off the price of gear, decor and cables.
function City.priceCut(state: State): number
	return sum(state, "prices")
end

-- How many times as much everything costs and pays as in the first city.
function City.scale(state: any): number
	return config.scale ^ math.min(state.moves or 0, config.mostMoves)
end

-- Cash to begin a city with, on top of what everybody gets.
function City.startCash(state: State): number
	return sum(state, "start") * City.scale(state)
end

-- What the time between two ordinary clients is multiplied by. Special bands have their own clock
-- (clients/Encore) and know nothing of this.
function City.gapMult(state: State): number
	return 1 - sum(state, "buzz")
end

-- Who works for the player from the first minute, and at what level.
function City.crew(state: any): { [string]: number }
	local levels = bonusById.crew.crew :: { { [string]: number } }
	return levels[state.bonuses.crew or 0] or {}
end

-- Moving ---------------------------------------------------------------------------

-- Brand Equity for leaving this city, by what clients paid in it.
function City.equityFor(state: State): number
	local paid = math.max(0, state.revenue) / City.scale(state)
	return math.floor((paid / config.equity.per) ^ config.equity.power)
end

-- Where the player may move: on through the list the first time, then anywhere else.
function City.choices(state: State): { string }
	local choices = {}
	if state.moves < #config.list - 1 then
		for i, city in config.list do
			if city.id == state.id then
				table.insert(choices, config.list[i % #config.list + 1].id)
			end
		end
		return choices
	end
	for _, city in config.list do
		if city.id ~= state.id then
			table.insert(choices, city.id)
		end
	end
	return choices
end

-- What it takes to move, and how far the player is. `studios`: how many they have.
function City.needs(state: State, studios: number, reputation: number): { Need }
	return {
		{ id = "studios", have = studios, need = config.needs.studios },
		{ id = "reputation", have = reputation, need = config.needs.reputation },
		{ id = "sessions", have = state.sessions, need = config.needs.sessions },
	}
end

function City.isReady(state: State, studios: number, reputation: number): boolean
	for _, need in City.needs(state, studios, reputation) do
		if need.have < need.need then
			return false
		end
	end
	return true
end

return City
