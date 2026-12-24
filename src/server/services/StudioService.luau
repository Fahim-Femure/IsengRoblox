--!strict
-- Wiring inside a player's studios (M0 SignalService, now per studio and saved). The graph of each
-- studio is rebuilt from save data; cables are saved through Actions. Every remote argument is
-- validated (Guard), rate-limited, and checked against the player's own plot and reach.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Hints = require(Shared:WaitForChild("signal"):WaitForChild("Hints") :: ModuleScript) :: any
local Score = require(Shared:WaitForChild("signal"):WaitForChild("Score") :: ModuleScript) :: any
local archetypes = require(Shared:WaitForChild("config"):WaitForChild("archetypes") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local PlaytestLog = require(lib:WaitForChild("PlaytestLog") :: ModuleScript) :: any
local PlotBuilder = require(lib:WaitForChild("PlotBuilder") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local MAX_REACH = 40 -- studs from the character to a port it wires

local StudioService = {}

-- The active client of a studio decides what the HUD and hints aim for (set by ClientService). Without one
-- it is Actions.guideFor.
local requirementProvider: ((player: Player, studioId: string) -> any?)? = nil
local afterPush: { (player: Player, studioId: string, snap: any) -> () } = {}

function StudioService.setRequirementProvider(provider: (player: Player, studioId: string) -> any?)
	requirementProvider = provider
end

function StudioService.onPushed(callback: (player: Player, studioId: string, snap: any) -> ())
	table.insert(afterPush, callback)
end

local function requirementFor(player: Player, data: any, studioId: string): any
	local r = if requirementProvider then requirementProvider(player, studioId) else nil
	if r then
		return r
	end
	local a = Actions.guideFor(data, EconomyService.context(), studioId, archetypes)
	return { id = a.id, displayName = a.displayName, items = a.items }
end

local ports: { [Player]: { [string]: BasePart } } = {}

local function indexPorts(player: Player)
	local map: { [string]: BasePart } = {}
	local folder = PlotService.folderOf(player)
	if folder then
		for _, inst in folder:GetDescendants() do
			if inst:IsA("BasePart") then
				local s, d, p =
					inst:GetAttribute("StudioId"), inst:GetAttribute("DeviceId"), inst:GetAttribute("PortId")
				if typeof(s) == "string" and typeof(d) == "string" and typeof(p) == "string" then
					map[PlotBuilder.portKey(s, d, p)] = inst
				end
			end
		end
	end
	ports[player] = map
end

local function snapshot(player: Player, data: any, studioId: string, result: any?): any
	local ctx = EconomyService.context()
	local graph = Actions.buildGraph(data, ctx, studioId)
	local requirement = requirementFor(player, data, studioId)
	local room = Actions.roomFactor(data, ctx, studioId)
	local evaluation = Score.evaluate(graph, requirement, { roomFactor = room })
	local items = {}
	for _, item in evaluation.items do
		local path = item.path
		table.insert(items, {
			-- What they play, which may be better than what they asked for.
			defId = if item.deviceId then graph.devices[item.deviceId].defId else item.defId,
			weight = item.weight,
			deviceId = item.deviceId,
			complete = if path then path.complete else false,
			score = if path then path.score else 0,
			breakReason = if path then path.breakReason else nil,
			breakAt = if path then path.breakAt else nil,
			live = if path then path.live else 0,
			outputs = if path then path.outputs else 1,
		})
	end
	local devices = {}
	for _, id in graph.deviceOrder do
		table.insert(devices, { id = id, defId = graph.devices[id].defId })
	end
	return {
		archetypeId = requirement.id,
		ready = Actions.isReady(evaluation),
		devices = devices,
		connections = graph.connections,
		signalScore = evaluation.signalScore,
		room = room,
		items = items,
		result = if result
			then { ok = result.ok, errors = result.errors, warnings = result.warnings }
			else nil,
	}
end

function StudioService.push(player: Player, studioId: string, result: any?)
	local data = SaveService.get(player)
	if not data or not data.studios[studioId] or not data.studios[studioId].unlocked then
		return
	end
	local snap = snapshot(player, data, studioId, result)
	PlaytestLog.state(player, snap)
	Net.remote("SignalState"):FireClient(player, studioId, snap)
	for _, callback in afterPush do
		task.spawn(callback, player, studioId, snap)
	end
end

function StudioService.pushAll(player: Player)
	local data = SaveService.get(player)
	if not data then
		return
	end
	for studioId, s in data.studios do
		if s.unlocked then
			StudioService.push(player, studioId, nil)
		end
	end
end

local function canReach(player: Player, studioId: string, deviceId: string, portId: string): boolean
	local map = ports[player]
	local p = map and map[PlotBuilder.portKey(studioId, deviceId, portId)]
	if not p then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - p.Position).Magnitude <= MAX_REACH
end

local function onConnect(
	player: Player,
	studio: unknown,
	aDevice: unknown,
	aPort: unknown,
	bDevice: unknown,
	bPort: unknown,
	cable: unknown
)
	if not RateLimit.allow(player, "RequestConnect", 4, 8) then
		return
	end
	local data = SaveService.get(player)
	local s, ad, ap, bd, bp, c =
		Guard.id(studio),
		Guard.id(aDevice),
		Guard.id(aPort),
		Guard.id(bDevice),
		Guard.id(bPort),
		Guard.id(cable)
	if not (data and s and ad and ap and bd and bp and c) then
		return
	end
	if not (canReach(player, s, ad, ap) and canReach(player, s, bd, bp)) then
		return
	end
	local result, err = Actions.connect(
		data,
		EconomyService.context(),
		s,
		{ deviceId = ad, portId = ap },
		{ deviceId = bd, portId = bp },
		c
	)
	if err then
		Net.remote("ActionResult"):FireClient(player, "connect", false, err)
		return
	end
	PlaytestLog.connect(player, result)
	StudioService.push(player, s, result)
end

local function onDisconnect(player: Player, studio: unknown, device: unknown, port: unknown)
	if not RateLimit.allow(player, "RequestDisconnect", 4, 8) then
		return
	end
	local data = SaveService.get(player)
	local s, d, p = Guard.id(studio), Guard.id(device), Guard.id(port)
	if not (data and s and d and p) or not canReach(player, s, d, p) then
		return
	end
	if Actions.disconnect(data, s, { deviceId = d, portId = p }) then
		PlaytestLog.unplug(player)
	end
	StudioService.push(player, s, nil)
end

local function onHint(player: Player, studio: unknown)
	if not RateLimit.allow(player, "RequestHint", 1, 3) then
		return
	end
	local data = SaveService.get(player)
	local s = Guard.id(studio)
	if not (data and s and data.studios[s] and data.studios[s].unlocked) then
		return
	end
	PlaytestLog.hint(player)
	local cables = {}
	for cableId, owned in data.cables do
		if owned then
			table.insert(cables, cableId)
		end
	end
	local graph = Actions.buildGraph(data, EconomyService.context(), s)
	Net.remote("HintResult"):FireClient(player, s, Hints.next(graph, requirementFor(player, data, s), cables))
end

function StudioService.init()
	PlotService.onRebuilt(function(player)
		indexPorts(player)
		StudioService.pushAll(player)
	end)
	SaveService.onLoaded(function(player)
		PlaytestLog.begin(player)
	end)
	SaveService.onRemoving(function(player)
		ports[player] = nil
	end)
end

function StudioService.start()
	Net.remote("RequestConnect").OnServerEvent:Connect(onConnect)
	Net.remote("RequestDisconnect").OnServerEvent:Connect(onDisconnect)
	Net.remote("RequestHint").OnServerEvent:Connect(onHint)
	print("[Server] Rent the Studio booted (M1). Studio wiring ready")
end

return StudioService
