--!strict
-- The numbers behind the board in the park (GDD 16.4, audit E2): what a player's collection is worth, and how many sessions
-- they finished this week. Pure. The board is for looking at only: nothing in the game depends on it.
local Collection = require("./Collection")
local Quests = require("../quests/Quests")

export type Week = { id: number, sessions: number } -- 0 = none yet
export type Entry = { userId: number, value: number }

local MOST = 1e12 -- whole numbers a data store can sort, far above anything there is

local Charts = {}

-- `store`: the name of its data store; the weekly one has the week behind it, so every week starts empty.
Charts.list = {
	{
		id = "collection",
		title = "BEST COLLECTIONS",
		unit = "Value",
		store = "TopCollection_v1",
		weekly = false,
	},
	{
		id = "sessions",
		title = "MOST SESSIONS THIS WEEK",
		unit = "Sessions",
		store = "TopSessions_v1_",
		weekly = true,
	},
}
Charts.PLACES = 6 -- large enough to read from the lane

function Charts.new(): Week
	return { id = 0, sessions = 0 }
end

function Charts.restore(raw: any): Week
	local week = Charts.new()
	local function whole(value: any): number
		return if typeof(value) == "number" and value == value
			then math.floor(math.clamp(value, 0, MOST))
			else 0
	end
	if typeof(raw) == "table" then
		week.id, week.sessions = whole(raw.id), whole(raw.sessions)
	end
	return week
end

-- A session is over; `unix`: now, in UTC.
function Charts.note(data: any, unix: number)
	local id = Quests.weekOf(unix)
	if data.week.id ~= id then
		data.week = { id = id, sessions = 0 }
	end
	data.week.sessions = math.min(data.week.sessions + 1, MOST)
end

function Charts.storeName(chart: any, unix: number): string
	return if chart.weekly then chart.store .. Quests.weekOf(unix) else chart.store
end

-- What a player has on a chart. Pieces out of the admin tools count for nothing.
function Charts.value(chartId: string, data: any, unix: number): number
	if chartId == "sessions" then
		return if data.week.id == Quests.weekOf(unix) then data.week.sessions else 0
	end
	local sum = 0
	for _, item in data.collection.items do
		sum += if item.bound then 0 else Collection.worth(item.band)
	end
	return math.min(sum, MOST)
end

-- The best of the stored ones and those who play on this server right now, whose numbers are newer.
function Charts.merge(stored: { Entry }, here: { Entry }): { Entry }
	local values: { [number]: number } = {}
	for _, entry in stored do
		values[entry.userId] = entry.value
	end
	for _, entry in here do
		values[entry.userId] = entry.value
	end
	local list = {}
	for userId, value in values do
		if value > 0 then
			table.insert(list, { userId = userId, value = value })
		end
	end
	table.sort(list, function(a, b)
		return if a.value ~= b.value then a.value > b.value else a.userId < b.userId
	end)
	for i = #list, Charts.PLACES + 1, -1 do
		table.remove(list, i)
	end
	return list
end

return Charts
