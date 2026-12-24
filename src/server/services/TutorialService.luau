--!strict
-- First-5-minutes tutorial (GDD 9). The current step is derived from game state (shared Tutorial),
-- re-checked after every state push, and sent to the client. "ack" steps are confirmed by the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tutorial = require(Shared:WaitForChild("tutorial"):WaitForChild("Tutorial") :: ModuleScript) :: any
local steps = require(Shared:WaitForChild("config"):WaitForChild("tutorial") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local ClientService = require(script.Parent:WaitForChild("ClientService") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any
local StudioService = require(script.Parent:WaitForChild("StudioService") :: ModuleScript) :: any
local TelemetryService = require(script.Parent:WaitForChild("TelemetryService") :: ModuleScript) :: any

local TutorialService = {}

local ready: { [Player]: boolean } = {}
local lastIndex: { [Player]: number } = {}

local function progressOf(player: Player, data: any): any
	local owned, placed = {}, {}
	for _, item in data.inventory.items do
		owned[item.defId] = (owned[item.defId] or 0) + 1
		if item.spot then
			placed[item.defId] = (placed[item.defId] or 0) + 1
		end
	end
	return {
		claimed = PlotService.hasPlot(player),
		acks = data.tutorial.acks,
		owned = owned,
		placed = placed,
		-- The client itself is not saved: after leaving mid-visit the player accepts a new one.
		accepted = if data.stats.sessions > 0 or ClientService.hasActive(player)
			then data.stats.accepted
			else 0,
		ready = ready[player] == true,
		sessions = data.stats.sessions,
	}
end

function TutorialService.refresh(player: Player)
	local data = SaveService.get(player)
	if not data then
		return
	end
	if data.tutorial.done then
		Net.remote("TutorialState"):FireClient(player, nil)
		return
	end
	local progress = progressOf(player, data)
	local step, index = Tutorial.current(steps, progress)
	local previous = lastIndex[player]
	if previous == nil then
		lastIndex[player] = index -- first look after joining: do not re-log earlier steps
	elseif index > previous then
		for done = previous, index - 1 do
			TelemetryService.tutorialStep(player, done, steps[done].id)
		end
		lastIndex[player] = index
	end
	if step == nil then
		data.tutorial.done = true
		print("[Playtest] " .. player.Name .. " finished the tutorial")
		Net.remote("TutorialState"):FireClient(player, nil)
		return
	end
	Net.remote("TutorialState"):FireClient(player, {
		id = step.id,
		text = Tutorial.textOf(step, ClientService.isPlaying(player), progress),
		index = index,
		total = #steps,
		needsAck = step.condition.kind == "ack",
	})
end

local function onAck(player: Player, stepId: unknown)
	if not RateLimit.allow(player, "RequestTutorialAck", 2, 4) then
		return
	end
	local data = SaveService.get(player)
	local id = Guard.id(stepId)
	if not (data and id) then
		return
	end
	for _, step in steps do
		if step.id == id and step.condition.kind == "ack" then
			data.tutorial.acks[id] = true
			TutorialService.refresh(player)
			return
		end
	end
end

function TutorialService.init()
	EconomyService.onPushed(TutorialService.refresh)
	StudioService.onPushed(function(player, studioId, snap)
		if ClientService.requirementFor(player, studioId) then
			ready[player] = snap.ready == true
		end
		TutorialService.refresh(player)
	end)
	ClientService.onStarted(TutorialService.refresh)
	ClientService.onSettled(function(player)
		ready[player] = false
		TutorialService.refresh(player)
	end)
	SaveService.onRemoving(function(player)
		ready[player] = nil
		lastIndex[player] = nil
	end)
end

function TutorialService.start()
	Net.remote("RequestTutorialAck").OnServerEvent:Connect(onAck)
end

return TutorialService
