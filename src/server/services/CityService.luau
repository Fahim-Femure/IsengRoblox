--!strict
-- Moving to another city (GDD 6, M3 wave C) and the bonuses that stay for good. The rules are in shared/city
-- and game/Actions; this sends everybody home, builds the new plot and saves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local ClientService = require(script.Parent:WaitForChild("ClientService") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any
local StaffService = require(script.Parent:WaitForChild("StaffService") :: ModuleScript) :: any
local TelemetryService = require(script.Parent:WaitForChild("TelemetryService") :: ModuleScript) :: any

local CityService = {}

-- Moves the player if they may (game/Actions). Returns the reason if not.
function CityService.move(player: Player, cityId: string): string?
	local data = SaveService.get(player)
	if not (data and PlotService.hasPlot(player)) then
		return "NO_PLOT"
	end
	local ctx = EconomyService.context()
	local problem = Actions.moveProblem(data, ctx, cityId)
	if problem then
		return problem
	end
	-- Nothing in here yields: either all of it happens, or none.
	ClientService.sendAllHome(player) -- while the studios they leave are still there
	local before = data.cash
	local gained = Actions.move(data, ctx, cityId)
	EconomyService.logCash(player, true, before, 0, "Move", cityId)
	EconomyService.logCash(player, false, data.cash, data.cash, "Move", cityId)
	PlotService.rebuild(player)
	PlotService.bringHome(player)
	TelemetryService.note(player, "moved", cityId, data.city.moves, gained)
	SaveService.save(player)
	EconomyService.push(player)
	Net.remote("ActionResult"):FireClient(player, "move", true, nil, gained)
	return nil
end

local function onMove(player: Player, wanted: unknown)
	if not RateLimit.allow(player, "RequestMove", 1, 2) then
		return
	end
	local cityId = Guard.id(wanted)
	if not (cityId and SaveService.get(player) and PlotService.hasPlot(player)) then
		return
	end
	local problem = CityService.move(player, cityId)
	if problem then
		Net.remote("ActionResult"):FireClient(player, "move", false, problem)
	end
end

local function onBonus(player: Player, wanted: unknown)
	if not RateLimit.allow(player, "RequestBonus", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local bonusId = Guard.id(wanted)
	if not (data and bonusId) then
		return
	end
	local before = data.cash
	local cost, err = Actions.buyBonus(data, bonusId)
	if cost then
		if data.cash > before then
			EconomyService.logCash(player, false, data.cash - before, data.cash, "Bonus", bonusId)
		end
		EconomyService.push(player)
		StaffService.show(player) -- somebody may have joined
	end
	Net.remote("ActionResult"):FireClient(player, "bonus", cost ~= nil, err)
end

function CityService.start()
	Net.remote("RequestMove").OnServerEvent:Connect(onMove)
	Net.remote("RequestBonus").OnServerEvent:Connect(onBonus)
end

return CityService
