--!strict
-- Server owner of every player's wiring state (GDD 3, PLAN.md step 8).
-- Clients only send intents; every argument is validated here before Wiring/Rules run.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local signal = Shared:WaitForChild("signal")
local config = Shared:WaitForChild("config")

local Catalog = require(signal:WaitForChild("Catalog") :: ModuleScript) :: any
local Graph = require(signal:WaitForChild("Graph") :: ModuleScript) :: any
local Hints = require(signal:WaitForChild("Hints") :: ModuleScript) :: any
local Score = require(signal:WaitForChild("Score") :: ModuleScript) :: any
local Wiring = require(signal:WaitForChild("Wiring") :: ModuleScript) :: any
local clients = require(config:WaitForChild("clients") :: ModuleScript) :: any
local layout = require(config:WaitForChild("m0Room") :: ModuleScript) :: any
local remoteNames = require(Shared:WaitForChild("Remotes") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local RoomBuilder = require(lib:WaitForChild("RoomBuilder") :: ModuleScript) :: any
local PlaytestLog = require(lib:WaitForChild("PlaytestLog") :: ModuleScript) :: any

type PlayerState = {
	graph: any,
	room: any,
	slot: number,
}

local MAX_SLOTS = 6

local SignalService = {}

local catalog: any
local requirement: any
local availableCables: { [string]: boolean } = {}
local remotes: { [string]: RemoteEvent } = {}
local states: { [Player]: PlayerState } = {}
local usedSlots: { [number]: boolean } = {}
local roomsFolder: Folder

local function snapshot(state: PlayerState, result: any?): any
	local evaluation = Score.evaluate(state.graph, requirement)
	local items = {}
	for _, item in evaluation.items do
		local path = item.path
		table.insert(items, {
			defId = item.defId,
			weight = item.weight,
			deviceId = item.deviceId,
			complete = if path then path.complete else false,
			score = if path then path.score else 0,
			breakReason = if path then path.breakReason else nil,
			breakAt = if path then path.breakAt else nil,
		})
	end
	local devices = {}
	for _, id in state.graph.deviceOrder do
		table.insert(devices, { id = id, defId = state.graph.devices[id].defId })
	end
	return {
		clientName = requirement.displayName,
		devices = devices,
		connections = state.graph.connections,
		signalScore = evaluation.signalScore,
		items = items,
		result = if result
			then { ok = result.ok, errors = result.errors, warnings = result.warnings }
			else nil,
	}
end

local function push(player: Player, state: PlayerState, result: any?)
	local snap = snapshot(state, result)
	PlaytestLog.state(player, snap)
	remotes.SignalState:FireClient(player, snap)
end

-- The character must stand near the port it touches. Bounds wiring to the player's own room.
local function canReach(player: Player, state: PlayerState, deviceId: string, portId: string): boolean
	local part = state.room.portParts[RoomBuilder.portKey(deviceId, portId)]
	if not part then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - part.Position).Magnitude <= layout.maxReach
end

local function onConnect(
	player: Player,
	aDevice: unknown,
	aPort: unknown,
	bDevice: unknown,
	bPort: unknown,
	cable: unknown
)
	if not RateLimit.allow(player, "RequestConnect", 4, 8) then
		return
	end
	local state = states[player]
	if not state then
		return
	end
	local ad, ap, bd, bp, cableId =
		Guard.id(aDevice), Guard.id(aPort), Guard.id(bDevice), Guard.id(bPort), Guard.id(cable)
	if not (ad and ap and bd and bp and cableId) then
		return
	end
	if not availableCables[cableId] then
		return
	end
	if not (canReach(player, state, ad, ap) and canReach(player, state, bd, bp)) then
		return
	end
	local result = Wiring.connect(
		state.graph,
		{ deviceId = ad, portId = ap },
		{ deviceId = bd, portId = bp },
		cableId
	)
	PlaytestLog.connect(player, result)
	push(player, state, result)
end

local function onDisconnect(player: Player, device: unknown, port: unknown)
	if not RateLimit.allow(player, "RequestDisconnect", 4, 8) then
		return
	end
	local state = states[player]
	if not state then
		return
	end
	local d, p = Guard.id(device), Guard.id(port)
	if not (d and p) then
		return
	end
	if not canReach(player, state, d, p) then
		return
	end
	Wiring.disconnect(state.graph, { deviceId = d, portId = p })
	PlaytestLog.unplug(player)
	push(player, state, nil)
end

local function onHint(player: Player)
	if not RateLimit.allow(player, "RequestHint", 1, 3) then
		return
	end
	local state = states[player]
	if not state then
		return
	end
	PlaytestLog.hint(player)
	local hint = Hints.next(state.graph, requirement, layout.availableCables)
	remotes.HintResult:FireClient(player, hint)
end

local function claimSlot(): number?
	for slot = 0, MAX_SLOTS - 1 do
		if not usedSlots[slot] then
			usedSlots[slot] = true
			return slot
		end
	end
	return nil
end

local function placeCharacter(state: PlayerState, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	task.wait(0.1) -- let the default spawn finish before moving the character
	if root then
		character:PivotTo(state.room.startCFrame)
	end
end

local function onPlayerAdded(player: Player)
	if states[player] then
		return
	end
	local slot = claimSlot()
	if slot == nil then
		warn("[SignalService] no free room slot for " .. player.Name)
		return
	end
	local graph = Graph.new(catalog)
	for _, device in layout.devices do
		local ok, err = Graph.addDevice(graph, device.id, device.defId)
		assert(ok, err)
	end
	local origin = Vector3.new(slot * layout.roomSpacing, 1, 60)
	local room = RoomBuilder.build(player, origin, layout, catalog, roomsFolder)
	local state: PlayerState = { graph = graph, room = room, slot = slot }
	PlaytestLog.begin(player)
	states[player] = state

	player.CharacterAdded:Connect(function(character)
		placeCharacter(state, character)
	end)
	if player.Character then
		task.spawn(placeCharacter, state, player.Character)
	end
	push(player, state, nil)
end

local function onPlayerRemoving(player: Player)
	local state = states[player]
	if not state then
		return
	end
	states[player] = nil
	usedSlots[state.slot] = nil
	state.room.folder:Destroy()
end

function SignalService.init()
	catalog = Catalog.default()
	local problems = Catalog.validate(catalog)
	if #problems > 0 then
		warn("[SignalService] catalog problems:\n" .. table.concat(problems, "\n"))
	end
	for _, client in clients do
		if client.id == layout.clientId then
			requirement = client
		end
	end
	assert(requirement, "SignalService: unknown client " .. tostring(layout.clientId))
	for _, id in layout.availableCables do
		assert(catalog.cables[id], "SignalService: unknown cable " .. id)
		availableCables[id] = true
	end

	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in remoteNames do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		remotes[name] = remote
	end
	folder.Parent = ReplicatedStorage

	roomsFolder = Instance.new("Folder")
	roomsFolder.Name = "Rooms"
	roomsFolder.Parent = Workspace
end

function SignalService.start()
	remotes.RequestConnect.OnServerEvent:Connect(onConnect)
	remotes.RequestDisconnect.OnServerEvent:Connect(onDisconnect)
	remotes.RequestHint.OnServerEvent:Connect(onHint)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	print("[Server] Rent the Studio booted. Signal self-check OK")
end

return SignalService
