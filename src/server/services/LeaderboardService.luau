--!strict
-- The charts in the park (GDD 16.4, audit E2): counts sessions for the week, keeps every player's numbers in ordered data
-- stores, and writes the best on the board (lib/ChartBoard). When the stores do not answer (Studio without access,
-- or an outage) the board shows who plays on this server, and the game goes on as usual.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Charts = require(Shared:WaitForChild("collection"):WaitForChild("Charts") :: ModuleScript) :: any
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local ChartBoard = require(lib:WaitForChild("ChartBoard") :: ModuleScript) :: any
local ClientService = require(script.Parent:WaitForChild("ClientService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local EVERY_SECONDS = 90 -- between two looks at the stores
local FIRST_SECONDS = 8 -- after the server started

local LeaderboardService = {}

local sent: { [string]: { [number]: number } } = {} -- by store: the last number written for a player
local names: { [number]: string } = {} -- by user id; Roblox is asked once
local warned = false

-- Runs `call` with the store of a chart. Nil if there is no answer. Yields.
local function ask(name: string, call: (store: any) -> any): any?
	local ok, result = pcall(function()
		return call(DataStoreService:GetOrderedDataStore(name))
	end)
	if ok then
		return result
	end
	if not warned then
		warned = true -- once is enough: without access every single call fails
		warn("[LeaderboardService] " .. tostring(result))
	end
	return nil
end

-- Stores what this player has, if that changed.
local function save(userId: number, values: { [string]: number })
	for name, value in values do
		local before = sent[name] and sent[name][userId]
		if value ~= (before or 0) then
			local done = ask(name, function(store)
				store:SetAsync(tostring(userId), value)
				return true
			end)
			if done then
				sent[name] = sent[name] or {}
				sent[name][userId] = value
			end
		end
	end
end

local function valuesOf(data: any, unix: number): { [string]: number }
	local values = {}
	for _, chart in Charts.list do
		values[Charts.storeName(chart, unix)] = Charts.value(chart.id, data, unix)
	end
	return values
end

local function nameOf(userId: number): string?
	if not names[userId] then
		local player = Players:GetPlayerByUserId(userId)
		if player then
			names[userId] = player.Name
		else
			local ok, name = pcall(function()
				return Players:GetNameFromUserIdAsync(userId)
			end)
			names[userId] = if ok then name else nil
		end
	end
	return names[userId]
end

local function best(name: string): { any }
	local page = ask(name, function(store)
		return store:GetSortedAsync(false, Charts.PLACES, 1):GetCurrentPage()
	end)
	local list = {}
	for _, entry in page or {} do
		local userId = tonumber(entry.key)
		if userId and typeof(entry.value) == "number" then
			table.insert(list, { userId = userId, value = entry.value })
		end
	end
	return list
end

-- One round: write, read, and paint the board. Yields.
function LeaderboardService.refresh(unix: number)
	local here: { [string]: { any } } = {}
	for _, player in Players:GetPlayers() do
		local data = SaveService.get(player)
		if data then
			local values = valuesOf(data, unix)
			for name, value in values do
				here[name] = here[name] or {}
				table.insert(here[name], { userId = player.UserId, value = value })
			end
			save(player.UserId, values)
		end
	end
	for _, chart in Charts.list do
		local name = Charts.storeName(chart, unix)
		local shown = {}
		for _, entry in Charts.merge(best(name), here[name] or {}) do
			table.insert(
				shown,
				{ name = nameOf(entry.userId) or "Somebody", value = Money.short(entry.value) }
			)
		end
		ChartBoard.show(chart.id, shown)
	end
end

function LeaderboardService.init()
	ClientService.onSettled(function(player)
		local data = SaveService.get(player)
		if data then
			Charts.note(data, os.time())
		end
	end)
	SaveService.onRemoving(function(player)
		local data = SaveService.get(player)
		if data then
			local userId, values = player.UserId, valuesOf(data, os.time())
			task.spawn(function()
				save(userId, values)
				for _, known in sent do
					known[userId] = nil
				end
			end)
		end
	end)
end

function LeaderboardService.start()
	task.wait(FIRST_SECONDS)
	while true do
		local ok, err = pcall(LeaderboardService.refresh, os.time())
		if not ok then
			warn("[LeaderboardService] " .. tostring(err))
		end
		task.wait(EVERY_SECONDS)
	end
end

return LeaderboardService
