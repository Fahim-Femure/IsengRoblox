--!strict
-- Clients UI (GDD 10.1): the waiting list (accept / decline), a banner for the active client with
-- "Start session" and a countdown, and the result of each session. Display only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("signal"):WaitForChild("Catalog") :: ModuleScript) :: any
local Satisfaction =
	require(Shared:WaitForChild("clients"):WaitForChild("Satisfaction") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local archetypeList = require(Shared:WaitForChild("config"):WaitForChild("archetypes") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local TIER_TEXT = { bonus = "Great session!", normal = "Good session", poor = "Rough session" }

local ClientPanelController = {}

local catalog: any
local archetypes: { [string]: any } = {}
local clientState: any = { waiting = {}, active = nil }
local panelOpen = false
local lastWaitingIds: { [number]: boolean } = {}

local remainingAt: number? = nil -- local clock time the active session ends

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
		table.insert(parts, if counts[defId] > 1 then string.format("%d× %s", counts[defId], name) else name)
	end
	return table.concat(parts, ", ")
end

-- The first unlocked studio whose placed devices can serve this archetype (server re-checks).
local function studioFor(archetype: any): (string?, boolean)
	local state = StateController.get()
	if not state then
		return nil, false
	end
	for _, studioId in state.studios do
		local defs = {}
		for _, item in state.items do
			if item.spot and item.spot.studio == studioId then
				table.insert(defs, item.defId)
			end
		end
		if Satisfaction.canServe(defs, archetype.items) then
			return studioId, true
		end
	end
	return state.studios[1], false
end

local function render()
	local rows = {}
	local busy = clientState.active ~= nil
	for _, w in clientState.waiting do
		local archetype = archetypes[w.archetypeId]
		if archetype then
			local studioId, servable = studioFor(archetype)
			local leaves = math.floor(w.leavesIn)
			table.insert(rows, {
				text = string.format("%s · %s", w.name, archetype.displayName),
				sub = string.format(
					"Needs %s · ~%d Cash · %s%s",
					needsText(archetype),
					archetype.basePay,
					if w.walking
						then "on the way"
						else string.format("leaves in %d:%02d", leaves // 60, leaves % 60),
					if servable then "" else " · missing gear"
				),
				model = UiModels.npc(w.name, w.archetypeId),
				button = if busy then "Busy" else "Accept",
				enabled = not busy and studioId ~= nil,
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
	Panel.open("Clients waiting", rows)
end

local function updateBanner()
	local a = clientState.active
	if not a then
		HudController.setClientBanner(nil)
		return
	end
	local archetype = archetypes[a.archetypeId]
	if a.state == "playing" and remainingAt then
		local left = math.max(0, remainingAt - os.clock())
		local seconds = math.ceil(left)
		HudController.setClientBanner({
			title = a.name .. " is playing",
			progress = if archetype then 1 - left / archetype.sessionSeconds else 0,
			timeLeft = string.format("%d:%02d", seconds // 60, seconds % 60),
		})
		return
	end
	if a.state == "waiting" then
		HudController.setClientBanner({
			title = a.name .. " is walking in",
			hint = "Check the cables meanwhile",
			walking = true,
		})
		return
	end
	local score, goal = HudController.signal()
	local ready = score >= goal
	HudController.setClientBanner({
		title = a.name .. (if ready then " is ready" else " is here"),
		hint = if ready then "Signal above goal" else "Signal below goal",
		ready = ready,
	})
end

local function onClientState(state: any)
	if typeof(state) ~= "table" then
		return
	end
	-- While a session plays the server sends its time every second; the list only needs a refresh
	-- when who is waiting or whether we are busy changes.
	local listChanged = #state.waiting ~= #clientState.waiting
		or (state.active ~= nil) ~= (clientState.active ~= nil)
	clientState = state
	-- Announce new arrivals.
	local ids = {}
	for _, w in state.waiting do
		ids[w.id] = true
		if not lastWaitingIds[w.id] then
			listChanged = true
			local archetype = archetypes[w.archetypeId]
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
	lastWaitingIds = ids
	HudController.setClientsCount(#state.waiting)
	local a = state.active
	remainingAt = if a and a.remaining then os.clock() + a.remaining else nil
	HudController.setClient(
		if a then { name = a.name, archetypeId = a.archetypeId, studioId = a.studioId } else nil
	)
	updateBanner()
	if panelOpen and Panel.isOpen() then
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
		remote("RequestStartSession"):FireServer()
	end)
	HudController.onSignal(updateBanner)
	HudController.onClients(function()
		panelOpen = true
		render()
	end)
	remote("ClientState").OnClientEvent:Connect(onClientState)
	remote("SessionResult").OnClientEvent:Connect(onSessionResult)
	RunService.Heartbeat:Connect(function()
		if remainingAt then
			updateBanner()
		end
	end)
end

return ClientPanelController
