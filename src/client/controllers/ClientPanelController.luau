--!strict
-- Clients UI (GDD 10.1, M2 K2): the waiting list (accept / decline), the keys of the studios with what
-- goes on in each, a banner for the client in the studio on screen with "Start session" and a countdown,
-- and the result of each session. Display only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("signal"):WaitForChild("Catalog") :: ModuleScript) :: any
local Fit = require(Shared:WaitForChild("clients"):WaitForChild("Fit") :: ModuleScript) :: any
local Assign = require(Shared:WaitForChild("clients"):WaitForChild("Assign") :: ModuleScript) :: any
local Style = require(Shared:WaitForChild("clients"):WaitForChild("Style") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local archetypeList = require(Shared:WaitForChild("config"):WaitForChild("archetypes") :: ModuleScript) :: any
local studioList = require(Shared:WaitForChild("config"):WaitForChild("studios") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StaffController = require(script.Parent:WaitForChild("StaffController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local TITLE = "Clients waiting"
local TIER_TEXT = { bonus = "Great session!", normal = "Good session", poor = "Rough session" }

local ClientPanelController = {}

local catalog: any
local archetypes: { [string]: any } = {}
local clientState: any = { waiting = {}, active = {} }
local panelOpen = false
local lastWaitingIds: { [number]: boolean } = {}

local endsAt: { [string]: number } = {} -- local clock time the session in a studio ends

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local function needsText(archetype: any): string
	local counts, order = {}, {}
	for _, item in archetype.items do
		if not counts[item.defId] then
			table.insert(order, item.defId)
		end
		counts[item.defId] = (counts[item.defId] or 0) + 1
	end
	local parts = {}
	for _, defId in order do
		local def = catalog.devices[defId]
		local name = if def then def.displayName else defId
		if archetype.members and def then
			name = def.short or name -- a band needs a long list
		end
		table.insert(parts, if counts[defId] > 1 then string.format("%d× %s", counts[defId], name) else name)
	end
	return table.concat(parts, ", ")
end

-- The client in a studio, if there is one.
local function clientIn(studioId: string?): any?
	for _, a in clientState.active do
		if a.studioId == studioId then
			return a
		end
	end
	return nil
end

-- The player's studios in the order of the plot (config/studios entries).
local function ownStudios(): { any }
	local state = StateController.get()
	local list = {}
	for _, studio in studioList do
		if state and table.find(state.studios, studio.id) then
			table.insert(list, studio)
		end
	end
	return list
end

-- Why no studio is fit for a client, in a few words.
local function whyNot(defIds: { string }, archetype: any): string
	local verdict, defId = Fit.check(defIds, archetype)
	if verdict == "INPUT" and defId then
		return "no input for the " .. catalog.devices[defId].displayName
	elseif verdict == "SPEAKER" then
		return "no speaker"
	elseif verdict == "POWER" then
		return "no free socket"
	end
	return "missing gear"
end

local function styleOf(studioId: string?): string?
	local known = if studioId then StateController.styleOf(studioId) else nil
	return if known then known.style else nil
end

-- The studio to offer a client, as Assign sees it (the server checks again), and what is wrong with it.
local function studioFor(archetype: any): (string?, string, string)
	local rooms = {}
	local gear: { [string]: { string } } = {}
	for _, studio in ownStudios() do
		local defIds = {}
		for _, item in StateController.get().items do
			if item.spot and item.spot.studio == studio.id then
				table.insert(defIds, item.defId)
			end
		end
		gear[studio.id] = defIds
		table.insert(rooms, {
			id = studio.id,
			defIds = defIds,
			busy = clientIn(studio.id) ~= nil,
			style = styleOf(studio.id),
		})
	end
	local studioId, verdict = Assign.choose(rooms, archetype, HudController.currentStudio())
	return studioId, verdict, if verdict == "UNFIT" then whyNot(gear[studioId] or {}, archetype) else ""
end

local function shortName(studioId: string): string
	for _, studio in studioList do
		if studio.id == studioId then
			return studio.short
		end
	end
	return studioId
end

local function clock(seconds: number): string
	local whole = math.ceil(seconds)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- Seconds left of the session in a studio and the part that is over, or nil if nobody plays there.
local function playingIn(a: any): (number?, number)
	local ends, archetype = endsAt[a.studioId], archetypes[a.archetypeId]
	if a.state ~= "playing" or not ends then
		return nil, 0
	end
	local left = math.max(0, ends - os.clock())
	if not archetype then
		return left, 0
	end
	return left, 1 - left / Style.apply(archetype, styleOf(a.studioId), a.studioId).sessionSeconds
end

local function render()
	local rows = {}
	local several = #ownStudios() > 1
	for _, w in clientState.waiting do
		local archetype = archetypes[w.archetypeId]
		if archetype then
			local studioId, verdict, why = studioFor(archetype)
			local offered = if verdict == "OK" then studioId else nil
			local style = styleOf(offered)
			local there = Style.apply(archetype, style, offered)
			local match = if Style.isLiked(style, archetype.id)
				then " (" .. Style.get(style).displayName .. ")"
				else ""
			local leaves = math.floor(w.leavesIn)
			table.insert(rows, {
				text = string.format("%s · %s", w.name, archetype.displayName),
				sub = string.format(
					"%s\n~%d Cash · %s%s",
					needsText(archetype),
					there.basePay,
					if w.walking
						then "on the way"
						else string.format("leaves in %d:%02d", leaves // 60, leaves % 60),
					if verdict == "UNFIT"
						then " · " .. why
						elseif verdict == "OK" and several then " · to " .. shortName(studioId) .. match
						else ""
				),
				model = UiModels.npc(w.name, w.archetypeId),
				button = if verdict == "BUSY" then "Busy" else "Accept",
				enabled = verdict ~= "BUSY" and studioId ~= nil,
				onClick = function()
					Panel.close()
					panelOpen = false
					remote("RequestAccept"):FireServer(w.id, studioId)
				end,
				secondButton = "Decline",
				onSecond = function()
					remote("RequestDecline"):FireServer(w.id)
				end,
			})
		end
	end
	Panel.open(TITLE, rows)
end

-- A band goes by what it is, somebody alone by their name.
local function titleOf(a: any): string
	local archetype = archetypes[a.archetypeId]
	return if archetype and archetype.members then archetype.displayName else a.name
end

local function updateBanner()
	local a = clientIn(HudController.currentStudio())
	if not a then
		HudController.setClientBanner(nil)
		return
	end
	local left, progress = playingIn(a)
	if left then
		HudController.setClientBanner({
			title = titleOf(a) .. " is playing",
			progress = progress,
			timeLeft = clock(left),
		})
		return
	end
	if a.state == "waiting" then
		HudController.setClientBanner({
			title = titleOf(a) .. " is walking in",
			hint = if StaffController.isOnDuty("technician")
				then "The technician plugs everything in"
				else "Check the cables meanwhile",
			walking = true,
		})
		return
	end
	local score, goal = HudController.signal()
	local ready = score >= goal
	HudController.setClientBanner({
		title = titleOf(a) .. (if ready then " is ready" else " is here"),
		hint = if ready then "Signal above goal" else "Signal below goal",
		ready = ready,
	})
end

local function updateStudios()
	local list = {}
	for _, studio in ownStudios() do
		local key: any = { id = studio.id, name = studio.short, stage = studio.stage, status = "free" }
		local a = clientIn(studio.id)
		local left, progress = nil, 0
		if a then
			left, progress = playingIn(a)
		end
		if left then
			key.status, key.progress, key.timeLeft = "playing", progress, clock(left)
		elseif a and a.state == "waiting" then
			key.status = "walking"
		elseif a then
			local score, goal = WiringController.signalOf(studio.id)
			key.status = if score >= goal then "ready" else "setup"
		end
		table.insert(list, key)
	end
	HudController.setStudios(list)
end

local function update()
	updateBanner()
	updateStudios()
end

-- Who is where, to see whether the open list is still right.
local function placesOf(state: any): string
	local words = {}
	for _, a in state.active do
		table.insert(words, a.studioId .. a.id)
	end
	return table.concat(words, " ")
end

local function onClientState(state: any)
	if typeof(state) ~= "table" then
		return
	end
	-- While a session plays the server sends its time every second; the list only needs a refresh
	-- when who is waiting or whether we are busy changes.
	local listChanged = #state.waiting ~= #clientState.waiting or placesOf(state) ~= placesOf(clientState)
	clientState = state
	-- Nothing for the player to do about new ones while the studios are full or somebody takes them.
	local announce = #state.active < #ownStudios() and not StaffController.isOnDuty("receptionist")
	local ids = {}
	for _, w in state.waiting do
		ids[w.id] = true
		if not lastWaitingIds[w.id] then
			listChanged = true
			local archetype = archetypes[w.archetypeId]
			if announce then
				HudController.showMessage(
					string.format(
						"%s is on the way (%s). Tap Clients.",
						w.name,
						if archetype then archetype.displayName else "?"
					),
					"info"
				)
			end
		end
	end
	lastWaitingIds = ids
	HudController.setClientsCount(#state.waiting)
	local clients = {}
	endsAt = {}
	for _, a in state.active do
		endsAt[a.studioId] = if a.remaining then os.clock() + a.remaining else nil
		clients[a.studioId] = { name = a.name, archetypeId = a.archetypeId, studioId = a.studioId }
	end
	HudController.setClients(clients)
	update()
	if panelOpen and Panel.isOpen(TITLE) then
		if listChanged then
			render()
		end
	else
		panelOpen = false
	end
end

local function onSessionResult(result: any)
	if typeof(result) ~= "table" then
		return
	end
	local rep = result.reputationDelta
	HudController.showMessage(
		string.format(
			"%s %s paid %d Cash · Rep %s%d",
			TIER_TEXT[result.tier] or "Session done",
			tostring(result.name),
			result.pay,
			if rep >= 0 then "+" else "",
			rep
		),
		if result.tier == "poor" then "warn" else "success"
	)
end

function ClientPanelController.init()
	catalog = Catalog.default()
	for _, a in archetypeList do
		archetypes[a.id] = a
	end
end

function ClientPanelController.start()
	HudController.onStartSession(function()
		remote("RequestStartSession"):FireServer(HudController.currentStudio())
	end)
	HudController.onStudio(WiringController.visit)
	HudController.onSignal(updateBanner)
	StateController.onChanged(updateStudios)
	HudController.onClients(function()
		panelOpen = true
		render()
	end)
	remote("ClientState").OnClientEvent:Connect(onClientState)
	remote("SessionResult").OnClientEvent:Connect(onSessionResult)
	RunService.Heartbeat:Connect(function()
		if next(endsAt) then
			update()
		end
	end)
end

return ClientPanelController
