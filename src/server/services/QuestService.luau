--!strict
-- Daily and weekly quests (M2 K9): hands out new ones, counts finished sessions, pays rewards. The rules
-- are in shared/quests; the list reaches the player's screen with PlayerState.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Quests = require(Shared:WaitForChild("quests"):WaitForChild("Quests") :: ModuleScript) :: any
local archetypes = require(Shared:WaitForChild("config"):WaitForChild("archetypes") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local ClientService = require(script.Parent:WaitForChild("ClientService") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local CHECK_SECONDS = 20 -- how often a new day is looked for
local MAX_INDEX = 10

local QuestService = {}

local function refresh(player: Player)
	local data = SaveService.get(player)
	if not data or not PlotService.hasPlot(player) then
		return
	end
	local servable = Actions.servable(data, archetypes, {})
	local changed, paid = Quests.refresh(data, os.time(), player.UserId, servable)
	if paid > 0 then
		EconomyService.logCash(player, false, paid, data.cash, "Quest", "unclaimed")
		Net.remote("ActionResult"):FireClient(player, "questsPaid", true, nil)
	end
	if changed then
		EconomyService.push(player)
	end
end

local function onClaim(player: Player, span: unknown, index: unknown)
	if not RateLimit.allow(player, "RequestClaimQuest", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local which, place = Guard.id(span), Guard.int(index, 1, MAX_INDEX)
	if not (data and which and place) then
		return
	end
	local cash, err = Quests.claim(data, which, place)
	if cash then
		EconomyService.logCash(player, false, cash, data.cash, "Quest", which)
		EconomyService.push(player)
	end
	Net.remote("ActionResult"):FireClient(player, "quest", cash ~= nil, err)
end

function QuestService.init()
	-- After the plot is claimed, and after a new room.
	PlotService.onRebuilt(refresh)
	ClientService.onSettled(function(player, result)
		local data = SaveService.get(player)
		if data and #data.quests.daily > 0 then
			Quests.record(data, { pay = result.pay, tier = result.tier, archetypeId = result.archetypeId })
			EconomyService.push(player)
		end
	end)
end

function QuestService.start()
	Net.remote("RequestClaimQuest").OnServerEvent:Connect(onClaim)
	while true do
		task.wait(CHECK_SECONDS)
		for _, player in Players:GetPlayers() do
			refresh(player)
		end
	end
end

return QuestService
