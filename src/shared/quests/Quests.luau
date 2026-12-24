--!strict
-- Daily and weekly quests (GDD 9, M2 K9). Pure: the time (Unix seconds, UTC) and a seed are passed in, so
-- the same player gets the same quests on every server. Days change at 00:00 UTC, weeks on Monday.
-- Nothing is lost by staying away: what was finished and not claimed is paid when new quests come.
local archetypes = require("../config/archetypes")
local config = require("../config/quests")
local studios = require("../config/studios")

export type Quest = {
	id: string, -- config/quests template
	goal: number,
	progress: number,
	cash: number,
	reputation: number,
	archetypeId: string?, -- for "client"
	claimed: boolean,
}
export type State = { day: number, week: number, daily: { Quest }, weekly: { Quest } } -- 0 = none yet
export type Span = "daily" | "weekly"
export type Event = { pay: number, tier: string, archetypeId: string }

local DAY = 86400
local MODULUS, MULTIPLIER = 2147483647, 48271 -- as in clients/Queue
local MAX_NUMBER = 1e12

local Quests = {}

local templates: { [string]: config.Template } = {}
for _, list in { config.daily, config.weekly } do
	for _, t in list do
		templates[t.id] = t
	end
end
local nameOf: { [string]: string } = {}
for _, a in archetypes do
	nameOf[a.id] = a.displayName
end

function Quests.new(): State
	return { day = 0, week = 0, daily = {}, weekly = {} }
end

function Quests.dayOf(unix: number): number
	return math.floor(unix / DAY)
end

-- Day 0 was a Thursday.
function Quests.weekOf(unix: number): number
	return math.floor((Quests.dayOf(unix) + 3) / 7)
end

-- Seconds until the next quests.
function Quests.endsIn(unix: number, span: Span): number
	if span == "daily" then
		return (Quests.dayOf(unix) + 1) * DAY - unix
	end
	return ((Quests.weekOf(unix) + 1) * 7 - 3) * DAY - unix
end

local function stageOf(data: any): number
	local stage = 0
	for _, studio in studios do
		local s = data.studios[studio.id]
		if s and s.unlocked then
			stage = math.max(stage, studio.stage)
		end
	end
	return stage
end

local function make(t: config.Template, scale: number, archetypeId: string?): Quest
	return {
		id = t.id,
		goal = if t.kind == "earn" then t.goal * scale else t.goal,
		progress = 0,
		cash = t.cash * scale,
		reputation = t.reputation,
		archetypeId = archetypeId,
		claimed = false,
	}
end

