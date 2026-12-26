--!strict
-- Building studios (D54): the list of what can be built and what stands already, and putting a studio anywhere on
-- the plot, seen from above. The preview follows shared/plot/Site, the same rules the server checks
-- (BuildService); the server decides.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NextStudio = require(Shared:WaitForChild("studio"):WaitForChild("NextStudio") :: ModuleScript) :: any
local Site = require(Shared:WaitForChild("plot"):WaitForChild("Site") :: ModuleScript) :: any
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local world = script.Parent.Parent:WaitForChild("world")
local CameraAim = require(world:WaitForChild("CameraAim") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local HudView =
	require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("HudView") :: ModuleScript) :: any
local Modes = require(world:WaitForChild("Modes") :: ModuleScript) :: any
local NeedsController = require(script.Parent:WaitForChild("NeedsController") :: ModuleScript) :: any
local OwnPlot = require(world:WaitForChild("OwnPlot") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local Pointer = require(world:WaitForChild("Pointer") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local Prompts = require(world:WaitForChild("Prompts") :: ModuleScript) :: any
local Room = require(world:WaitForChild("Room") :: ModuleScript) :: any
local StaffController = require(script.Parent:WaitForChild("StaffController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local StudioGhost = require(world:WaitForChild("StudioGhost") :: ModuleScript) :: any
local Windows =
	require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("Windows") :: ModuleScript) :: any
local WireCamera = require(world:WaitForChild("WireCamera") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local TITLE = "Build a studio"
local REACH = 11 -- studs from the table with the blueprints
local TAP_MAX_MOVE = 12 -- px; more is a drag
local WHEEL_STEP = 1.18
local ANSWER_SECONDS = 4 -- for the server to answer
local WATCH_SECONDS = 3 -- the camera stays to see the studio being put up
local FIRST_DELAY = 1.6 -- a new player sees their land first
local HEIGHT = 20 -- studs over the lawn that the picture shows as well
local GHOST_HIGH = 15 -- studs, about as high as the first studio

-- Next to the buttons while a studio is in hand.
local SHORT: { [string]: string } = {
	OFF_PLOT = "Off your plot",
	KEEP_FREE = "This stays free",
	TOO_CLOSE = "Too close",
	DOOR_BLOCKED = "Door is blocked",
	NO_WAY = "No way to a door",
}
local LONG: { [string]: string } = {
	OFF_PLOT = "That is not your land.",
	KEEP_FREE = "The yard, the lobby and the Green Room stay free.",
	TOO_CLOSE = "Leave a little room between two studios.",
	DOOR_BLOCKED = "Leave some room in front of every door.",
	NO_WAY = "Your clients could not reach every door any more.",
}

type InHand = {
	studioId: string,
	typeId: string?, -- of a new one; nil for one that moves
	name: string,
	lawn: BasePart,
	others: { any }, -- sites of the other studios
	spot: any,
	problem: string?,
	ghost: any,
	waiting: number?, -- the server was asked, at this time
	hold: Vector2?, -- from the finger to the middle of the studio
}

local BuildController = {}

local player = Players.LocalPlayer
local lawnPart: BasePart? = nil
local hand: InHand? = nil
local watchUntil = 0 -- the view from above is still open
local offered = false -- the first studio was put into a new player's hand
local goal: any, hiring: any = nil, nil -- what the banner says is next (NextStudio, StaffController)

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

function BuildController.isBuilding(): boolean
	return hand ~= nil
end

function BuildController.isListOpen(): boolean
	return Panel.isOpen(TITLE)
end

-- The view from above --------------------------------------------------------------

local function framePoints(): { Vector3 }
	local list, lawn = {}, lawnPart
	if lawn then
		for _, x in { 0, plotConfig.size[1] } do
			for _, z in { 0, plotConfig.size[2] } do
				table.insert(list, Room.toWorld(lawn, { x = x, y = 0, z = z }))
				table.insert(list, Room.toWorld(lawn, { x = x, y = HEIGHT, z = z }))
			end
		end
	end
	return list
end

local function openView(lawn: BasePart)
	watchUntil = 0
	if Modes.building then
		return
	end
	WiringController.leaveCloseUp()
	Modes.building = true
	WireCamera.open(lawn, framePoints, HudController.freeArea)
	ProximityPromptService.Enabled = false
	HudController.setRackControls(true)
end

local function closeView()
	if not Modes.building then
		return
	end
	Modes.building = false
	WireCamera.close()
	ProximityPromptService.Enabled = true
	HudController.setRackControls(false)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		task.spawn(CameraAim.behind, root, 4)
	end
end

-- A studio in hand -------------------------------------------------------------------

local function sitesOf(state: any, except: string?): { any }
	local list = {}
	for _, studioId in state.studios do
		local at = state.sites[studioId]
		if at and studioId ~= except then
			table.insert(list, Site.of(studioId, at))
		end
	end
	return list
end

local function showState(h: InHand)
	HudController.setPlacing({
		label = if h.problem then SHORT[h.problem] or "Not here" else h.name,
		ok = h.problem == nil,
	})
end

local function setSpot(h: InHand, wish: any)
	local spot = Site.fit(h.studioId, wish)
	if spot.x == h.spot.x and spot.z == h.spot.z and spot.r == h.spot.r then
		return
	end
	h.spot = spot
	local _, problem = Site.check(h.studioId, spot, h.others)
	h.problem = problem
	h.ghost.setSpot(spot, problem == nil)
	showState(h)
end

-- Puts it down, or back. `watch`: something is going up now.
local function letGo(watch: boolean)
	local h = hand
	if not h then
		return
	end
	hand = nil
	h.ghost.remove()
	HudController.setPlacing(nil)
	if watch then
		watchUntil = os.clock() + WATCH_SECONDS
	else
		closeView()
	end
end

function BuildController.cancel()
	letGo(false)
end

local function begin(studioId: string, typeId: string?, wish: any)
	local state, lawn = StateController.get(), lawnPart
	if hand or not state then
		return
	elseif not (lawn and lawn.Parent) or HudController.isInStore() then
		HudController.showMessage("Go back to your plot first.", "info")
		return
	end
	PlacementController.cancel()
	local others = sitesOf(state, studioId)
	local spot = Site.nearest(studioId, wish, others)
	if not spot then
		HudController.showMessage("There is no room left on your plot. Move or sell something first.", "warn")
		return
	end
	Windows.opening("Build")
	openView(lawn)
	local def = Studios.def(studioId)
	local h: InHand = {
		studioId = studioId,
		typeId = typeId,
		name = def.displayName,
		lawn = lawn,
		others = others,
		spot = spot,
		problem = nil,
		ghost = StudioGhost.new(lawn, studioId, spot),
		waiting = nil,
		hold = nil,
	}
	hand = h
	showState(h)
	if not HudController.isTeaching() then
		HudController.hint(
			"build",
			if Pointer.isMouse()
				then "Move the mouse, press R to turn, click to build it there."
				else "Drag the studio where you want it, then tap Place."
		)
	end
end

-- The corners of the studio in the player's hand, for the marker of the tutorial. Nil where it cannot stand.
function BuildController.ghostPoints(): { Vector3 }?
	local h = hand
	if not h or h.problem or h.waiting then
		return nil
	end
	local size, frame = Studios.def(h.studioId).size, StudioGhost.frame(h.lawn, h.spot)
	local list = {}
	for _, x in { -size[1] / 2, size[1] / 2 } do
		for _, z in { -size[2] / 2, size[2] / 2 } do
			table.insert(list, frame * Vector3.new(x, 0, z))
			table.insert(list, frame * Vector3.new(x, GHOST_HIGH, z))
		end
	end
	return list
end

-- A new studio of this kind.
function BuildController.begin(typeId: string)
	local state = StateController.get()
	if not state then
		return
	end
	local owned = {}
	for _, studioId in state.studios do
		owned[studioId] = true
	end
	begin(Studios.nextId(owned, typeId), typeId, (plotConfig.usual :: any)[typeId])
end

local function relocate(studioId: string)
	local state = StateController.get()
	local at = state and state.sites[studioId]
	if at then
		begin(studioId, nil, at)
	end
end

local function confirm()
	local h = hand
	if not h or h.waiting then
		return
	elseif h.problem then
		HudController.showMessage(LONG[h.problem] or "Not there.", "error")
		return
	end
	h.waiting = os.clock()
	if h.typeId then
		remote("RequestBuild"):FireServer(h.typeId, h.spot.x, h.spot.z, h.spot.r)
	else
		remote("RequestRelocate"):FireServer(h.studioId, h.spot.x, h.spot.z, h.spot.r)
	end
end

local function turn()
	local h = hand
	if h and not h.waiting then
		setSpot(h, { x = h.spot.x, z = h.spot.z, r = h.spot.r + 90 })
	end
end

-- Pointer ----------------------------------------------------------------------------

type Press = { input: InputObject, pos: Vector2, last: Vector2, drag: "none" | "studio" | "view" }
local press: Press? = nil

local function under(pos: Vector2): any?
	local camera, h = Workspace.CurrentCamera, hand
	if not (camera and h) then
		return nil
	end
	return Room.under(h.lawn, camera:ScreenPointToRay(pos.X, pos.Y))
end

local function moveTo(pos: Vector2)
	local h, at = hand, under(pos)
	if h and at and not h.waiting then
		local hold = h.hold or Vector2.zero
		setSpot(h, { x = at.x + hold.X, z = at.z + hold.Y, r = h.spot.r })
	end
end

local function isMouse(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseMovement
end

local function onPressed(input: InputObject, processed: boolean)
	local h = hand
	if not h or processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		turn()
	elseif input.KeyCode == Enum.KeyCode.X then
		BuildController.cancel()
	end
	local kind = input.UserInputType
	local isTouch = kind == Enum.UserInputType.Touch
	if
		press
		or not (isTouch or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2)
	then
		return
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local new: Press = { input = input, pos = pos, last = pos, drag = "none" }
	if kind == Enum.UserInputType.MouseButton2 then
		new.drag = "view"
	elseif isTouch then
		-- A finger on the studio takes it along; anywhere else it turns the view.
		local at = under(pos)
		local site = Site.of(h.studioId, h.spot)
		if at and Site.contains(site, at) then
			new.drag = "studio"
			h.hold = Vector2.new(h.spot.x - at.x, h.spot.z - at.z)
		else
			new.drag = "view"
		end
	end
	press = new
end

local function onMoved(input: InputObject)
	if not hand then
		return
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		local at = pos + GuiService:GetGuiInset()
		WireCamera.zoom(WHEEL_STEP ^ input.Position.Z, at.X, at.Y)
		return
	end
	local current = press
	if
		current
		and (
			current.input == input
			or (isMouse(input) and current.input.UserInputType ~= Enum.UserInputType.Touch)
		)
	then
		local by = pos - current.last
		current.last = pos
		if current.drag == "view" then
			WireCamera.turn(by)
			return
		end
		moveTo(pos)
	elseif isMouse(input) then
		moveTo(pos)
	end
end

local function onReleased(input: InputObject)
	local current, h = press, hand
	if not current or current.input ~= input then
		return
	end
	press = nil
	if not h then
		return
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local tapped = (pos - current.pos).Magnitude <= TAP_MAX_MOVE
	if input.UserInputType == Enum.UserInputType.MouseButton1 and tapped then
		moveTo(pos)
		confirm()
	elseif input.UserInputType == Enum.UserInputType.Touch and tapped then
		h.hold = nil
		moveTo(pos)
	end
	h.hold = nil
end

local pinch = 1
local function onPinch(positions: { Vector2 }, scale: number, _speed: number, state: Enum.UserInputState)
	if not hand or #positions < 2 then
		return
	end
	if state == Enum.UserInputState.Begin then
		pinch = 1
		press = nil
	end
	if scale > 0 then
		local at = (positions[1] + positions[2]) / 2 + GuiService:GetGuiInset()
		WireCamera.zoom(scale / pinch, at.X, at.Y)
		pinch = scale
	end
end

-- The list ---------------------------------------------------------------------------

local function perStuds(def: any): string
	return string.format("%d x %d studs", def.size[1], def.size[2])
end

local function askToSell(studioId: string, value: number)
	local name = Studios.def(studioId).displayName
	Panel.open("Sell the " .. name .. "?", {
		{
			text = "Sell it",
			sub = "Its gear goes back to your Inventory. The studio is gone for good.",
			model = UiModels.studio(Studios.typeOf(studioId)),
			cash = value,
			button = "Sell",
			enabled = true,
			onClick = function()
				Panel.close()
				remote("RequestSell"):FireServer(studioId)
			end,
		},
		{
			text = "Keep it",
			button = "Back",
			enabled = true,
			onClick = function()
				Panel.close()
				BuildController.openList()
			end,
		},
	})
end

function BuildController.openList()
	local state = StateController.get()
	if not state or hand then
		return
	end
	local rows: { any } = {}
	for _, kind in state.kinds do
		local def = Studios.type(kind.id)
		local free = kind.price <= 0
		local missing = kind.price - state.cash
		table.insert(rows, {
			text = def.displayName,
			gain = "Clients pay x" .. HudView.short(def.pay or 1),
			sub = perStuds(def)
				.. (if missing > 0 then "\nYou need " .. HudView.short(missing) .. " more Cash." else ""),
			model = UiModels.studio(kind.id),
			button = if free then "Build free" else "Build",
			cost = if free then nil else kind.price,
			enabled = missing <= 0,
			mark = if free then "PanelBuild" else nil,
			onClick = function()
				BuildController.begin(kind.id)
			end,
		})
	end
	for _, studioId in state.studios do
		local at = state.sites[studioId]
		table.insert(rows, {
			text = "Your " .. Studios.def(studioId).displayName,
			gain = if (at.income or 0) > 0 then "Up to " .. Money.rate(at.income) .. " Cash/s" else nil,
			sub = "Everything in it moves along",
			model = UiModels.studio(Studios.typeOf(studioId)),
			button = "Move",
			buttonIcon = "move",
			secondIcon = "sell",
			enabled = true,
			onClick = function()
				relocate(studioId)
			end,
			secondButton = if #state.studios > 1 then "Sell" else nil,
			onSecond = function()
				askToSell(studioId, at.value)
			end,
		})
	end
	Panel.open(TITLE, rows)
end

-- What the banner says is next.
local function buildNext()
	local g = goal
	if StateController.needs() then
		NeedsController.press()
	elseif hiring then
		StaffController.open()
	elseif not g then
		BuildController.openList()
	elseif g.ready then
		BuildController.begin(g.typeId)
	else
		HudController.showMessage(NextStudio.missing(g), "info")
	end
end

-- Everything together ------------------------------------------------------------------

local function step(dt: number)
	local h = hand
	if h then
		if not h.lawn:IsDescendantOf(Workspace) then
			letGo(false)
			return
		end
		if h.waiting and os.clock() - h.waiting > ANSWER_SECONDS then
			h.waiting = nil
		end
		h.ghost.update(dt)
	elseif Modes.building and os.clock() > watchUntil then
		closeView()
	end
end

local function onState(state: any)
	goal = NextStudio.goal(state)
	-- First fill what is there, then somebody who helps, unless the Cash for the next room is there already.
	hiring = if goal and goal.ready
		then nil
		else StaffController.card(state, if goal then goal.price else math.huge)
	HudController.setGoal(NeedsController.card(state) or hiring or goal)
	if Panel.isOpen(TITLE) then
		BuildController.openList()
	end
	-- A new player's first studio is put into their hand as soon as they have seen their land.
	if #state.studios == 0 and not state.tutorialDone and not offered and lawnPart then
		offered = true
		task.delay(FIRST_DELAY, function()
			local now = StateController.get()
			if now and #now.studios == 0 and not Panel.isOpen() then
				BuildController.begin(Studios.types[1].id)
			end
		end)
	end
end

function BuildController.start()
	HudController.onBuild(BuildController.openList)
	HudController.onUpgrade(buildNext)
	HudController.onPlacer(function(action: string)
		if not hand then
			return
		elseif action == "Place" then
			confirm()
		elseif action == "Cancel" then
			BuildController.cancel()
		elseif action == "TurnStart" then
			turn()
		end
	end)
	OwnPlot.watch("Lawn", function(part)
		lawnPart = part
		local state = StateController.get()
		if state then
			onState(state)
		end
	end)
	OwnPlot.watch("BuildTable", function(part)
		if part:GetAttribute("BuildTable") then
			Prompts.new(
				part,
				{ object = "Blueprints", action = "Build a studio", reach = REACH },
				BuildController.openList
			)
		end
	end)
	StateController.onChanged(onState)
	UserInputService.InputBegan:Connect(onPressed)
	UserInputService.InputChanged:Connect(onMoved)
	UserInputService.InputEnded:Connect(onReleased)
	UserInputService.TouchPinch:Connect(onPinch)
	RunService.RenderStepped:Connect(step)
	remote("ActionResult").OnClientEvent:Connect(function(action, ok)
		if (action == "build" or action == "relocate") and hand then
			if ok then
				letGo(true)
			else
				hand.waiting = nil
			end
		end
	end)
end

return BuildController
