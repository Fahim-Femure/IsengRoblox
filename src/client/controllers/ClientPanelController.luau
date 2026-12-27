--!strict
-- Clients UI (GDD 10.1, M2 K2): the waiting list (accept / decline), the keys of the studios with what
-- goes on in each, and a banner for the client in the studio on screen with "Start session" and a countdown.
-- What they paid stands over their head (world/PayText). Display only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("signal"):WaitForChild("Catalog") :: ModuleScript) :: any
local Comfort = require(Shared:WaitForChild("studio"):WaitForChild("Comfort") :: ModuleScript) :: any
local Desk = require(Shared:WaitForChild("clients"):WaitForChild("Desk") :: ModuleScript) :: any
local Fame = require(Shared:WaitForChild("clients"):WaitForChild("Fame") :: ModuleScript) :: any
local Assign = require(Shared:WaitForChild("clients"):WaitForChild("Assign") :: ModuleScript) :: any
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Needs = require(Shared:WaitForChild("studio"):WaitForChild("Needs") :: ModuleScript) :: any
local Quote = require(Shared:WaitForChild("clients"):WaitForChild("Quote") :: ModuleScript) :: any
local Regulars = require(Shared:WaitForChild("clients"):WaitForChild("Regulars") :: ModuleScript) :: any
local Rent = require(Shared:WaitForChild("clients"):WaitForChild("Rent") :: ModuleScript) :: any
local Style = require(Shared:WaitForChild("clients"):WaitForChild("Style") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local bandConfig = require(Shared:WaitForChild("config"):WaitForChild("bands") :: ModuleScript) :: any
local economy = require(Shared:WaitForChild("config"):WaitForChild("economy") :: ModuleScript) :: any
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any

local BandGearController = require(script.Parent:WaitForChild("BandGearController") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StaffController = require(script.Parent:WaitForChild("StaffController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local Windows =
	require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("Windows") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local TITLE, BANDS_TITLE = "Clients waiting", "Special bands"
local HURRY_SECONDS = 20 -- so little time left shows in red
local BAND_SECONDS = 8 -- how long the news of a special band stays up
local FEW = 2 -- pieces: with no more than that missing, a better studio is worth a word

local ClientPanelController = {}

local catalog: any
local archetypes: { [string]: any } = Bands.directory
local clientState: any = { waiting = {}, active = {} }
local panelOpen = false
local lastWaitingIds: { [number]: boolean } = {}
local empty: { [string]: boolean } = {} -- studios nobody can play in, they lack gear
local comfort: { [string]: number } = {} -- by studio
local offers: { any } = {} -- who could come in now (clients/Desk.Offer), each with its `client`
local accepted: { [number]: boolean } = {} -- let in with the key of the banner; the server has not said so yet
local act: (() -> ())? = nil -- what the key of the banner does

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
		if archetype.members and #archetype.members > 2 and def then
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

-- The player's studios, small ones first.
local function ownStudios(): { any }
	local state = StateController.get()
	local list = {}
	for _, studioId in if state then state.studios else {} do
		table.insert(list, Studios.def(studioId))
	end
	return list
end

-- What a studio lacks for a client, by name.
local function lacks(defIds: { string }, archetype: any): string
	local words = Needs.words(Needs.missing(defIds, archetype) or {}, defIds)
	return if words == "" then "needs other gear" else "needs " .. words
end

local function styleOf(studioId: string?): string?
	local known = if studioId then StateController.styleOf(studioId) else nil
	return if known then known.style else nil
end

-- The player's studios as clients/Assign sees them, and what stands in each.
local function ownRooms(): ({ any }, { [string]: { string } })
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
	return rooms, gear
end

local function shortName(studioId: string): string
	local def = Studios.def(studioId)
	return if def then def.short else studioId
end

-- Where a client whom no studio is fit for would pay most.
local function bestFor(rooms: { any }, archetype: any): string?
	local best: string?, most = nil, 0
	for _, room in rooms do
		local pay = Assign.payIn(rooms, archetype, room.id)
		if pay > most then
			best, most = room.id, pay
		end
	end
	return best
end

-- Which studio a client goes to, or waits for, and what a better one lacks for them.
local function whereText(
	place: any,
	holds: boolean,
	rooms: { any },
	gear: { [string]: { string } },
	archetype: any
): string
	local name = shortName(place.studioId)
	if place.verdict == "BUSY" then
		return if holds or not clientIn(place.studioId) then "Waits for " .. name else name .. " is taken"
	end
	local better = Assign.better(rooms, archetype, place.studioId)
	if better and #(Needs.missing(gear[better], archetype) or {}) <= FEW then
		return string.format("To %s. %s %s", name, shortName(better), lacks(gear[better], archetype))
	end
	return "To " .. name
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

-- What special bands there are and how likely they are to come. The chances are the ones Encore uses.
local function showBands()
	local state = StateController.get()
	local met = if state then state.bandsMet or {} else {}
	local rows: { any } = {
		{
			text = string.format("Every %d minutes one may visit", bandConfig.everySeconds // 60),
			sub = "If your studios have the gear for it. Nothing you can buy changes the chances.",
		},
	}
	for _, grade in bandConfig.grades do
		local all, seen = 0, 0
		for _, band in bandConfig.list do
			if band.grade == grade.id then
				all += 1
				seen += if met[band.id] then 1 else 0
			end
		end
		table.insert(rows, {
			tag = Panel.gradeTag(grade),
			text = string.format("%g%% chance", grade.chance * 100),
			sub = string.format("%s. Met %d of %d.", grade.when, seen, all),
		})
	end
	table.insert(rows, 2, {
		text = "Your collection",
		sub = "Gear you bought from them",
		button = "Open",
		enabled = true,
		onClick = BandGearController.openCollection,
	})
	Panel.open(BANDS_TITLE, rows)
end

-- What stands in one of the studios.
local function defsIn(rooms: { any }, studioId: string?): { string }
	for _, room in rooms do
		if room.id == studioId then
			return room.defIds
		end
	end
	return {}
end

-- What a client pays in this studio. `regular`: how well they know the player (clients/Regulars).
local function cashOf(archetype: any, studioId: string?, rooms: { any }, regular: number?): number
	local state, there = StateController.get(), Style.apply(archetype, styleOf(studioId), studioId)
	if not state then
		return there.basePay
	end
	local rent = Rent.best(defsIn(rooms, studioId), archetype.items)
	return Quote.cash(there, economy, state.city, state.perks, state.boosts, rent, regular)
end

-- The pill of a client the player knows.
local function regularTag(rank: number?): any?
	local level = Regulars.level(rank)
	return if level
		then { text = level.name, color = Color3.fromHex(level.color), ink = Color3.fromHex(level.ink) }
		else nil
end

local function render()
	local rows: { any } = {}
	local several = #ownStudios() > 1
	local waiting = table.clone(clientState.waiting)
	table.sort(waiting, function(a, b) -- a special band first, then as they stand in line
		return if a.special ~= b.special then a.special else a.id < b.id
	end)
	-- The same plan the server makes (clients/Assign): the higher a client ranks, the better the studio.
	local rooms, gear = ownRooms()
	local line = {}
	for _, w in waiting do
		if archetypes[w.archetypeId] then
			table.insert(line, w)
		end
	end
	local places = Assign.plan(line, rooms, archetypes, HudController.currentStudio())
	local offer = BandGearController.offer()
	if offer and not (waiting[1] and waiting[1].special) then -- they play now, or have just played
		table.insert(rows, {
			tag = Panel.gradeTag(Bands.gradeOf(offer.bandId)),
			text = Bands.gearName(offer.bandId),
			sub = "For sale. " .. BandGearController.timeText(),
			model = UiModels.gear(offer.bandId),
			button = "Look",
			enabled = true,
			onClick = function()
				panelOpen = false
				BandGearController.open()
			end,
		})
	end
	for _, w in waiting do
		local archetype = archetypes[w.archetypeId]
		if archetype then
			local place = places[w.id]
			local studioId, verdict = place.studioId, place.verdict
			-- Where they would play, also if they have to wait for it: what they pay depends on it.
			local offered = if verdict ~= "UNFIT" then studioId else nil
			local where, best = "", offered
			if verdict == "UNFIT" then
				best = bestFor(rooms, archetype) or studioId
				where = "\n" .. shortName(best) .. " " .. lacks(gear[best] or {}, archetype)
			elseif several then
				where = "\n" .. whereText(place, w.holds == true, rooms, gear, archetype)
			end
			local style = styleOf(offered)
			local match = if Style.isLiked(style, archetype.id)
				then " (" .. Style.get(style).displayName .. ")"
				else ""
			local leaves = math.floor(w.leavesIn)
			local grade = Bands.gradeOf(archetype.id)
			table.insert(rows, {
				tag = if grade then Panel.gradeTag(grade) else regularTag(w.regular),
				text = if grade
					then archetype.displayName
					else string.format("%s, %s", w.name, archetype.displayName),
				cash = cashOf(archetype, best, rooms, w.regular), -- also in a studio that lacks something for them
				-- Said only where it is more than usual.
				reputation = if Fame.more(archetype, economy) > 0
					then Fame.of(archetype, "bonus", economy)
					else nil,
				aside = if w.walking
					then "on the way"
					else string.format(
						if Fame.more(archetype, economy) > 0 then "%d:%02d" else "leaves in %d:%02d", -- less room
						leaves // 60,
						leaves % 60
					),
				hurry = not w.walking and leaves <= HURRY_SECONDS,
				sub = needsText(archetype) .. where .. (if verdict == "OK" and several then match else ""),
				model = UiModels.npc(w.name, w.archetypeId),
				button = if verdict == "BUSY"
					then "Busy"
					elseif verdict == "UNFIT" then "Not yet"
					else "Accept",
				mark = if verdict == "OK" then "PanelAccept" else nil,
				enabled = verdict == "OK" and studioId ~= nil,
				onClick = function()
					Panel.close()
					panelOpen = false
					remote("RequestAccept"):FireServer(w.id, HudController.currentStudio())
				end,
				-- Too easy to hit by mistake for somebody who may not come back; they leave by themselves.
				-- Instead there is what they sell.
				secondButton = if not grade then "Decline" elseif offer then "Offer" else nil,
				secondCalm = grade ~= nil,
				onSecond = function()
					if grade then
						panelOpen = false
						BandGearController.open()
					else
						remote("RequestDecline"):FireServer(w.id)
					end
				end,
			})
		end
	end
	if several then -- the bands come from the second studio on
		table.insert(rows, {
			text = BANDS_TITLE,
			icon = "band",
			sub = "Rare visitors who pay more",
			button = "Info",
			enabled = true,
			onClick = function()
				panelOpen = false
				showBands()
			end,
		})
	end
	Panel.open(TITLE, rows)
end

-- A band goes by what it is, somebody alone by their name.
local function titleOf(a: any): string
	local archetype = archetypes[a.archetypeId]
	return if archetype and archetype.members then archetype.displayName else a.name
end

-- Who could come in right now. In the opening the tutorial leads to the list instead.
local function refreshOffers()
	offers = {}
	if HudController.isTeaching() or not StateController.get() then
		return
	end
	local rooms, line, still = ownRooms(), {}, {}
	for _, w in clientState.waiting do
		if archetypes[w.archetypeId] then
			table.insert(line, w)
			still[w.id] = accepted[w.id]
		end
	end
	accepted = still
	local places = Assign.plan(line, rooms, archetypes, HudController.currentStudio())
	for _, w in line do
		local place = places[w.id]
		if place.verdict == "OK" and place.studioId and not accepted[w.id] then
			local cash = cashOf(archetypes[w.archetypeId], place.studioId, rooms, w.regular)
			table.insert(offers, { id = w.id, studioId = place.studioId, cash = cash, client = w })
		end
	end
end

local function startIn(studioId: string): () -> ()
	return function()
		remote("RequestStartSession"):FireServer(studioId)
	end
end

-- Somebody else plugs in the cables; their name for it.
local function helper(): string?
	local state = StateController.get()
	return if StaffController.isOnDuty("technician")
		then "The technician"
		elseif state and state.autoWire then "Auto-Patch"
		else nil
end

-- The banner about the client in the studio on the screen, and what its key does.
local function bannerHere(a: any): (any, (() -> ())?)
	local left, progress = playingIn(a)
	if left then
		return {
			title = titleOf(a) .. " is playing",
			progress = progress,
			timeLeft = clock(left),
			here = true,
		},
			nil
	end
	local score, goal = HudController.signal()
	local ready = score >= goal
	if a.state == "waiting" then
		-- With the cables in place the start can be asked for already.
		local early = ready and not a.eager and not HudController.isTeaching()
		local who = helper()
		return {
			title = titleOf(a) .. " is walking in",
			hint = if a.eager
				then "They start as soon as they are there"
				elseif early then "The cables are fine"
				elseif who then who .. " plugs everything in"
				else "Check the cables meanwhile",
			walking = true,
			ready = early or nil,
			here = true,
		},
			if early then startIn(a.studioId) else nil
	end
	-- With a good signal the room is what is left to do better.
	local cosy, archetype = comfort[a.studioId] or 0, archetypes[a.archetypeId]
	local wish = if archetype
		then Style.apply(archetype, styleOf(a.studioId), a.studioId).environmentTarget
		else 0
	return {
		title = titleOf(a) .. (if ready then " is ready" else " is here"),
		hint = if ready
				and cosy < wish
				and not HudController.isTeaching()
			then string.format("Comfort %d of %d", cosy, wish)
			else string.format("Signal %d, goal %d", math.floor(score), goal),
		ready = ready,
		here = true,
	},
		startIn(a.studioId)
end

-- One key for the whole round (D69): let somebody in, start them, and the same in every other studio, without a list and
-- without walking there.
local function updateBanner()
	local teaching = HudController.isTeaching()
	-- In the Music Store the player is in none of their studios, whichever was on the screen last.
	local isAway = HudController.isInStore() and not teaching
	local current = if isAway then nil else HudController.currentStudio()
	local guests = {}
	for _, a in clientState.active do
		if a.studioId == current or not teaching then
			local score, goal = WiringController.signalOf(a.studioId)
			table.insert(guests, {
				studioId = a.studioId,
				state = a.state,
				eager = a.eager,
				score = score,
				goal = goal,
				client = a,
			})
		end
	end
	local next_ = Desk.next(guests, offers, current, helper() ~= nil)
	local banner: any = nil
	act = nil
	if not next_ then
		local a = if isAway then clientIn(HudController.currentStudio()) else nil
		if a then
			banner, act = bannerHere(a) -- how far the song is
		end
	elseif next_.kind == "here" then
		banner, act = bannerHere(next_.guest.client)
	elseif next_.kind == "offer" then
		local w = next_.offer.client
		local archetype = archetypes[w.archetypeId]
		banner = {
			title = if archetype.members
				then archetype.displayName
				else w.name .. ", " .. archetype.displayName,
			hint = "Pays " .. Money.short(next_.offer.cash) .. (if #ownStudios() > 1
				then " (" .. shortName(next_.offer.studioId) .. ")"
				else ""),
			offer = true,
		}
		act = function()
			accepted[w.id] = true
			remote("RequestAccept"):FireServer(w.id, HudController.currentStudio())
			refreshOffers()
			updateBanner()
		end
	else
		local a = next_.guest.client
		local isStart, coming = next_.kind == "start", a.state == "waiting"
		banner = {
			title = titleOf(a)
				.. (if not isStart then " needs cables" elseif coming then " is walking in" else " is ready"),
			hint = "In the " .. Studios.def(a.studioId).displayName,
			ready = isStart or nil,
			away = not isStart or nil,
		}
		act = if isStart
			then startIn(a.studioId)
			else function()
				Windows.opening("Visit", "Inventory")
				WiringController.visit(a.studioId)
			end
	end
	HudController.setClientBanner(banner)
end

local function updateStudios()
	local list = {}
	for _, studio in ownStudios() do
		local key: any =
			{ id = studio.id, name = studio.short, status = if empty[studio.id] then "empty" else "free" }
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

local function refresh()
	refreshOffers()
	updateBanner()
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
	-- Ordinary clients are a number on the Clients key; only a special band is news.
	local ids = {}
	for _, w in state.waiting do
		ids[w.id] = true
		if not lastWaitingIds[w.id] then
			listChanged = true
			local archetype = archetypes[w.archetypeId]
			local grade = Bands.gradeOf(w.archetypeId)
			if grade then
				HudController.showMessage(
					string.format(
						"%s band on the way: %s! Tap Clients.",
						grade.displayName,
						archetype.displayName
					),
					"info",
					BAND_SECONDS,
					{ face = Color3.fromHex(grade.color), ink = Color3.fromHex(grade.ink) }
				)
			end
		end
	end
	lastWaitingIds = ids
	HudController.setClientsCount(#state.waiting)
	refreshOffers()
	endsAt = {}
	for _, a in state.active do
		endsAt[a.studioId] = if a.remaining then os.clock() + a.remaining else nil
	end
	update()
	if panelOpen and Panel.isOpen(TITLE) then
		if listChanged then
			render()
		end
	else
		panelOpen = false
	end
end

-- For the tutorial (GuideController) -------------------------------------------------

function ClientPanelController.isListOpen(): boolean
	return Panel.isOpen(TITLE)
end

function ClientPanelController.isAnyoneWaiting(): boolean
	return #clientState.waiting > 0
end

-- How far the client in the player's studio is.
function ClientPanelController.clientHere(): string
	local studioId = HudController.currentStudio()
	local a = if studioId then clientIn(studioId) else nil
	if not a then
		return "none"
	end
	return if a.state == "playing" then "playing" elseif a.state == "seated" then "here" else "coming"
end

function ClientPanelController.init()
	catalog = Catalog.default()
end

function ClientPanelController.start()
	HudController.onStartSession(function()
		if act then
			act()
		end
	end)
	HudController.onStudio(function(studioId: string)
		Windows.opening("Visit", "Inventory") -- the shelf shows the gear of that one then
		WiringController.visit(studioId)
	end)
	HudController.onSignal(function()
		refresh()
		updateStudios() -- the keys of the studios say the same as the banner
	end)
	StateController.onChanged(function()
		local _, gear = ownRooms()
		empty, comfort = {}, {}
		for studioId, defIds in gear do
			empty[studioId] = not Needs.serves(defIds)
			comfort[studioId] = Comfort.of(defIds)
		end
		refresh()
		updateStudios()
	end)
	HudController.onClients(function()
		panelOpen = true
		render()
	end)
	remote("ClientState").OnClientEvent:Connect(onClientState)
	remote("ActionResult").OnClientEvent:Connect(function(action: string, ok: boolean)
		if action == "accept" and not ok then
			accepted = {} -- they can be asked in again
			refresh()
		end
	end)
	RunService.Heartbeat:Connect(function()
		if next(endsAt) then
			update()
		end
	end)
end

return ClientPanelController
