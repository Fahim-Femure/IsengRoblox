--!strict
-- Clients (GDD 4, D27 K7, D36, M2 K2): they walk up to the plot and wait in line, the player accepts or
-- declines, each studio takes one at a time, they play, and Actions.settle pays when the session ends.
-- Queue and sessions live in memory (not saved): leaving ends them without pay.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local Inventory = require(Shared:WaitForChild("studio"):WaitForChild("Inventory") :: ModuleScript) :: any
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Queue = require(Shared:WaitForChild("clients"):WaitForChild("Queue") :: ModuleScript) :: any
local Satisfaction =
	require(Shared:WaitForChild("clients"):WaitForChild("Satisfaction") :: ModuleScript) :: any
local Score = require(Shared:WaitForChild("signal"):WaitForChild("Score") :: ModuleScript) :: any
local Session = require(Shared:WaitForChild("clients"):WaitForChild("Session") :: ModuleScript) :: any
local Sessions = require(Shared:WaitForChild("clients"):WaitForChild("Sessions") :: ModuleScript) :: any
local archetypeList = require(config:WaitForChild("archetypes") :: ModuleScript) :: any
local economy = require(config:WaitForChild("economy") :: ModuleScript) :: any
local npcList = require(config:WaitForChild("npcs") :: ModuleScript) :: any
local studioList = require(config:WaitForChild("studios") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local ClientFigures = require(lib:WaitForChild("ClientFigures") :: ModuleScript) :: any
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any
local StudioService = require(script.Parent:WaitForChild("StudioService") :: ModuleScript) :: any

local TICK_SECONDS = 1
local TUTORIAL_ARCHETYPE = "solo_acoustic"

-- `figure` is what walks around in the world (ClientFigures).
type Guest = { npc: any, figure: any, place: number } -- place in the waiting line
type Active = { session: any, archetype: any, npc: any, figure: any }
type PlayerClients = { queue: any, guests: { [number]: Guest }, active: { [string]: Active } } -- by studio

local ClientService = {}

local archetypes: { [string]: any } = {}
local npcsByArchetype: { [string]: { any } } = {}
local states: { [Player]: PlayerClients } = {}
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

-- The needs of the client in this studio, if there is one.
function ClientService.requirementFor(player: Player, studioId: string): any?
	local st = states[player]
	local active = st and st.active[studioId]
	return if active then requirementOf(active.archetype) else nil
end

function ClientService.hasActive(player: Player): boolean
	local st = states[player]
	return st ~= nil and next(st.active) ~= nil
end

function ClientService.isPlaying(player: Player): boolean
	local st = states[player]
	return st ~= nil and Sessions.isPlaying(st.active)
end

-- Seconds until a figure is where it is going.
local function comingIn(figure: any): number
	return math.max(0, ClientFigures.arrivesAt(figure) - Workspace:GetServerTimeNow())
end

local function push(player: Player)
	local st = states[player]
	if not st then
		return
	end
	local now = os.clock()
	local waiting = {}
	for _, w in st.queue.waiting do
		local guest = st.guests[w.id]
		table.insert(waiting, {
			id = w.id,
			archetypeId = w.archetypeId,
			name = if guest then guest.npc.name else "Client",
			walking = now < w.arrivedAt, -- not in the line yet
			leavesIn = math.max(0, economy.queue.patienceSeconds - math.max(0, now - w.arrivedAt)),
		})
	end
	local active = {}
	for _, studio in studioList do
		local a = st.active[studio.id]
		if a then
			table.insert(active, {
				id = a.session.clientId,
				name = a.npc.name,
				archetypeId = a.archetype.id,
				studioId = studio.id,
				state = a.session.state, -- "waiting" = walking in
				remaining = Session.remaining(a.session, now),
			})
		end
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

-- The gear in a studio as Layout sees it.
local function gearIn(data: any, studioId: string): { any }
	return Inventory.placedIn(data.inventory, studioId)
end

-- Everyone in the line moves up.
local function closeRanks(st: PlayerClients)
	for place, w in st.queue.waiting do
		local guest = st.guests[w.id]
		if guest and guest.place ~= place then
			guest.place = place
			ClientFigures.toQueue(guest.figure, place)
		end
	end
end

-- A client who does not get a studio goes home.
local function sendAway(st: PlayerClients, id: number)
	local guest = st.guests[id]
	st.guests[id] = nil
	if guest then
		ClientFigures.leave(guest.figure)
	end
end

-- A client walks to its place in the studio, or to a better one if the gear moved, and is seated once it
-- gets there.
local function walkIn(player: Player, st: PlayerClients, active: Active)
	local data = SaveService.get(player)
	local studioId = active.session.studioId
	local studio = EconomyService.context().studios[studioId]
	if not (data and studio) then
		return
	end
	ClientFigures.toStudio(active.figure, studio, gearIn(data, studioId))
	if active.session.state == "waiting" then
		task.delay(comingIn(active.figure), function()
			if states[player] == st and st.active[studioId] == active and comingIn(active.figure) < 0.05 then
				if Session.seat(active.session) then
					push(player)
				end
			end
		end)
	end
end

-- The client in this studio walks home.
local function clearActive(player: Player, studioId: string)
	local st = states[player]
	local active = st and Sessions.close(st.active, studioId)
	if not active then
		return
	end
	local data = SaveService.get(player)
	local studio = EconomyService.context().studios[studioId]
	ClientFigures.leave(active.figure, studio, if data then gearIn(data, studioId) else nil)
end

-- How well a client's studio is wired right now.
local function evaluateActive(data: any, a: Active): any
	local graph = Actions.buildGraph(data, EconomyService.context(), a.session.studioId)
	return Score.evaluate(graph, requirementOf(a.archetype))
end

local function settle(player: Player, data: any, a: Active)
	local ctx = EconomyService.context()
	local studioId = a.session.studioId
	local evaluation = evaluateActive(data, a)
	local result = Actions.settle(data, ctx, a.archetype, evaluation, Actions.comfort(data, ctx, studioId))
	EconomyService.logCash(player, false, result.pay, data.cash, "Session", a.archetype.id)
	result.name = a.npc.name
	result.archetypeId = a.archetype.id
	result.studioId = studioId
	Net.remote("SessionResult"):FireClient(player, result)
	clearActive(player, studioId)
	StudioService.push(player, studioId, nil)
	EconomyService.push(player)
	push(player)
	for _, callback in settledCallbacks do
		task.spawn(callback, player, result)
	end
end

local function studiosOf(data: any): number
	local n = 0
	for _, studio in data.studios do
		n += if studio.unlocked then 1 else 0
	end
	return n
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
			w.arrivedAt = math.max(w.arrivedAt, now)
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
	local gap = Queue.gap(economy.queue, studiosOf(data))
	local servable = Actions.servable(data, archetypeList, st.active)
	local r = Queue.tick(st.queue, now, data.reputation, archetypeList, force, gap, servable)
	local plotIndex = PlotService.indexOf(player)
	for _, w in r.arrived do
		local npc = pickNpc(w.archetypeId, w.id)
		if plotIndex then
			local figure = ClientFigures.new(plotIndex, npc, w.id % 2 + 1)
			local place = table.find(st.queue.waiting, w) or 1
			ClientFigures.toQueue(figure, place)
			st.guests[w.id] = { npc = npc, figure = figure, place = place }
			w.arrivedAt = now + comingIn(figure) -- patience starts in the line
		end
		changed = true
	end
	for _, w in r.left do
		sendAway(st, w.id)
		changed = true
	end
	if #r.left > 0 then
		closeRanks(st)
	end
	for _, a in Sessions.finished(st.active, now) do
		settle(player, data, a)
	end
	if changed or Sessions.isPlaying(st.active) then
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
	if st.active[studioId] then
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
	local guest = st.guests[id]
	if not guest then
		return fail("GONE")
	end
	Queue.take(st.queue, id)
	st.guests[id] = nil
	local active: Active = {
		session = Session.new(id, archetype.id, studioId),
		archetype = archetype,
		npc = guest.npc,
		figure = guest.figure,
	}
	Sessions.open(st.active, active)
	data.stats.accepted += 1
	walkIn(player, st, active)
	closeRanks(st)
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
		sendAway(st, id)
		closeRanks(st)
		push(player)
	end
end

local function onStart(player: Player, studio: unknown)
	if not RateLimit.allow(player, "RequestStartSession", 3, 6) then
		return
	end
	local st = states[player]
	local data = SaveService.get(player)
	local studioId = Guard.id(studio)
	local active = st and studioId and st.active[studioId]
	if not (active and data) then
		return
	end
	if active.session.state == "waiting" then
		Net.remote("ActionResult"):FireClient(player, "start", false, "NOT_HERE")
		return
	end
	-- The first session teaches wiring, so it only starts once the studio works.
	if data.stats.sessions == 0 and not Actions.isReady(evaluateActive(data, active)) then
		Net.remote("ActionResult"):FireClient(player, "start", false, "NOT_READY")
		return
	end
	local ok, err = Session.start(active.session, os.clock(), active.archetype.sessionSeconds)
	if ok then
		ClientFigures.setPlaying(active.figure, true)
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
	ClientFigures.init()
	StudioService.setRequirementProvider(ClientService.requirementFor)
	SaveService.onLoaded(function(player)
		states[player] = {
			queue = Queue.new(economy.queue, os.clock(), player.UserId),
			guests = {},
			active = Sessions.new(),
		}
		push(player)
	end)
	SaveService.onRemoving(function(player)
		local st = states[player]
		for _, studio in studioList do
			clearActive(player, studio.id)
		end
		states[player] = nil
		if st then
			for id in st.guests do
				sendAway(st, id)
			end
		end
	end)
	-- Gear that moved may stand where a client was.
	PlotService.onRebuilt(function(player)
		local st = states[player]
		for _, active in if st then st.active else {} do
			walkIn(player, st, active)
		end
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
