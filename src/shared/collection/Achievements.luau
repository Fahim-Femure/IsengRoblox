--!strict
-- Which achievements (config/achievements) a player has. Pure. What was reached once stays, also when the numbers start
-- over in the next city.
local Regulars = require("../clients/Regulars")
local Studios = require("../studio/Studios")
local list = require("../config/achievements")

export type State = { [string]: boolean }
export type Row = { id: string, have: number, done: boolean }

local Achievements = {}

local byId: { [string]: list.Achievement } = {}
for _, a in list do
	byId[a.id] = a
end

local function size(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

local COUNTS: { [string]: (data: any) -> number } = {
	sessions = function(data)
		return data.stats.sessions
	end,
	regulars = function(data)
		return Regulars.count(data.regulars)
	end,
	best = function(data)
		local most = 0
		for _, visits in data.regulars do
			most = math.max(most, visits)
		end
		return most
	end,
	stage = function(data)
		return Studios.stage(data.studios)
	end,
	bands = function(data)
		return size(data.bands.met)
	end,
	gear = function(data)
		return size(data.collection.items)
	end,
	moves = function(data)
		return data.city.moves
	end,
}

function Achievements.new(): State
	return {}
end

-- What a save holds, without what cannot be right.
function Achievements.restore(raw: any): State
	local state = Achievements.new()
	for id, has in if typeof(raw) == "table" then raw else {} do
		if typeof(id) == "string" and byId[id] and has == true then
			state[id] = true
		end
	end
	return state
end

local function countOf(data: any, a: list.Achievement): number
	return math.clamp(COUNTS[a.count](data), 0, a.goal)
end

-- Writes down what the player has reached by now. Returns the ids of the new ones.
function Achievements.check(data: any): { string }
	local new = {}
	for _, a in list do
		if not data.achieved[a.id] and countOf(data, a) >= a.goal then
			data.achieved[a.id] = true
			table.insert(new, a.id)
		end
	end
	return new
end

-- The list for the player's screen, in the order of the config.
function Achievements.view(data: any): { Row }
	local rows = {}
	for _, a in list do
		local done = data.achieved[a.id] == true
		table.insert(rows, { id = a.id, have = if done then a.goal else countOf(data, a), done = done })
	end
	return rows
end

function Achievements.get(id: string): list.Achievement?
	return byId[id]
end

-- The badges that go with what the player has; empty as long as none is made.
function Achievements.badges(state: State): { number }
	local badges = {}
	for _, a in list do
		if state[a.id] and a.badge > 0 then
			table.insert(badges, a.badge)
		end
	end
	return badges
end

return Achievements