local function pick(
	list: { config.Template },
	count: number,
	seed: number,
	scale: number,
	clients: { string }
): { Quest }
	local s = math.floor(math.abs(seed)) % (MODULUS - 1) + 1
	local function random(n: number): number
		s = (s * MULTIPLIER) % MODULUS
		return s % n + 1
	end
	for _ = 1, 3 do
		random(1) -- neighbouring seeds start out alike
	end
	local left = {}
	for _, t in list do
		if t.kind ~= "client" or #clients > 0 then
			table.insert(left, t)
		end
	end
	local picked = {}
	while #picked < count and #left > 0 do
		local t = table.remove(left, random(#left)) :: config.Template
		table.insert(picked, make(t, scale, if t.kind == "client" then clients[random(#clients)] else nil))
	end
	return picked
end

local function reward(data: any, quest: Quest): number
	quest.claimed = true
	data.cash += quest.cash
	data.reputation += quest.reputation
	return quest.cash
end

local function payOut(data: any, list: { Quest }): number
	local paid = 0
	for _, quest in list do
		if not quest.claimed and quest.progress >= quest.goal then
			paid += reward(data, quest)
		end
	end
	return paid
end

-- A new day or week. Clocks of two servers can differ a little, so a save from "tomorrow" is left alone.
local function isOver(saved: number, now: number): boolean
	return now > saved or saved > now + 1
end

-- Hands out new quests when it is time. `servable`: archetypes the player has a studio for (a set).
-- Returns whether something changed, and the Cash paid for finished quests nobody claimed.
function Quests.refresh(
	data: any,
	unix: number,
	seed: number,
	servable: { [string]: boolean }
): (boolean, number)
	local stage = stageOf(data)
	if stage < config.unlockStage then
		return false, 0
	end
	local state: State = data.quests
	local scale = config.scale[math.min(stage, #config.scale)]
	local clients = {}
	for id in servable do
		table.insert(clients, id)
	end
	table.sort(clients)
	local changed, paid = false, 0
	local day, week = Quests.dayOf(unix), Quests.weekOf(unix)
	if isOver(state.day, day) then
		paid += payOut(data, state.daily)
		state.day = day
		state.daily = pick(config.daily, config.dailyCount, seed + day * 7919, scale, clients)
		changed = true
	end
	if isOver(state.week, week) then
		paid += payOut(data, state.weekly)
		state.week = week
		state.weekly = pick(config.weekly, config.weeklyCount, seed + week * 104729, scale, clients)
		changed = true
	end
	return changed, paid
end

-- Ends all quests, for a move to another city: the next ones fit what the player can do there. Returns the
-- Cash paid for finished quests nobody claimed, as `refresh` does.
function Quests.close(data: any): number
	local paid = payOut(data, data.quests.daily) + payOut(data, data.quests.weekly)
	data.quests = Quests.new()
	return paid
end

local function worth(quest: Quest, event: Event): number
	local kind = templates[quest.id].kind
	if kind == "sessions" then
		return 1
	elseif kind == "earn" then
		return event.pay
	elseif kind == "great" then
		return if event.tier == "bonus" then 1 else 0
	end
	return if event.archetypeId == quest.archetypeId then 1 else 0
end

-- Counts a finished session.
function Quests.record(data: any, event: Event)
	for _, list in { data.quests.daily, data.quests.weekly } do
		for _, quest in list do
			quest.progress = math.min(quest.goal, quest.progress + worth(quest, event))
		end
	end
end

-- Pays a finished quest once. Returns the Cash, or nil with the reason.
function Quests.claim(data: any, span: string, index: number): (number?, string?)
	local list = if span == "daily" or span == "weekly" then data.quests[span] else nil
	local quest = list and list[index]
	if not quest then
		return nil, "GONE"
	elseif quest.claimed then
		return nil, "ALREADY_OWNED"
	elseif quest.progress < quest.goal then
		return nil, "NOT_DONE"
	end
	return reward(data, quest), nil
end

local function withCommas(n: number): string
	local text = tostring(math.floor(n))
	return (string.gsub(string.reverse(string.gsub(string.reverse(text), "(%d%d%d)", "%1,")), "^,", ""))
end

function Quests.textOf(quest: Quest): string
	local kind = templates[quest.id].kind
	if kind == "sessions" then
		return string.format("Finish %d sessions", quest.goal)
	elseif kind == "earn" then
		return "Earn " .. withCommas(quest.goal) .. " Cash from clients"
	elseif kind == "great" then
		return string.format("Play %d great sessions", quest.goal)
	end
	return string.format("Host %s %d times", nameOf[quest.archetypeId :: string] or "a client", quest.goal)
end

-- The list for the player's screen.
function Quests.view(data: any, unix: number): { any }
	local rows = {}
	for _, span in { "daily", "weekly" } :: { Span } do
		for index, quest in (data.quests :: any)[span] do
			table.insert(rows, {
				span = span,
				index = index,
				text = Quests.textOf(quest),
				progress = quest.progress,
				goal = quest.goal,
				cash = quest.cash,
				reputation = quest.reputation,
				claimed = quest.claimed,
				endsIn = Quests.endsIn(unix, span),
			})
		end
	end
	return rows
end

-- Saved quests as far as they make sense, for save/Schema.
function Quests.restore(raw: any): State
	local state = Quests.new()
	if typeof(raw) ~= "table" then
		return state
	end
	local function number(value: any): number
		if typeof(value) ~= "number" or value ~= value then
			return 0
		end
		return math.clamp(math.floor(value), 0, MAX_NUMBER)
	end
	local function read(list: any, from: { config.Template }, limit: number): { Quest }
		local kept = {}
		if typeof(list) ~= "table" then
			return kept
		end
		for _, q in list do
			local t = if typeof(q) == "table" then templates[q.id] else nil
			if t and #kept < limit and table.find(from, t) and number(q.goal) > 0 then
				if t.kind ~= "client" or nameOf[q.archetypeId] then
					table.insert(kept, {
						id = t.id,
						goal = number(q.goal),
						progress = math.min(number(q.progress), number(q.goal)),
						cash = number(q.cash),
						reputation = number(q.reputation),
						archetypeId = if t.kind == "client" then q.archetypeId else nil,
						claimed = q.claimed == true,
					})
				end
			end
		end
		return kept
	end
	state.day, state.week = number(raw.day), number(raw.week)
	state.daily = read(raw.daily, config.daily, config.dailyCount)
	state.weekly = read(raw.weekly, config.weekly, config.weeklyCount)
	return state
end

return Quests
