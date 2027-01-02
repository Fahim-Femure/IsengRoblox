--!strict
-- Studios as things players buy and put on their plot (D54): build, move, sell. The rules are in game/Actions and
-- plot/Site; the client only says what it wants and where.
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
local TelemetryService = require(script.Parent:WaitForChild("TelemetryService") :: ModuleScript) :: any

local FARTHEST = 1000 -- studs; more than any plot

local BuildService = {}

local function reply(player: Player, action: string, ok: boolean, err: string?, detail: any?)
	Net.remote("ActionResult"):FireClient(player, action, ok, err, detail)
end

-- The save of a player who has a plot.
local function dataOf(player: Player): any?
	return if PlotService.hasPlot(player) then SaveService.get(player) else nil
end

local function spotFrom(x: unknown, z: unknown, turn: unknown): any?
	local px, pz, r = Guard.number(x, 0, FARTHEST), Guard.number(z, 0, FARTHEST), Guard.number(turn, 0, 360)
	return if px and pz and r then { x = px, z = pz, r = r } else nil
end

local function onBuild(player: Player, kind: unknown, x: unknown, z: unknown, turn: unknown)
	if not RateLimit.allow(player, "RequestBuild", 2, 4) then
		return
	end
	local data, typeId, spot = dataOf(player), Guard.id(kind), spotFrom(x, z, turn)
	if not (data and typeId and spot) then
		return
	end
	local built, err = Actions.build(data, EconomyService.context(), typeId, spot)
	if not built then
		reply(player, "build", false, err)
		return
	end
	if built.cost > 0 then
		EconomyService.logCash(player, true, built.cost, data.cash, "Studio", typeId)
	end
	TelemetryService.note(player, "built", typeId)
	PlotService.rebuild(player)
	PlotService.makeRoom(player, built.studioId)
	EconomyService.push(player)
	reply(player, "build", true, nil, built.studioId)
end

local function onRelocate(player: Player, studio: unknown, x: unknown, z: unknown, turn: unknown)
	if not RateLimit.allow(player, "RequestRelocate", 2, 4) then
		return
	end
	local data, studioId, spot = dataOf(player), Guard.id(studio), spotFrom(x, z, turn)
	if not (data and studioId and spot) then
		return
	end
	local ok, err = Actions.relocate(data, studioId, spot, ClientService.isBusy(player, studioId))
	if ok then
		PlotService.rebuild(player)
		PlotService.makeRoom(player, studioId)
		EconomyService.push(player)
	end
	reply(player, "relocate", ok, err, studioId)
end

local function onSell(player: Player, studio: unknown)
	if not RateLimit.allow(player, "RequestSell", 1, 2) then
		return
	end
	local data, studioId = dataOf(player), Guard.id(studio)
	if not (data and studioId) then
		return
	end
	local value, err = Actions.sell(data, studioId, ClientService.isBusy(player, studioId))
	if value then
		if value > 0 then
			EconomyService.logCash(player, false, value, data.cash, "Studio", studioId)
		end
		TelemetryService.note(player, "sold", studioId)
		PlotService.rebuild(player)
		EconomyService.push(player)
	end
	reply(player, "sell", value ~= nil, err, value)
end

local function onRoof(player: Player, on: unknown)
	if not RateLimit.allow(player, "RequestRoof", 2, 4) then
		return
	end
	local data = dataOf(player)
	if data and typeof(on) == "boolean" and Actions.setRoof(data, on) then
		EconomyService.push(player)
	end
end

local function onSound(player: Player, mode: unknown)
	if not RateLimit.allow(player, "RequestSound", 2, 4) then
		return
	end
	local data = dataOf(player)
	if data and typeof(mode) == "string" and Actions.setSound(data, mode) then
		EconomyService.push(player)
	end
end

function BuildService.start()
	Net.remote("RequestBuild").OnServerEvent:Connect(onBuild)
	Net.remote("RequestRelocate").OnServerEvent:Connect(onRelocate)
	Net.remote("RequestSell").OnServerEvent:Connect(onSell)
	Net.remote("RequestRoof").OnServerEvent:Connect(onRoof)
	Net.remote("RequestSound").OnServerEvent:Connect(onSound)
end

return BuildService
