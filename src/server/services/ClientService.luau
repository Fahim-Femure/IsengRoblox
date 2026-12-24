--!strict
-- Clients (GDD 4, D27 K7): a per-player queue, accept/decline, one active session at a time, an NPC
-- in the studio, and payout through Actions.settle when the session ends. Queue and session live in
-- memory (not saved): leaving ends them without pay.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Queue = require(Shared:WaitForChild("clients"):WaitForChild("Queue") :: ModuleScript) :: any
local Satisfaction =
	require(Shared:WaitForChild("clients"):WaitForChild("Satisfaction") :: ModuleScript) :: any
local Score = require(Shared:WaitForChild("signal"):WaitForChild("Score") :: ModuleScript) :: any
local Session = require(Shared:WaitForChild("clients"):WaitForChild("Session") :: ModuleScript) :: any
local archetypeList = require(config:WaitForChild("archetypes") :: ModuleScript) :: any
local economy = require(config:WaitForChild("economy") :: ModuleScript) :: any
local npcList = require(config:WaitForChild("npcs") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local AssetLibrary = require(lib:WaitForChild("AssetLibrary") :: ModuleScript) :: any
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any
local StudioService = require(script.Parent:WaitForChild("StudioService") :: ModuleScript) :: any

local TICK_SECONDS = 1
local LEAVE_SECONDS = 1.6 -- the NPC walks out before it is removed (NpcController.WALK_SECONDS)
local TUTORIAL_ARCHETYPE = "solo_acoustic"

type Active = { session: any, archetype: any, npc: any, model: Model? }
type PlayerClients = { queue: any, npcOf: { [number]: any }, active: Active? }

local ClientService = {}

local archetypes: { [string]: any } = {}
local npcsByArchetype: { [string]: { any } } = {}
local states: { [Player]: PlayerClients } = {}
local npcFolder: Folder
local startedCallbacks: { (player: Player) -> () } = {}
local settledCallbacks: { (player: Player, result: any) -> () } = {}

local function requirementOf(archetype: any): any
	return { id = archetype.id, displayName = archetype.displayName, items = archetype.items }
end

-- Called when a client starts playing (tutorial).
function ClientService.onStarted(callback: (player: Player) -> ())
	table.insert(startedCallbacks, callback)
end

-- Called after every settled session (tutorial, telemetry).
function ClientService.onSettled(callback: (player: Player, result: any) -> ())
	table.insert(settledCallbacks, callback)
end

-- The active client's needs, if that client is in this studio.
function ClientService.requirementFor(player: Player, studioId: string): any?
	local st = states[player]
	local active = st and st.active
	if active and active.session.studioId == studioId then
		return requirementOf(active.archetype)
	end
	return nil
end

function ClientService.hasActive(player: Player): boolean
	local st = states[player]
	return st ~= nil and st.active ~= nil
end

function ClientService.isPlaying(player: Player): boolean
	local st = states[player]
	return st ~= nil and st.active ~= nil and st.active.session.state == "playing"
end

local function push(player: Player)
	local st = states[player]
	if not st then
		return
	end
	local now = os.clock()
	local waiting = {}
	for _, w in st.queue.waiting do
		local npc = st.npcOf[w.id]
		table.insert(waiting, {
			id = w.id,
			archetypeId = w.archetypeId,
			name = if npc then npc.name else "Client",
			leavesIn = math.max(0, economy.queue.patienceSeconds - (now - w.arrivedAt)),
		})
	end
	local active = nil
	if st.active then
		local a = st.active
		active = {
			id = a.session.clientId,
			name = a.npc.name,
			archetypeId = a.archetype.id,
			studioId = a.session.studioId,
			state = a.session.state,
			remaining = Session.remaining(a.session, now),
		}
	end
	Net.remote("ClientState"):FireClient(player, { waiting = waiting, active = active })
end

local function pickNpc(archetypeId: string, waitingId: number): any
	local list = npcsByArchetype[archetypeId] or {}
	if #list == 0 then
		return { id = "none", name = "Client", skin = "#C99872", top = "#6E6A74", bottom = "#45434A" }
	end
	return list[(waitingId - 1) % #list + 1]
end

local function nameTag(figure: Model, name: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(4, 0.9)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(0xFA, 0xF6, 0xEF)
	text.TextStrokeTransparency = 0.4
	text.Text = name
	text.Parent = gui
	gui.Parent = figure:FindFirstChild(figure.Name .. "_UpperTorso") or figure
end

-- May yield while Roblox builds a rig: callers must re-check their state afterwards.
local function spawnNpc(player: Player, studioId: string, npc: any): Model?
	local plot = PlotService.folderOf(player)
	local studios = plot and plot:FindFirstChild("Studios")
	local studio = studios and studios:FindFirstChild(studioId)
	local floor = studio and studio:FindFirstChild("StudioFloor")
	if not (floor and floor:IsA("BasePart")) then
		return nil
	end
	-- In front of the instruments, facing the street and the rack view.
	local spot = floor.CFrame * CFrame.new(0, floor.Size.Y / 2, -floor.Size.Z / 2 + 8)
	local figure = AssetLibrary.clone("CH_" .. npc.id .. "_" .. npc.name, spot, nil, npcFolder)
	if figure then
		figure.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		nameTag(figure, npc.name)
		return figure
	end
	-- Models not imported: a plain Roblox rig in the NPC's colours.
	local desc = Instance.new("HumanoidDescription")
	local skin, top, bottom = Color3.fromHex(npc.skin), Color3.fromHex(npc.top), Color3.fromHex(npc.bottom)
	desc.HeadColor = skin
	desc.TorsoColor = top
	desc.LeftArmColor = top
	desc.RightArmColor = top
	desc.LeftLegColor = bottom
	desc.RightLegColor = bottom
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[ClientService] NPC rig failed: " .. tostring(model))
		return nil
	end
	model.Name = npc.name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = npc.name
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = true
	end
	-- In front of the instruments, low enough in the rack view not to cover any port.
	local pos = floor.CFrame * Vector3.new(0, floor.Size.Y / 2 + 3, -floor.Size.Z / 2 + 8)
	model:PivotTo(CFrame.lookAt(pos, pos + floor.CFrame.ZVector))
	model.Parent = npcFolder
	return model
end

-- Drops the active client; its NPC walks out.
local function clearActive(player: Player)
	local st = states[player]
	local active = st and st.active
	if not active then
		return
	end
	st.active = nil
	if active.model then
		active.model:SetAttribute("Leaving", true)
		Debris:AddItem(active.model, LEAVE_SECONDS)
		active.model = nil
	end
end

-- How well the active client's studio is wired right now.
local function evaluateActive(data: any, a: Active): any
	local graph = Actions.buildGraph(data, EconomyService.context(), a.session.studioId)
	return Score.evaluate(graph, requirementOf(a.archetype))
end

local function settle(player: Player)
	local st = states[player]
	local data = SaveService.get(player)
	if not (st and st.active and data) then
		return
	end
	local a = st.active
	local ctx = EconomyService.context()
	local studioId = a.session.studioId
	local evaluation = evaluateActive(data, a)
	local result = Actions.settle(data, ctx, a.archetype, evaluation, Actions.comfort(data, ctx, studioId))
	EconomyService.logCash(player, false, result.pay, data.cash, "Session", a.archetype.id)
	result.name = a.npc.name
	result.archetypeId = a.archetype.id
	Net.remote("SessionResult"):FireClient(player, result)
	clearActive(player)
	StudioService.push(player, studioId, nil)
	EconomyService.push(player)
	push(player)
	for _, callback in settledCallbacks do
		task.spawn(callback, player, result)
	end
end

local function tickPlayer(player: Player, st: PlayerClients, now: number)
	local data = SaveService.get(player)
	if not data then
		return
	end
	local inTutorial = data.stats.sessions == 0
	if inTutorial then
		-- Tutorial clients wait as long as the player needs.
		for _, w in st.queue.waiting do
			w.arrivedAt = now
		end
	end
	-- Nobody comes before there is a plot, nor to a studio that cannot take its first client yet.
	if
		not PlotService.hasPlot(player)
		or (inTutorial and not Actions.firstGearPlaced(data, EconomyService.context()))
	then
		st.queue.nextArrival = now + economy.queue.firstArrivalSeconds
	end
	-- Until the first finished session (also after leaving halfway through it).
	local force = if inTutorial then TUTORIAL_ARCHETYPE else nil
	local changed = false
	local r = Queue.tick(st.queue, now, data.reputation, archetypeList, force)
	for _, w in r.arrived do
		st.npcOf[w.id] = pickNpc(w.archetypeId, w.id)
		changed = true
	end
	for _, w in r.left do
		st.npcOf[w.id] = nil
		changed = true
	end
	if st.active and Session.finish(st.active.session, now) then
		settle(player)
		return
	end
	if changed or (st.active and st.active.session.state == "playing") then
		push(player)
	end
end

local function onAccept(player: Player, clientId: unknown, studio: unknown)
	if not RateLimit.allow(player, "RequestAccept", 2, 4) then
		return
	end
	local st = states[player]
	local data = SaveService.get(player)
	local id = Guard.int(clientId, 1, 1e9)
	local studioId = Guard.id(studio)
	if not (st and data and id and studioId) then
		return
	end
	local function fail(err: string)
		Net.remote("ActionResult"):FireClient(player, "accept", false, err)
	end
	if st.active then
		return fail("BUSY")
	end
	if not (data.studios[studioId] and data.studios[studioId].unlocked) then
		return fail("STUDIO_LOCKED")
	end
	local waiting
	for _, w in st.queue.waiting do
		if w.id == id then
			waiting = w
		end
	end
	if not waiting then
		return fail("GONE")
	end
	local archetype = archetypes[waiting.archetypeId]
	if not Satisfaction.canServe(Actions.placedDefs(data, studioId), archetype.items) then
		return fail("NOT_SERVABLE")
	end
	Queue.take(st.queue, id)
	local npc = st.npcOf[id] or pickNpc(archetype.id, id)
	st.npcOf[id] = nil
	local session = Session.new(id, archetype.id, studioId)
	Session.seat(session)
	-- Claim the studio before anything yields, so a second accept is refused as BUSY.
	local active: Active = { session = session, archetype = archetype, npc = npc, model = nil }
	st.active = active
	data.stats.accepted += 1
	task.spawn(function()
		local model = spawnNpc(player, studioId, npc)
		if model == nil then
			return
		end
		if states[player] == st and st.active == active then
			active.model = model
		else
			model:Destroy() -- the client or the player left while the rig was being built
		end
	end)
	Net.remote("ActionResult"):FireClient(player, "accept", true, nil)
	push(player)
	StudioService.push(player, studioId, nil)
	EconomyService.push(player)
end

local function onDecline(player: Player, clientId: unknown)
	if not RateLimit.allow(player, "RequestDecline", 2, 4) then
		return
	end
	local st = states[player]
	local id = Guard.int(clientId, 1, 1e9)
	if not (st and id) then
		return
	end
	if Queue.decline(st.queue, id) then
		st.npcOf[id] = nil
		push(player)
	end
end

local function onStart(player: Player)
	if not RateLimit.allow(player, "RequestStartSession", 2, 4) then
		return
	end
	local st = states[player]
	local data = SaveService.get(player)
	if not (st and st.active and data) then
		return
	end
	-- The first session teaches wiring, so it only starts once the studio works.
	if data.stats.sessions == 0 and not Actions.isReady(evaluateActive(data, st.active)) then
		Net.remote("ActionResult"):FireClient(player, "start", false, "NOT_READY")
		return
	end
	local ok, err = Session.start(st.active.session, os.clock(), st.active.archetype.sessionSeconds)
	if ok and st.active.model then
		st.active.model:SetAttribute("Playing", true)
	end
	Net.remote("ActionResult"):FireClient(player, "start", ok, err)
	push(player)
	if ok then
		for _, callback in startedCallbacks do
			task.spawn(callback, player)
		end
	end
end

function ClientService.init()
	for _, a in archetypeList do
		archetypes[a.id] = a
	end
	for _, n in npcList do
		npcsByArchetype[n.archetypeId] = npcsByArchetype[n.archetypeId] or {}
		table.insert(npcsByArchetype[n.archetypeId], n)
	end
	npcFolder = Instance.new("Folder")
	npcFolder.Name = "Npcs"
	npcFolder.Parent = Workspace
	StudioService.setRequirementProvider(ClientService.requirementFor)
	SaveService.onLoaded(function(player)
		states[player] =
			{ queue = Queue.new(economy.queue, os.clock(), player.UserId), npcOf = {}, active = nil }
		push(player)
	end)
	SaveService.onRemoving(function(player)
		clearActive(player)
		states[player] = nil
	end)
end

function ClientService.start()
	Net.remote("RequestAccept").OnServerEvent:Connect(onAccept)
	Net.remote("RequestDecline").OnServerEvent:Connect(onDecline)
	Net.remote("RequestStartSession").OnServerEvent:Connect(onStart)
	while true do
		task.wait(TICK_SECONDS)
		local now = os.clock()
		for player, st in states do
			local ok, err = pcall(tickPlayer, player, st, now)
			if not ok then
				warn("[ClientService] tick failed: " .. tostring(err))
			end
		end
	end
end

return ClientService
