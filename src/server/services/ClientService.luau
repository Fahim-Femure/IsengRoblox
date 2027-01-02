--!strict
-- Clients (GDD 4, D27 K7, D36, M2 K2): they walk up to the plot and wait in line, the player accepts or
-- declines, each studio takes one at a time, they play, and Actions.settle pays when the session ends.
-- Hired staff (config/staff) does the wiring, and the accepting and starting, once per tick.
-- Special bands (clients/Encore, M3) join the line by a clock of their own.
-- Queue and sessions live in memory (not saved): leaving ends them without pay.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local Inventory = require(Shared:WaitForChild("studio"):WaitForChild("Inventory") :: ModuleScript) :: any
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Queue = require(Shared:WaitForChild("clients"):WaitForChild("Queue") :: ModuleScript) :: any
local Admin = require(Shared:WaitForChild("admin"):WaitForChild("Admin") :: ModuleScript) :: any
local Assign = require(Shared:WaitForChild("clients"):WaitForChild("Assign") :: ModuleScript) :: any
local AutoPatch = require(Shared:WaitForChild("signal"):WaitForChild("AutoPatch") :: ModuleScript) :: any
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local City = require(Shared:WaitForChild("city"):WaitForChild("City") :: ModuleScript) :: any
local Encore = require(Shared:WaitForChild("clients"):WaitForChild("Encore") :: ModuleScript) :: any
local Fit = require(Shared:WaitForChild("clients"):WaitForChild("Fit") :: ModuleScript) :: any
local Route = require(Shared:WaitForChild("clients"):WaitForChild("Route") :: ModuleScript) :: any
local Regulars = require(Shared:WaitForChild("clients"):WaitForChild("Regulars") :: ModuleScript) :: any
local Robux = require(Shared:WaitForChild("robux"):WaitForChild("Robux") :: ModuleScript) :: any
local Session = require(Shared:WaitForChild("clients"):WaitForChild("Session") :: ModuleScript) :: any
local Site = require(Shared:WaitForChild("plot"):WaitForChild("Site") :: ModuleScript) :: any
local Songs = require(Shared:WaitForChild("sound"):WaitForChild("Songs") :: ModuleScript) :: any
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any
local Style = require(Shared:WaitForChild("clients"):WaitForChild("Style") :: ModuleScript) :: any
local Sessions = require(Shared:WaitForChild("clients"):WaitForChild("Sessions") :: ModuleScript) :: any
local bandConfig = require(config:WaitForChild("bands") :: ModuleScript) :: any
local economy = require(config:WaitForChild("economy") :: ModuleScript) :: any
local npcList = require(config:WaitForChild("npcs") :: ModuleScript) :: any
local styleConfig = require(config:WaitForChild("styles") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local ClientFigures = require(lib:WaitForChild("ClientFigures") :: ModuleScript) :: any
local ClientGroup = require(lib:WaitForChild("ClientGroup") :: ModuleScript) :: any
local FanCrowd = require(lib:WaitForChild("FanCrowd") :: ModuleScript) :: any
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PassService = require(script.Parent:WaitForChild("PassService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any
local StudioService = require(script.Parent:WaitForChild("StudioService") :: ModuleScript) :: any
local TelemetryService = require(script.Parent:WaitForChild("TelemetryService") :: ModuleScript) :: any

local TICK_SECONDS = 1
local ALL_CABLES = 200 -- more than any studio has
local MAX_FAILED = 5 -- times the technician starts over for one client
local TUTORIAL_ARCHETYPE = "solo_acoustic"

-- Error codes for a studio that cannot host a client (clients/Fit).
local NOT_FIT = { GEAR = "NOT_SERVABLE", INPUT = "NO_INPUT", SPEAKER = "NO_SPEAKER", POWER = "NO_SOCKET" }

-- `npc` speaks for the client, `group` is who walks around in the world (ClientGroup).
type Guest = { npc: any, group: any, place: number, special: boolean } -- place in the Green Room (clients/Route)
-- `patch`: what the technician still has to do for this client, nil before they looked at it.
-- `since`: when they were let in.
type Active = {
	since: number,
	session: any,
	archetype: any,
	npc: any,
	group: any,
	patch: { any }?,
	failed: number,
	warned: boolean?, -- the player knows that nothing is connected
	eager: boolean?, -- the start was asked for while they walk in
}
type PlayerClients = {
	queue: any,
	guests: { [number]: Guest },
	active: { [string]: Active }, -- by studio
	deskFree: number, -- when the receptionist has time again
	crowd: any?, -- people who follow the special band that is here (lib/FanCrowd)
	holding: number, -- how many special bands keep a studio for themselves (clients/Assign)
}

-- A special band is on its way to the line, has played, or went home without playing.
export type BandEvent = "came" | "played" | "left"

local ClientService = {}

local archetypes: { [string]: any } = Bands.directory
local chance = Random.new()
local npcById: { [string]: any } = {}
local states: { [Player]: PlayerClients } = {}
local settledCallbacks: { (player: Player, result: any) -> () } = {}
local bandCallbacks: { (player: Player, event: BandEvent, bandId: string) -> () } = {}

local function requirementOf(archetype: any): any
	return { id = archetype.id, displayName = archetype.displayName, items = archetype.items }
end

-- Called after every settled session (tutorial, telemetry).
function ClientService.onSettled(callback: (player: Player, result: any) -> ())
	table.insert(settledCallbacks, callback)
end

-- Called when a special band comes and goes (BandGearService).
function ClientService.onBand(callback: (player: Player, event: BandEvent, bandId: string) -> ())
	table.insert(bandCallbacks, callback)
end

local function tellBand(player: Player, event: BandEvent, archetypeId: string)
	if Bands.gradeOf(archetypeId) then
		for _, callback in bandCallbacks do
			task.spawn(callback, player, event, archetypeId)
		end
	end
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

-- Whether somebody is in this studio, or on the way to it.
function ClientService.isBusy(player: Player, studioId: string): boolean
	local st = states[player]
	return st ~= nil and st.active[studioId] ~= nil
end

-- Seconds until everyone of a group is where they are going.
local function comingIn(group: any): number
	return math.max(0, ClientGroup.arrivesAt(group) - Workspace:GetServerTimeNow())
end

-- The studios with a client in them, small rooms first.
local function occupied(st: PlayerClients): { string }
	local ids = {}
	for studioId in st.active do
		table.insert(ids, studioId)
	end
	return Studios.sorted(ids)
end

-- The studios of a player as clients/Assign sees them.
local function roomsOf(st: PlayerClients, data: any): { any }
	local rooms = {}
	for _, studio in Studios.owned(data.studios) do
		table.insert(rooms, {
			id = studio.id,
			defIds = Actions.placedDefs(data, studio.id),
			busy = st.active[studio.id] ~= nil,
			style = Actions.styleOf(data, studio.id),
		})
	end
	return rooms
end

-- Everybody who waits, also who is still on the way, as clients/Assign sees them.
local function lineOf(st: PlayerClients, now: number): { any }
	local line = {}
	for _, w in st.queue.waiting do
		local entry = table.clone(w)
		entry.holds = Assign.holds(w.special, w.arrivedAt, now)
		table.insert(line, entry)
	end
	return line
end

local function push(player: Player)
	local st = states[player]
	if not st then
		return
	end
	local now = os.clock()
	local data = SaveService.get(player)
	local waiting = {}
	for _, w in st.queue.waiting do
		local guest = st.guests[w.id]
		table.insert(waiting, {
			id = w.id,
			archetypeId = w.archetypeId,
			name = if guest then guest.npc.name else "Client",
			walking = now < w.arrivedAt, -- not in the line yet
			leavesIn = math.max(
				0,
				(w.patience or economy.queue.patienceSeconds) - math.max(0, now - w.arrivedAt)
			),
			special = w.special == true,
			holds = Assign.holds(w.special, w.arrivedAt, now),
			regular = if data and guest then Regulars.rank(data.regulars, guest.npc.id) else 0,
		})
	end
	local active = {}
	for _, studioId in occupied(st) do
		local a = st.active[studioId]
		table.insert(active, {
			id = a.session.clientId,
			name = a.npc.name,
			archetypeId = a.archetype.id,
			studioId = studioId,
			state = a.session.state, -- "waiting" = walking in
			remaining = Session.remaining(a.session, now),
			eager = a.eager,
		})
	end
	Net.remote("ClientState"):FireClient(player, { waiting = waiting, active = active })
end

-- The people of a new client, the one who speaks for them first (ClientGroup.Person). `known`: clients/Regulars.
local function peopleOf(st: PlayerClients, archetypeId: string, waitingId: number, known: any?): { any }
	local busy: { [string]: boolean } = {}
	local function note(group: any)
		for _, id in group.ids do
			busy[id] = true
		end
	end
	for _, guest in st.guests do
		note(guest.group)
	end
	for _, active in st.active do
		note(active.group)
	end
	local archetype = archetypes[archetypeId]
	if archetype.members then
		local people = {}
		for i, member in archetype.members do
			local id = Regulars.choose(member.npcs, waitingId, busy, if i == 1 then known else nil)
			table.insert(people, { npc = npcById[id], at = member.at })
		end
		return people
	end
	return { { npc = npcById[Regulars.choose(Regulars.speakers(archetype), waitingId, busy, known)] } }
end

-- The gear in a studio as Layout sees it.
local function gearIn(data: any, studioId: string): { any }
	return Inventory.placedIn(data.inventory, studioId)
end

-- What the clients of this player walk round (plot/Site).
local function blocksOf(data: any): { any }
	return Site.blocks(if data then Site.list(data.studios) else {})
end

-- The first free place in the Green Room. Nobody changes places while they wait.
local function freePlace(st: PlayerClients): number
	local taken: { [number]: boolean } = {}
	for _, guest in st.guests do
		taken[guest.place] = true
	end
	local place = 1
	while taken[place] do
		place += 1
	end
	return place
end

-- The people who came to see a special band go home.
local function sendCrowdHome(player: Player, st: PlayerClients)
	local crowd = st.crowd
	st.crowd = nil
	if crowd then
		FanCrowd.leave(crowd, blocksOf(SaveService.get(player)))
	end
end

-- Some of the town's people who are not on this plot already, in any order.
local function passersBy(st: PlayerClients): { any }
	local busy: { [string]: boolean } = {}
	for _, list in { st.guests :: any, st.active :: any } do
		for _, entry in list do
			for _, id in entry.group.ids do
				busy[id] = true
			end
		end
	end
	local list = {}
	for _, npc in npcList do
		if not busy[npc.id] then
			table.insert(list, chance:NextInteger(1, #list + 1), npc)
		end
	end
	return list
end

-- A client who does not get a studio goes home.
local function sendAway(player: Player, st: PlayerClients, id: number)
	local guest = st.guests[id]
	st.guests[id] = nil
	if guest then
		ClientGroup.leave(guest.group, blocksOf(SaveService.get(player)))
		if guest.special then
			sendCrowdHome(player, st)
		end
	end
end

local start: (player: Player, st: PlayerClients, active: Active) -> (boolean, string?)
local soundsRight: (data: any, a: Active) -> boolean

-- A client walks to its place in the studio, or to a better one if the gear moved, and is seated once it
-- gets there.
local function walkIn(player: Player, st: PlayerClients, active: Active, head: number?)
	local data = SaveService.get(player)
	local studioId = active.session.studioId
	local studio = EconomyService.context().studios[studioId]
	local sites = if data then Site.list(data.studios) else {}
	local site = Site.find(sites, studioId)
	if not (data and studio and site) then
		return
	end
	ClientGroup.toStudio(active.group, studio, site, Site.blocks(sites), gearIn(data, studioId), head)
	if active.session.state == "waiting" then
		task.delay(comingIn(active.group), function()
			if states[player] == st and st.active[studioId] == active and comingIn(active.group) < 0.05 then
				if Session.seat(active.session) then
					local now_ = SaveService.get(player)
					if active.eager and now_ and soundsRight(now_, active) then
						start(player, st, active)
					end
					active.eager = nil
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
	ClientGroup.leave(active.group, blocksOf(data), studio, if data then gearIn(data, studioId) else nil)
	if Bands.gradeOf(active.archetype.id) then
		sendCrowdHome(player, st)
	end
end

-- How well a client's studio is wired right now.
local function evaluateActive(data: any, a: Active): any
	return Actions.evaluate(data, EconomyService.context(), a.session.studioId, requirementOf(a.archetype))
end

-- Everything they play is heard, and well enough for them.
function soundsRight(data: any, a: Active): boolean
	local evaluation = evaluateActive(data, a)
	return Actions.isReady(evaluation) and evaluation.signalScore >= a.archetype.targetSignal
end

-- Lets everybody near them hear what they play, as good as it is wired (client/world/Music).
local function letHear(data: any, a: Active)
	local evaluation = evaluateActive(data, a)
	local share = if Actions.isHeard(evaluation)
		then Songs.share(evaluation.signalScore, a.archetype.targetSignal)
		else 0
	ClientGroup.setSong(a.group, a.archetype.id, share)
end

local function settle(player: Player, data: any, a: Active)
	local ctx = EconomyService.context()
	local studioId = a.session.studioId
	local evaluation = evaluateActive(data, a)
	local comfort, perks = Actions.comfort(data, ctx, studioId), PassService.perksOf(player)
	local known = if Bands.gradeOf(a.archetype.id) then nil else a.npc.id -- special bands are nobody's regulars
	local result = Actions.settle(data, ctx, a.archetype, evaluation, comfort, perks, known)
	EconomyService.logCash(player, false, result.pay, data.cash, "Session", a.archetype.id)
	result.name = if Bands.gradeOf(a.archetype.id) then a.archetype.displayName else a.npc.name
	result.archetypeId = a.archetype.id
	result.kind = Bands.kindOf(a.archetype) -- for the quests
	result.studioId = studioId
	TelemetryService.note(player, "settled", result)
	local level = Regulars.level(result.regular)
	local remark = if level then level.id else result.remark
	ClientGroup.paid(a.group, player.UserId, result.pay, result.reputationDelta, remark)
	clearActive(player, studioId)
	StudioService.push(player, studioId, nil)
	EconomyService.push(player)
	push(player)
	for _, callback in settledCallbacks do
		task.spawn(callback, player, result)
	end
	tellBand(player, "played", result.archetypeId)
end

-- Takes a client from the line into a studio. False with a code, and the device in question, if it
-- cannot be.
local function accept(
	player: Player,
	st: PlayerClients,
	data: any,
	id: number,
	studioId: string
): (boolean, string?, string?)
	if st.active[studioId] then
		return false, "BUSY"
	end
	if not (data.studios[studioId] and data.studios[studioId].unlocked) then
		return false, "STUDIO_LOCKED"
	end
	local waiting
	for _, w in st.queue.waiting do
		if w.id == id then
			waiting = w
		end
	end
	local guest = st.guests[id]
	if not (waiting and guest) then
		return false, "GONE"
	end
	local archetype = archetypes[waiting.archetypeId]
	local verdict, defId = Fit.check(Actions.placedDefs(data, studioId), archetype)
	if verdict ~= "OK" then
		return false, NOT_FIT[verdict], defId
	end
	Queue.take(st.queue, id)
	st.guests[id] = nil
	local active: Active = {
		since = os.clock(),
		session = Session.new(id, archetype.id, studioId),
		archetype = Style.apply(archetype, Actions.styleOf(data, studioId), studioId), -- as they are in this studio
		npc = guest.npc,
		group = guest.group,
		patch = nil,
		failed = 0,
	}
	Sessions.open(st.active, active)
	data.stats.accepted += 1
	local crowd, site = st.crowd, Site.find(Site.list(data.studios), studioId)
	if guest.special and crowd and site then
		-- From their seats to the door, with everybody watching.
		local seat, blocks = Route.queue(guest.place), blocksOf(data)
		local way = Route.toStudio(seat, site, {}, {}, blocks)
		table.insert(way, 1, seat)
		table.remove(way) -- the last one is inside
		FanCrowd.follow(crowd, way, blocks)
		walkIn(player, st, active, FanCrowd.AHEAD_TO_STUDIO)
	else
		walkIn(player, st, active)
	end
	return true, nil, nil
end

function start(player: Player, st: PlayerClients, active: Active): (boolean, string?)
	local ok, err = Session.start(active.session, os.clock(), active.archetype.sessionSeconds)
	if ok then
		local data = SaveService.get(player)
		if data then
			letHear(data, active)
		end
		ClientGroup.setPlaying(active.group, true)
		if Bands.gradeOf(active.archetype.id) then
			sendCrowdHome(player, st) -- the door is closed, the red light is on
		end
	end
	return ok, err
end

-- Whoever plugs in the cables for the player, `speed` per second (Actions.wiringSpeed), sees to one studio at
-- a time: the first with a client who does not play yet.
local function technician(player: Player, st: PlayerClients, data: any, speed: number)
	local ctx = EconomyService.context()
	for _, studioId in occupied(st) do
		local active = st.active[studioId]
		if active.session.state ~= "playing" and not (active.patch and #active.patch == 0) then
			local patch = active.patch
			if not patch then
				local cables = {}
				for cableId, owned in data.cables do
					if owned then
						table.insert(cables, cableId)
					end
				end
				local graph = Actions.buildGraph(data, ctx, studioId)
				patch = AutoPatch.plan(graph, requirementOf(active.archetype), cables)
				active.patch = patch
			end
			for _ = 1, math.min(#patch, speed * TICK_SECONDS) do
				local step = table.remove(patch, 1)
				local done
				if step.kind == "unplug" then
					done = Actions.disconnect(data, studioId, step.at)
				else
					local result = Actions.connect(data, ctx, studioId, step.from, step.to, step.cableId)
					done = result ~= nil and result.ok
				end
				if not done then
					-- The player changed something meanwhile: look again, but not forever.
					active.failed += 1
					active.patch = if active.failed < MAX_FAILED then nil else {}
					break
				end
			end
			StudioService.push(player, studioId, nil)
			return
		end
	end
end

-- The receptionist does one thing at a time: starts whoever can play well, or takes the best client in the
-- line that a free studio is fit for. True if something changed.
local function receptionist(
	player: Player,
	st: PlayerClients,
	data: any,
	now: number,
	wiring: boolean
): boolean
	if now < st.deskFree then
		return false
	end
	for _, studio in Studios.owned(data.studios) do
		local active = st.active[studio.id]
		if active and active.session.state == "seated" then
			local stillWiring = wiring and not (active.patch and #active.patch == 0)
			if not stillWiring and soundsRight(data, active) and start(player, st, active) then
				st.deskFree = now + Actions.workOf(data, EconomyService.context(), "receptionist")
				return true
			end
		end
	end
	local waiting, studioId = Assign.best(lineOf(st, now), roomsOf(st, data), archetypes, function(w)
		return now >= w.arrivedAt
	end)
	if waiting and accept(player, st, data, waiting.id, studioId) then
		st.deskFree = now + Actions.workOf(data, EconomyService.context(), "receptionist")
		StudioService.push(player, studioId, nil)
		EconomyService.push(player)
		return true
	end
	return false
end

-- The people of a new client come out of the station and walk to the line.
local function welcome(player: Player, st: PlayerClients, w: any, plotIndex: number, now: number)
	local data = SaveService.get(player)
	local people = peopleOf(st, w.archetypeId, w.id, if data then data.regulars else nil)
	local grade = Bands.gradeOf(w.archetypeId)
	local show = if grade then { grade = grade, name = archetypes[w.archetypeId].displayName } else nil
	local side, blocks = w.id % 2 + 1, blocksOf(data)
	local group = ClientGroup.new(plotIndex, people, side, show)
	local place = freePlace(st)
	if grade then
		-- The word has got round: people line their way before they come out of the station.
		sendCrowdHome(player, st)
		local station = Route.approach(plotIndex, side)
		local way = Route.toPoint(station[1], Route.lounge, station, blocks)
		table.insert(way, 1, station[1])
		st.crowd = FanCrowd.new(plotIndex, grade.id, passersBy(st), group.figures[1], side, way, blocks)
	end
	ClientGroup.toQueue(group, place, blocks, false, if grade then FanCrowd.AHEAD else nil)
	st.guests[w.id] = { npc = people[1].npc, group = group, place = place, special = grade ~= nil }
	w.arrivedAt = now + comingIn(group) -- patience starts once they sit
	TelemetryService.note(player, "came", w.archetypeId)
	tellBand(player, "came", w.archetypeId)
end

-- A special band is in the line or in a studio.
local function bandIsHere(st: PlayerClients): boolean
	for _, w in st.queue.waiting do
		if w.special then
			return true
		end
	end
	for _, active in st.active do
		if Bands.gradeOf(active.archetype.id) then
			return true
		end
	end
	return false
end

-- What Encore gets to know about a player. Keep everything that Robux can buy out of this (D13).
local function worldOf(st: PlayerClients, data: any): any
	return {
		stage = Actions.stageOf(data, EconomyService.context()),
		city = data.city.id,
		prestiged = data.city.moves > 0,
		here = bandIsHere(st),
		servable = function()
			return Actions.servable(data, Bands.list, st.active)
		end,
	}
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
	local people = City.clients(data.city.id)
	local servable = Actions.servable(data, people, st.active)
	local perks = PassService.perksOf(player)
	if not (PlotService.hasPlot(player) and Actions.isOpen(data, EconomyService.context(), servable)) then
		st.queue.nextArrival = now + economy.queue.firstArrivalSeconds
	end
	-- Until the first finished session (also after leaving halfway through it).
	local force = if inTutorial then TUTORIAL_ARCHETYPE else nil
	local changed = false
	local r = Queue.tick(st.queue, now, data.reputation, people, {
		force = force,
		gap = Queue.gap(economy.queue, Actions.studioCount(data, EconomyService.context())) * City.gapMult(
			data.city
		) * Robux.gapMult(data.boosts),
		extra = Robux.places(perks),
		servable = servable,
		playing = Sessions.kinds(st.active),
		drawn = Actions.drawn(data, people),
		draw = styleConfig.draw,
	})
	local plotIndex = PlotService.indexOf(player)
	for _, w in r.arrived do
		if plotIndex then
			welcome(player, st, w, plotIndex, now)
		end
		changed = true
	end
	if plotIndex then
		local bandId = Encore.tick(data.bands, TICK_SECONDS, worldOf(st, data), function()
			return chance:NextNumber()
		end)
		if bandId then
			welcome(player, st, Queue.join(st.queue, bandId, now, bandConfig.patienceSeconds), plotIndex, now)
			EconomyService.push(player) -- who has been here
			changed = true
		end
	end
	for _, w in r.left do
		sendAway(player, st, w.id)
		TelemetryService.note(player, "lost", w.archetypeId)
		tellBand(player, "left", w.archetypeId)
		changed = true
	end
	for _, a in Sessions.finished(st.active, now) do
		settle(player, data, a)
	end
	for _, a in st.active do
		if a.session.state == "playing" then
			letHear(data, a) -- cables can come and go while they play
		end
	end
	local holding = 0
	for _, w in lineOf(st, now) do
		holding += if w.holds then 1 else 0
	end
	changed = changed or holding ~= st.holding -- a studio is not kept any longer
	st.holding = holding
	local speed = Actions.wiringSpeed(data, EconomyService.context(), perks)
	if speed then
		technician(player, st, data, speed)
	end
	if Actions.onDuty(data, "receptionist") then
		changed = receptionist(player, st, data, now, speed ~= nil) or changed
	end
	if changed or Sessions.isPlaying(st.active) then
		push(player)
	end
end

-- `seen`: the studio on the player's screen; it only decides between studios that are equally good. Which one
-- the client gets, clients/Assign says.
local function onAccept(player: Player, clientId: unknown, seen: unknown)
	if not RateLimit.allow(player, "RequestAccept", 2, 4) then
		return
	end
	local st = states[player]
	local data = SaveService.get(player)
	local id = Guard.int(clientId, 1, 1e9)
	local current = Guard.id(seen)
	if not (st and data and id) then
		return
	end
	local arrivedAt = nil
	for _, w in st.queue.waiting do
		arrivedAt = if w.id == id then w.arrivedAt else arrivedAt
	end
	local place = Assign.plan(lineOf(st, os.clock()), roomsOf(st, data), archetypes, current)[id]
	local studioId = if place then place.studioId else nil
	local ok, err, defId = false, "GONE", nil
	if place and place.verdict == "BUSY" then
		err = if studioId and st.active[studioId] then "BUSY" else "KEPT"
	elseif studioId then
		ok, err, defId = accept(player, st, data, id, studioId)
	end
	Net.remote("ActionResult"):FireClient(player, "accept", ok, err, defId)
	if not ok then
		TelemetryService.note(player, "refused", err)
	end
	if ok and studioId then
		local kind = st.active[studioId].archetype.id
		TelemetryService.note(player, "accepted", kind, os.clock() - (arrivedAt or os.clock()))
		push(player)
		StudioService.push(player, studioId, nil)
		EconomyService.push(player)
	end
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
	local kind = nil
	for _, w in st.queue.waiting do
		kind = if w.id == id then w.archetypeId else kind
	end
	if Queue.decline(st.queue, id) then
		TelemetryService.note(player, "declined", kind)
		tellBand(player, "left", kind :: any)
		sendAway(player, st, id)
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
		-- Asked for on their way in: they start as soon as they are there, if it sounds right then.
		local ok = data.stats.sessions > 0 and soundsRight(data, active)
		active.eager = ok or nil
		Net.remote("ActionResult"):FireClient(player, "start", ok, if ok then nil else "NOT_HERE")
		push(player)
		return
	end
	-- The first session teaches wiring, so it only starts once the studio works.
	if data.stats.sessions == 0 and not Actions.isReady(evaluateActive(data, active)) then
		Net.remote("ActionResult"):FireClient(player, "start", false, "NOT_READY")
		return
	end
	-- A session nobody hears pays next to nothing and costs reputation: whoever wants that says so twice.
	if not active.warned and not Actions.isHeard(evaluateActive(data, active)) then
		active.warned = true
		Net.remote("ActionResult"):FireClient(player, "start", false, "SILENT")
		return
	end
	local ok, err = start(player, st, active)
	Net.remote("ActionResult"):FireClient(player, "start", ok, err)
	if ok then
		TelemetryService.note(player, "started", os.clock() - active.since)
	end
	push(player)
end

-- The next ordinary client comes at once, if there is room in the line.
function ClientService.hurry(player: Player)
	local st = states[player]
	if st then
		st.queue.nextArrival = math.min(st.queue.nextArrival, os.clock())
	end
end

-- For the admin tools (AdminService) ------------------------------------------------

-- How many ordinary clients may stand in the line.
function ClientService.isLineFull(player: Player): boolean
	local st = states[player]
	local n = 0
	for _, w in if st then st.queue.waiting else {} do
		n += if w.special then 0 else 1
	end
	return n >= economy.queue.maxSize + Robux.places(PassService.perksOf(player))
end

-- A band of this grade comes now. False if one is here already.
function ClientService.callBand(player: Player, gradeId: string): boolean
	local st, data, plotIndex = states[player], SaveService.get(player), PlotService.indexOf(player)
	if not (st and data and plotIndex) or bandIsHere(st) then
		return false
	end
	local bandId = Admin.pickBand(gradeId, Actions.servable(data, Bands.list, st.active), function()
		return chance:NextNumber()
	end)
	if not bandId then
		return false
	end
	data.bands.met[bandId] = (data.bands.met[bandId] or 0) + 1
	local now = os.clock()
	welcome(player, st, Queue.join(st.queue, bandId, now, bandConfig.patienceSeconds), plotIndex, now)
	push(player)
	return true
end

-- Every session that plays ends with the next tick, and pays as usual. Returns how many.
function ClientService.finishNow(player: Player): number
	local st = states[player]
	local n = 0
	for _, active in if st then st.active else {} do
		if active.session.state == "playing" then
			active.session.endsAt = os.clock()
			n += 1
		end
	end
	return n
end

-- All cables for everybody who does not play yet, as the best technician would do it.
function ClientService.wireNow(player: Player): number
	local st, data = states[player], SaveService.get(player)
	if not (st and data) then
		return 0
	end
	local n = 0
	for _, active in st.active do
		if active.session.state ~= "playing" then
			active.patch, active.failed = nil, 0
			n += 1
		end
	end
	for _ = 1, n * MAX_FAILED do -- one studio at a time, and again where something was in the way
		technician(player, st, data, ALL_CABLES)
	end
	return n
end

-- Everybody goes home at once, unpaid: the player leaves this city (CityService).
function ClientService.sendAllHome(player: Player)
	local st = states[player]
	if not st then
		return
	end
	for _, studioId in occupied(st) do
		local archetypeId = st.active[studioId].archetype.id
		clearActive(player, studioId)
		tellBand(player, "left", archetypeId)
	end
	for _, w in st.queue.waiting do
		sendAway(player, st, w.id)
		tellBand(player, "left", w.archetypeId)
	end
	st.queue = Queue.new(economy.queue, os.clock(), player.UserId + math.floor(os.clock()))
	st.deskFree = 0
	push(player)
end

function ClientService.init()
	for _, n in Bands.npcs do
		npcById[n.id] = n
	end
	for _, n in npcList do
		npcById[n.id] = n
	end
	ClientFigures.init()
	StudioService.setRequirementProvider(ClientService.requirementFor)
	SaveService.onLoaded(function(player)
		states[player] = {
			queue = Queue.new(economy.queue, os.clock(), player.UserId),
			guests = {},
			active = Sessions.new(),
			deskFree = 0,
			crowd = nil,
			holding = 0,
		}
		push(player)
	end)
	SaveService.onRemoving(function(player)
		local st = states[player]
		for _, studioId in if st then occupied(st) else {} do
			clearActive(player, studioId)
		end
		states[player] = nil
		if st then
			for id in st.guests do
				sendAway(player, st, id)
			end
		end
	end)
	-- Gear that moved may stand where a client was, and a studio on somebody's way.
	PlotService.onRebuilt(function(player)
		local st = states[player]
		local blocks = blocksOf(SaveService.get(player))
		for _, guest in if st then st.guests else {} do
			ClientGroup.toQueue(guest.group, guest.place, blocks, true)
		end
		for _, active in if st then st.active else {} do
			active.patch = nil -- and may need other cables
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
