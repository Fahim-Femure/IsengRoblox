--!strict
-- Leads a new player through the tutorial (D52): looks at what is on their screen, asks shared/tutorial/Guide
-- what to do next, writes that in the tutorial box and lights up the thing it is about. Display only.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guide = require(Shared:WaitForChild("tutorial"):WaitForChild("Guide") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local world = script.Parent.Parent:WaitForChild("world")
local BuildController = require(script.Parent:WaitForChild("BuildController") :: ModuleScript) :: any
local ClientPanelController =
	require(script.Parent:WaitForChild("ClientPanelController") :: ModuleScript) :: any
local GuideView = require(ui:WaitForChild("GuideView") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local InventoryController = require(script.Parent:WaitForChild("InventoryController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local StoreController = require(script.Parent:WaitForChild("StoreController") :: ModuleScript) :: any
local Pointer = require(world:WaitForChild("Pointer") :: ModuleScript) :: any
local StoreWorld = require(world:WaitForChild("StoreWorld") :: ModuleScript) :: any
local TravelController = require(script.Parent:WaitForChild("TravelController") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local LOOK_SECONDS = 0.1 -- how often the facts are looked at; the marker follows its thing every frame
local WIRE_LINES = 2 -- the box keeps its height while wiring, or the view would move with every text

-- Where the keys are that Guide names. Everything else belongs to the HUD.
local PLACES: { [string]: (of: string?) -> GuiObject? } = {
	Buy = function()
		return StoreController.find("Buy", nil)
	end,
	SectionBuy = function(of)
		return StoreController.find("SectionBuy", of)
	end,
	SectionTab = function(of)
		return StoreController.find("SectionTab", of)
	end,
	SectionClose = function()
		return StoreController.find("SectionClose", nil)
	end,
	PanelBuild = function()
		return Panel.find("PanelBuild")
	end,
	PlaceAll = function()
		return InventoryController.find("PlaceAll")
	end,
	PanelAccept = function()
		return Panel.find("PanelAccept")
	end,
	PanelClose = function()
		return Panel.find("PanelClose") or InventoryController.find("Close")
	end,
	GoStore = function()
		return TravelController.find("store")
	end,
	GoHome = function()
		return TravelController.find("home")
	end,
	TravelClose = function()
		return TravelController.find("close")
	end,
}

-- Where the bubble must not cover what belongs to the key.
local SIDES: { [string]: string } = {
	Start = "right", -- the words of the step are below it
	SectionTab = "above",
	SectionBuy = "below",
	Place = "right", -- over it is the message that says why it does not go there
}
local SHORT_SIDES: { [string]: string } = { Buy = "right", SectionTab = "left" } -- on a phone
-- The end of the tutorial says so, and points at what comes next. On a phone one after the other.
local OPEN_SECONDS, GOAL_SECONDS = 5, 11
local PAID_SECONDS = 2.5 -- to see what the first client paid

local GuideController = {}

local step: any = nil -- as the server sent it
local target: any = nil -- Guide.Target
local shownText: string? = nil
local lastKey = ""
local lastLook = 0
local goalUntil = 0
local filling: string? = nil -- the empty studio the goal is about
local heading: string? = nil -- the store item the player was sent to; it stays until they have it

local function isShown(object: GuiObject): boolean
	local at: Instance? = object
	while at and at:IsA("GuiObject") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil and object.AbsoluteSize.X > 1
end

-- What is still to buy: the nearest first, but whoever is on the way to something is not sent elsewhere.
local function neededNow(): { any }
	local list = StoreController.needed()
	for i, item in list do
		if item.id == heading then
			table.insert(list, 1, table.remove(list, i) :: any)
			break
		end
	end
	heading = if list[1] and HudController.isInStore() then list[1].id else nil
	return list
end

local function factsNow(): any
	local build, travel = HudController.find("Build"), HudController.find("Travel")
	local open = StoreController.open()
	return {
		inStore = HudController.isInStore(),
		travel = TravelController.isOpen(),
		closeUp = WiringController.isCloseUp(),
		holding = WiringController.held(),
		placing = PlacementController.isPlacing(),
		building = BuildController.isBuilding(),
		mouse = Pointer.isMouse(),
		canBuild = build ~= nil and build.Visible,
		panel = if ClientPanelController.isListOpen()
			then "clients"
			elseif BuildController.isListOpen() then "build"
			elseif Panel.isOpen() then "other"
			elseif InventoryController.isOpen() then "gear"
			else "none",
		section = open.section,
		covered = open.section ~= nil and not (travel and isShown(travel)),
		card = open.card,
		needed = neededNow(),
		waiting = ClientPanelController.isAnyoneWaiting(),
		client = ClientPanelController.clientHere(),
		hint = if step.id == "wire_up" then WiringController.nextCable() else nil,
	}
end

local function keyOf(t: any): string
	if not t then
		return ""
	end
	local port = t.at or t.from
	return table.concat(
		{ t.kind, t.name or t.id or "", t.of or "", if port then port.deviceId .. port.portId else "" },
		"/"
	)
end

local function look()
	local guide = Guide.next(step, factsNow())
	target = guide.target
	local key = step.id .. keyOf(target)
	if key ~= lastKey then
		lastKey = key
		GuideView.fresh()
	end
	if guide.text ~= shownText then
		shownText = guide.text
		HudController.setTutorial({
			id = step.id,
			text = guide.text,
			index = step.index,
			total = step.total,
			button = step.button,
			lines = if step.id == "wire_up" then WIRE_LINES else nil,
		})
	end
end

-- A point of the world on the screen, as GuiObject.AbsolutePosition counts, and whether it can be seen.
local function onScreen(point: Vector3): (Vector2, boolean)
	local camera = Workspace.CurrentCamera
	local p, visible = camera:WorldToScreenPoint(point)
	return Vector2.new(p.X, p.Y), visible and p.Z > 0
end

-- The box around some points on the screen.
local function boxAround(points: { Vector3 }): any
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, point in points do
		local p = onScreen(point)
		x0, y0 = math.min(x0, p.X), math.min(y0, p.Y)
		x1, y1 = math.max(x1, p.X), math.max(y1, p.Y)
	end
	return { x = x0, y = y0, w = x1 - x0, h = y1 - y0 }
end

-- The box around a part on the screen. Nil if its middle is out of the picture.
local function boxOf(part: BasePart): any?
	local _, visible = onScreen(part.Position)
	if not visible then
		return nil
	end
	local half, points = part.Size / 2, {}
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				table.insert(points, part.CFrame * Vector3.new(half.X * x, half.Y * y, half.Z * z))
			end
		end
	end
	return boxAround(points)
end

-- The part of the screen no key lies on, as GuiObject.AbsolutePosition counts.
local function freeRect(): any
	local free, inset = HudController.freeArea(), GuiService:GetGuiInset()
	return {
		x = free.left - inset.X,
		y = free.top - inset.Y,
		w = free.right - free.left,
		h = free.bottom - free.top,
	}
end

local function drawItem(id: string)
	local part = StoreWorld.partOf(id)
	if not part then
		GuideView.hide()
		return
	end
	local box, free = boxOf(part), freeRect()
	if box then
		local x, y = box.x + box.w / 2, box.y + box.h / 2
		if x > free.x and x < free.x + free.w then
			GuideView.mark(box, "Walk here", false)
		else -- behind the keys
			local toIt = Vector2.new(x - free.x - free.w / 2, y - free.y - free.h / 2)
			GuideView.away(toIt, "This way", free)
		end
		return
	end
	-- Which way to turn: left or right, or ahead if it is far above or below the picture.
	local at = Workspace.CurrentCamera.CFrame:PointToObjectSpace(part.Position)
	GuideView.away(Vector2.new(at.X, if at.Z > 0 then 0 else -at.Y), "This way", free)
end

local function draw()
	local t = target
	if not t then
		GuideView.hide()
	elseif t.kind == "ui" then
		local place = PLACES[t.name]
		local object = if place then place(t.of) else HudController.find(t.name)
		if object and isShown(object) then
			local at, size = object.AbsolutePosition, object.AbsoluteSize
			GuideView.mark(
				{ x = at.X, y = at.Y, w = size.X, h = size.Y },
				if Pointer.isMouse() then "Click here" else "Tap here",
				true,
				if HudController.isShort() then SHORT_SIDES[t.name] or SIDES[t.name] else SIDES[t.name]
			)
		else
			GuideView.hide()
		end
	elseif t.kind == "item" then
		drawItem(t.id)
	elseif t.kind == "ghost" then
		local points = BuildController.ghostPoints()
		if points then
			GuideView.mark(boxAround(points), "Click to build it here", false)
		else
			GuideView.hide()
		end
	elseif t.kind == "cable" then
		local a, b = WiringController.socketOf(t.from), WiringController.socketOf(t.to)
		if a and b then
			GuideView.path((onScreen(a)), (onScreen(b)), "Drag from here", "to here", freeRect())
		else
			GuideView.hide()
		end
	elseif t.kind == "port" then
		local at = WiringController.socketOf(t.at)
		if at then
			local p = onScreen(at)
			GuideView.mark({ x = p.X, y = p.Y, w = 0, h = 0 }, "Drop it here", false)
		else
			GuideView.hide()
		end
	end
end

-- After the last step: what all of this is for.
local function drawGoal()
	local object = HudController.find("Goal")
	if os.clock() > goalUntil or HudController.isInStore() or Panel.isOpen() then
		goalUntil = 0
		GuideView.hide()
	elseif object and isShown(object) then
		local at, size = object.AbsolutePosition, object.AbsoluteSize
		GuideView.mark({ x = at.X, y = at.Y, w = size.X, h = size.Y }, "Your next goal", true)
	else
		GuideView.hide()
	end
end

-- A studio stands empty for the first time: the box on the HUD says what it takes (NeedsController).
local function onState()
	local needs = StateController.needs()
	local id = if needs then needs.studioId else nil
	if id and id ~= filling and not step then
		goalUntil = os.clock() + GOAL_SECONDS
		GuideView.fresh()
	end
	filling = id
end

-- The step the server says the player is on, nil once the tutorial is over.
function GuideController.setStep(new: any?)
	local isOver = step ~= nil and not new
	step = new
	lastLook = 0
	if new then
		return
	end
	target, shownText, lastKey = nil, nil, ""
	GuideView.hide()
	HudController.setTutorial(nil)
	if isOver then
		goalUntil = os.clock() + GOAL_SECONDS
		task.delay(PAID_SECONDS, function()
			if not step then
				WiringController.leaveCloseUp() -- they were paid: out of the studio, to what comes next
			end
		end)
		GuideView.fresh()
		HudController.showMessage(
			"Your studio is open! A few more sessions pay for your second room.",
			"success",
			OPEN_SECONDS
		)
	end
end

function GuideController.start()
	StateController.onChanged(onState)
	RunService.RenderStepped:Connect(function()
		if not step then
			if goalUntil > 0 then
				drawGoal()
			end
			return
		end
		if os.clock() - lastLook >= LOOK_SECONDS then
			lastLook = os.clock()
			look()
		end
		draw()
	end)
end

return GuideController
