--!strict
-- The people in a player's lobby (M2 K7): hiring and training them, sending them on a break, and showing whoever is on
-- duty. What they do for the clients is in ClientService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local staffList = require(Shared:WaitForChild("config"):WaitForChild("staff") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local ClientFigures = require(lib:WaitForChild("ClientFigures") :: ModuleScript) :: any
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local StaffService = {}

local figures: { [Player]: { [string]: any } } = {}

-- Whoever is on duty stands in the lobby, nobody else.
function StaffService.show(player: Player)
	local data, index = SaveService.get(player), PlotService.indexOf(player)
	if not data or index == nil then
		return
	end
	local list = figures[player] or {}
	figures[player] = list
	for _, person in staffList do
		local on = Actions.onDuty(data, person.id)
		if on and not list[person.id] then
			list[person.id] = ClientFigures.stand(index, person.npc, person.at, person.look)
		elseif not on and list[person.id] then
			ClientFigures.remove(list[person.id])
			list[person.id] = nil
		end
	end
end

local function onHire(player: Player, wanted: unknown)
	if not RateLimit.allow(player, "RequestHire", 2, 4) then
		return
	end
	local data = SaveService.get(player)
	local staffId = Guard.id(wanted)
	if not (data and staffId) then
		return
	end
	local cost, err = Actions.hire(data, EconomyService.context(), staffId)
	if cost then
		EconomyService.logCash(player, true, cost, data.cash, "Staff", staffId)
		EconomyService.push(player)
		StaffService.show(player)
	end
	Net.remote("ActionResult"):FireClient(player, "hire", cost ~= nil, err)
end

local function onTrain(player: Player, wanted: unknown)
	if not RateLimit.allow(player, "RequestTrain", 2, 4) then
		return
	end
	local data = SaveService.get(player)
	local staffId = Guard.id(wanted)
	if not (data and staffId) then
		return
	end
	local cost, err = Actions.train(data, EconomyService.context(), staffId)
	if cost then
		EconomyService.logCash(player, true, cost, data.cash, "Staff", staffId .. "_level")
		EconomyService.push(player)
	end
	Net.remote("ActionResult"):FireClient(player, "train", cost ~= nil, err)
end

local function onDuty(player: Player, wanted: unknown, on: unknown)
	if not RateLimit.allow(player, "RequestDuty", 2, 4) then
		return
	end
	local data = SaveService.get(player)
	local staffId = Guard.id(wanted)
	if not (data and staffId) or typeof(on) ~= "boolean" then
		return
	end
	if Actions.setDuty(data, staffId, on) then
		EconomyService.push(player)
		StaffService.show(player)
		Net.remote("ActionResult"):FireClient(player, "duty", true, nil)
	end
end

function StaffService.init()
	PlotService.onRebuilt(StaffService.show)
	SaveService.onRemoving(function(player)
		for _, figure in figures[player] or {} do
			ClientFigures.remove(figure)
		end
		figures[player] = nil
	end)
end

function StaffService.start()
	Net.remote("RequestHire").OnServerEvent:Connect(onHire)
	Net.remote("RequestDuty").OnServerEvent:Connect(onDuty)
	Net.remote("RequestTrain").OnServerEvent:Connect(onTrain)
end

return StaffService
