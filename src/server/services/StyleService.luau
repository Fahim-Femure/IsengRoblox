--!strict
-- What the player's studios are known for (M2 K6, config/styles): choosing it, and the sign over the door.
-- What it does to the clients is in shared/clients/Style.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Actions = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("game"):WaitForChild("Actions") :: ModuleScript
) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local ClientService = require(script.Parent:WaitForChild("ClientService") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local StyleService = {}

local function onStyle(player: Player, studio: unknown, style: unknown)
	if not RateLimit.allow(player, "RequestStyle", 2, 4) then
		return
	end
	local data = SaveService.get(player)
	local studioId, styleId = Guard.id(studio), Guard.id(style)
	if not (data and studioId and styleId) then
		return
	end
	local busy = ClientService.isBusy(player, studioId)
	local cost, err = Actions.setStyle(data, EconomyService.context(), studioId, styleId, busy)
	if cost then
		if cost > 0 then
			EconomyService.logCash(player, true, cost, data.cash, "Style", styleId)
		end
		EconomyService.push(player)
		PlotService.rebuild(player) -- the sign over the door
	end
	Net.remote("ActionResult"):FireClient(player, "style", cost ~= nil, err)
end

function StyleService.start()
	Net.remote("RequestStyle").OnServerEvent:Connect(onStyle)
end

return StyleService
