--!strict
-- The player's gear (D36): the list of what is not placed yet, and putting items anywhere in a studio,
-- moving and turning them. The preview follows shared/studio/Layout, the same rules the server checks.
--
-- WiringController owns the pointer and the close-up view; it passes presses on while an item is being
-- placed, and gives this module what it needs through `setHost`.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("signal"):WaitForChild("Catalog") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local decorList = require(Shared:WaitForChild("config"):WaitForChild("decor") :: ModuleScript) :: any

local world = script.Parent.Parent:WaitForChild("world")
local GearPreview = require(world:WaitForChild("GearPreview") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local Room = require(world:WaitForChild("Room") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local MESSAGES: { [string]: string } = {
	NOT_ENOUGH_CASH = "Not enough Cash.",
	SAVE_FOR_FIRST_CLIENT = "Buy the gear for your first client first.",
	PLOT_TAKEN = "Someone just took that plot. Pick another one.",
	LOCKED = "You need more reputation for that.",
	ALREADY_OWNED = "You already own that.",
	LAST_STUDIO = "You need at least one studio.",
	FULL = "You have as many of those as there can be.",
	OFF_PLOT = "That is not your land.",
	KEEP_FREE = "The yard, the lobby and the Green Room stay free.",
	TOO_CLOSE = "Leave a little room between two studios.",
	DOOR_BLOCKED = "Leave some room in front of every door.",
	NO_WAY = "Your clients could not reach every door any more.",
	STUDIO_LOCKED = "That studio isn't yours yet.",
	OUT_OF_ROOM = "That is outside the room.",
	BLOCKS_DOOR = "Keep the doorway free.",
	OVERLAP = "Something else stands there.",
	IN_WALL = "The control room wall is in the way.",
	TOP_LEVEL = "Nobody is better at it already.",
	NEEDS_BIGGER_STUDIO = "Build a bigger studio first.",
	NOT_PLACED = "That item isn't placed.",
	CABLE_LOCKED = "Buy that cable in the Music Store first.",
	NOT_IN_STORE = "Go to the Music Store to buy that.",
	BUSY = "Finish the current client first.",
	KEPT = "That studio is kept for a special band.",
	NOT_SERVABLE = "This studio is missing gear for that client. Try the Music Store.",
	NO_INPUT = "No free input here takes the %s. Try another mixer.",
	NO_SPEAKER = "This studio needs a speaker for its mixer.",
	NO_SOCKET = "No free power socket for the %s. Add a power strip.",
	NEEDS_LOBBY = "Build a second studio first. The lobby comes with it.",
	NOT_DONE = "That quest is not finished yet.",
	NEEDS_BAND_ROOM = "Build the Band Room first. Studio styles come with it.",
	SAME_STYLE = "That is this studio's style already.",
	GONE = "That client already left.",
	BAD_STATE = "Not now.",
	NOT_HERE = "Your client is still walking in.",
	NOT_READY = "Not everything reaches the speaker yet. Tap Suggest connection.",
	SOLD_OUT = "They are all sold. There will be no more of these.",
	OFFLINE = "The sale did not go through, and you paid nothing. Try again.",
	ONE_PER_VISIT = "They sell one piece per visit.",
	NO_PEDESTAL = "All your pedestals are taken. Take something down first.",
	WRONG_PEDESTAL = "It does not belong there.",
	NOT_OWNED = "That isn't yours.",
	NOT_ENOUGH_EQUITY = "Not enough Brand Equity. You earn it by moving to another city.",
	NOT_READY_TO_MOVE = "Not yet. The board in your lobby says what is missing.",
}
-- The same code can mean something else for another action.
local OTHER: { [string]: string } = {
	bandGear_GONE = "That offer is over.",
	relocate_BUSY = "Wait until the client in it has left.",
	sell_BUSY = "Wait until the client in it has left.",
	bonus_TOP_LEVEL = "You have all of that bonus.",
	move_UNKNOWN_ITEM = "You can't move there now.",
	admin_NO_PLOT = "Choose a plot first.",
	admin_BUSY = "Somebody is here already, or the line is full.",
	admin_NOTHING = "There is nothing to do.",
	admin_UNKNOWN_ITEM = "That does not work here.",
}

-- StoreController, BandGearController, CityController, RobuxController and AdminController say these themselves.
local QUIET: { [string]: boolean } = {
	buy = true,
	travel = true,
	bandGear = true,
	move = true,
	robux = true,
	boostOver = true,
	admin = true,
}

-- Next to the buttons while placing.
local SHORT: { [string]: string } = {
	OUT_OF_ROOM = "Outside",
	BLOCKS_DOOR = "In the doorway",
	OVERLAP = "No room here",
	IN_WALL = "In the wall",
}

local TURN_DELAY, TURN_EVERY = 0.35, 0.07 -- seconds: holding the turn key keeps turning
local GRAB = 1.6 -- studs around an item where a finger still picks it up
local ANSWER_SECONDS = 3 -- for the server to answer
local GEAR_TITLE = "Your gear"

export type Host = {
	studio: () -> string, -- the studio the player is in, or was in last
	floor: (studioId: string) -> BasePart?,
	itemModel: (studioId: string, itemId: string) -> Model?,
	setCloseUp: (on: boolean) -> boolean, -- returns whether it was on
	moved: () -> (), -- an item with cables moved
}

type Placing = {
	itemId: string,
	defId: string,
	studioId: string,
	studio: any,
	floor: BasePart,
	spot: any,
	problem: string?, -- Layout error, nil = fits
	preview: any,
	closeUpBefore: boolean,
	fromList: boolean,
	waiting: number?, -- asked the server at this time
	hold: Vector2?, -- finger to item centre, in studs
	turning: number?, -- when the held turn key turns next
}

local PlacementController = {}

local player = Players.LocalPlayer
local catalog: any
local decor: { [string]: any } = {}
local host: Host
local placing: Placing? = nil
local setUp: (() -> ())? = nil -- places the first gear for the player, while that is on offer

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local function nameOf(defId: string): string
	local d = catalog.devices[defId] or decor[defId]
	return if d then d.displayName else defId
end

local function itemById(itemId: string): any?
	local state = StateController.get()
	for _, item in if state then state.items else {} do
		if item.id == itemId then
			return item
		end
	end
	return nil
end

-- Everything that stands in a studio, as Layout wants it. An item being moved counts where it is shown.
function PlacementController.gearIn(studioId: string, exceptId: string?): { any }
	local list = {}
	local state = StateController.get()
	local current = placing
	for _, item in if state then state.items else {} do
		if item.id ~= exceptId and item.spot and item.spot.studio == studioId then
			local spot = if current and current.itemId == item.id then current.spot else item.spot
			table.insert(list, { defId = item.defId, spot = spot })
		end
	end
	return list
end

function PlacementController.unplaced(): { any }
	local list = {}
	local state = StateController.get()
	for _, item in if state then state.items else {} do
		if item.spot == nil then
			table.insert(list, item)
		end
	end
	return list
end

-- Placing ------------------------------------------------------------------------

function PlacementController.isListOpen(): boolean
	return Panel.isOpen(GEAR_TITLE)
end

function PlacementController.isPlacing(): boolean
	return placing ~= nil
end

local function showState(p: Placing)
	HudController.setPlacing({
		label = if p.problem then SHORT[p.problem] or "Not here" else nameOf(p.defId),
		ok = p.problem == nil,
	})
end

local function setSpot(p: Placing, wish: any)
	local spot = Layout.fit(p.studio, p.defId, wish)
	if spot.x == p.spot.x and spot.z == p.spot.z and spot.r == p.spot.r then
		return
	end
	p.spot = spot
	local others = PlacementController.gearIn(p.studioId, p.itemId)
	local _, problem = Layout.check(p.studio, p.defId, spot, others)
	p.problem = problem
	p.preview.setSpot(spot, problem == nil)
	showState(p)
end

local function finish(placed: boolean)
	local p = placing
	if not p then
		return
	end
	p.preview.remove(placed)
	placing = nil
	HudController.setPlacing(nil)
	host.moved()
	if placed and p.fromList and #PlacementController.unplaced() > 0 then
		PlacementController.openList(p.closeUpBefore) -- on to the next piece
	else
		host.setCloseUp(p.closeUpBefore)
	end
end

function PlacementController.cancel()
	finish(false)
end

-- Starts placing (or moving) an item in its studio, or in the one the player is in. `closeUpBefore`:
-- the view to go back to, if this follows on from placing something else.
local function begin(itemId: string, fromList: boolean, closeUpBefore: boolean?)
	local item = itemById(itemId)
	if placing or not item then
		return
	end
	local studioId = if item.spot then item.spot.studio else host.studio()
	local floor, studio = host.floor(studioId), Studios.def(studioId)
	if not (floor and studio) then
		HudController.showMessage("Go to your studio first.", "info")
		return
	end
	local spot = item.spot
	if not spot then
		-- Start where the player stands, or in the middle of the room.
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local at = { x = studio.size[1] / 2, z = studio.size[2] / 2 }
		if root and root:IsA("BasePart") then
			local p = Room.toRoom(floor, root.Position)
			if p.x > 0 and p.x < studio.size[1] and p.z > 0 and p.z < studio.size[2] then
				at = p
			end
		end
		local others = PlacementController.gearIn(studioId, itemId)
		spot = Layout.nearest(studio, item.defId, { x = at.x, z = at.z, r = 0 }, others)
		if not spot then
			HudController.showMessage("There is no room left in the " .. studio.displayName .. ".", "error")
			return
		end
	end
	local start = { x = spot.x, z = spot.z, r = spot.r }
	local standing = if item.spot then host.itemModel(studioId, itemId) else nil
	local p: Placing = {
		itemId = itemId,
		defId = item.defId,
		studioId = studioId,
		studio = studio,
		floor = floor,
		spot = start,
		problem = nil,
		preview = GearPreview.new(floor, item.defId, start, standing),
		closeUpBefore = false,
		fromList = fromList,
		waiting = nil,
		hold = nil,
		turning = nil,
	}
	placing = p
	local before = host.setCloseUp(true)
	p.closeUpBefore = if closeUpBefore ~= nil then closeUpBefore else before
	showState(p)
	HudController.showMessage(
		if UserInputService.TouchEnabled
			then "Drag it where you want it, then tap Place."
			else "Move the mouse, press R to turn, click to place.",
		"info"
	)
end

-- The pointer is over what this ray hits.
function PlacementController.point(ray: Ray)
	local p = placing
	local at = p and Room.under(p.floor, ray)
	if p and at and not p.waiting then
		local hold = p.hold or Vector2.zero
		setSpot(p, { x = at.x + hold.X, z = at.z + hold.Y, r = p.spot.r })
	end
end

-- A finger comes down: true if it picks the item up, which `point` then moves with it.
function PlacementController.grab(ray: Ray): boolean
	local p = placing
	local at = p and Room.under(p.floor, ray)
	if not (p and at) then
		return false
	end
	local half, front, back = Layout.footprint(p.defId)
	local dx, dz = p.spot.x - at.x, p.spot.z - at.z
	if math.sqrt(dx * dx + dz * dz) > math.max(half, front, back) + GRAB then
		return false
	end
	p.hold = Vector2.new(dx, dz)
	return true
end

function PlacementController.release()
	if placing then
		placing.hold = nil
	end
end

function PlacementController.confirm()
	local p = placing
	if not p or p.waiting then
		return
	end
	if p.problem then
		HudController.showMessage(MESSAGES[p.problem] or "Can't place it there.", "error")
		return
	end
	p.waiting = os.clock()
	p.turning = nil
	remote("RequestPlace"):FireServer(p.itemId, p.studioId, p.spot.x, p.spot.z, p.spot.r)
end

local function turnOnce(p: Placing)
	if not p.waiting then
		setSpot(p, { x = p.spot.x, z = p.spot.z, r = p.spot.r + Layout.TURN })
	end
end

local function holdTurn(on: boolean)
	local p = placing
	if not p then
		return
	end
	if on then
		turnOnce(p)
		p.turning = os.clock() + TURN_DELAY
	else
		p.turning = nil
	end
end

local function step(dt: number)
	local p = placing
	if not p then
		return
	end
	if not p.floor:IsDescendantOf(Workspace) or not p.preview.alive() then
		finish(false) -- the room or the item was rebuilt meanwhile
		return
	end
	local now = os.clock()
	if p.waiting and now - p.waiting > ANSWER_SECONDS then
		p.waiting = nil
	end
	if p.turning and now >= p.turning then
		p.turning = now + TURN_EVERY
		turnOnce(p)
	end
	if p.preview.update(dt) then
		host.moved()
	end
end

-- Lists --------------------------------------------------------------------------

-- What the player owns: first what is not placed yet, one row per kind, then what stands in the studio
-- the player is in, to move it without having to hit it on a small screen.
function PlacementController.openList(closeUpBefore: boolean?)
	local first: { [string]: string } = {}
	local count: { [string]: number } = {}
	local order = {}
	for _, item in PlacementController.unplaced() do
		if not first[item.defId] then
			first[item.defId] = item.id
			table.insert(order, item.defId)
		end
		count[item.defId] = (count[item.defId] or 0) + 1
	end
	table.sort(order, function(a, b)
		return nameOf(a) < nameOf(b)
	end)
	local rows = {}
	local placeAll = setUp
	if placeAll and #order > 0 then
		table.insert(rows, {
			text = "Set up everything",
			sub = "You can move it later",
			button = "Set up",
			mark = "PanelSetUp",
			enabled = true,
			onClick = function()
				Panel.close()
				if closeUpBefore ~= nil then
					host.setCloseUp(closeUpBefore)
				end
				placeAll()
			end,
		})
	end
	for _, defId in order do
		table.insert(rows, {
			text = nameOf(defId) .. (if count[defId] > 1 then " ×" .. count[defId] else ""),
			sub = "Not placed yet",
			model = UiModels.device(defId),
			button = "Place",
			enabled = true,
			onClick = function()
				Panel.close()
				begin(first[defId], true, closeUpBefore)
			end,
		})
	end
	local state = StateController.get()
	local here = host.studio()
	local placed = {}
	for _, item in if state then state.items else {} do
		if item.spot and item.spot.studio == here then
			table.insert(placed, item)
		end
	end
	table.sort(placed, function(a, b)
		local na, nb = nameOf(a.defId), nameOf(b.defId)
		return if na ~= nb then na < nb else a.id < b.id
	end)
	for _, item in placed do
		table.insert(rows, {
			text = nameOf(item.defId),
			sub = "In the " .. Studios.def(here).displayName,
			model = UiModels.device(item.defId),
			button = "Move",
			enabled = true,
			onClick = function()
				Panel.close()
				begin(item.id, false, closeUpBefore)
			end,
		})
	end
	Panel.open(GEAR_TITLE, rows, function()
		if closeUpBefore ~= nil then
			host.setCloseUp(closeUpBefore)
		end
	end)
	if #rows == 0 then
		HudController.showMessage("You have no gear yet. Buy some in the Music Store.", "info")
	end
end

function PlacementController.onItemTapped(itemId: string)
	local item = itemById(itemId)
	if not item then
		return
	end
	Panel.open(nameOf(item.defId), {
		{
			text = "Move or turn",
			sub = "Its cables stay plugged in",
			model = UiModels.device(item.defId),
			button = "Move",
			enabled = true,
			onClick = function()
				Panel.close()
				begin(itemId, false)
			end,
		},
		{
			text = "Put away",
			sub = "Back to your gear, cables unplugged",
			button = "Remove",
			enabled = true,
			onClick = function()
				Panel.close()
				remote("RequestUnplace"):FireServer(itemId)
			end,
		},
	})
end

-- `fn`: asks for the first gear to be placed; nil once that is no longer possible.
function PlacementController.offerSetUp(fn: (() -> ())?)
	setUp = fn
end

function PlacementController.setHost(value: Host)
	host = value
end

function PlacementController.init()
	catalog = Catalog.default()
	for _, d in decorList do
		decor[d.id] = d
	end
end

function PlacementController.start()
	HudController.onGear(function()
		if not placing then
			PlacementController.openList()
		end
	end)
	HudController.onPlacer(function(action: string)
		if not placing then
			return
		elseif action == "Place" then
			PlacementController.confirm()
		elseif action == "Cancel" then
			PlacementController.cancel()
		elseif action == "TurnStart" then
			holdTurn(true)
		elseif action == "TurnStop" then
			holdTurn(false)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not placing then
			return
		end
		if input.KeyCode == Enum.KeyCode.R then
			holdTurn(true)
		elseif input.KeyCode == Enum.KeyCode.X then
			PlacementController.cancel()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.R then
			holdTurn(false)
		end
	end)
	StateController.onChanged(function()
		HudController.setGearCount(#PlacementController.unplaced())
	end)
	RunService.RenderStepped:Connect(step)

	remote("ActionResult").OnClientEvent:Connect(function(action, ok, err, defId)
		if action == "place" and placing then
			if ok then
				finish(true)
			else
				placing.waiting = nil
			end
		end
		if ok and action == "setUp" and Panel.isOpen(GEAR_TITLE) then
			Panel.close() -- it was asked for from the banner; the list still offers what is placed now
		end
		if ok and QUIET[action] then
			return
		elseif ok then
			local done = {
				build = "Your new studio is going up! Walk in and place your gear.",
				relocate = "Moved, with everything in it.",
				sell = "Sold! Its gear is back in your Gear.",
				hire = "Welcome to the team!",
				train = "Your staff got faster!",
				duty = "Got it.",
				quest = "Quest reward claimed!",
				style = "Your studio has a new style!",
				questsPaid = "Finished quests you had not claimed were paid out.",
				place = "Placed!",
				unplace = "Back in your gear.",
				display = "Your pedestals are up to date.",
				bonus = "That bonus is yours for good!",
				setUp = "All set up! Tap Gear any time to move things.",
				accept = "Your client is walking in. Check the cables, then Start session.",
				start = "Session started!",
			}
			HudController.showMessage(done[action] or "Done.", "success")
		elseif typeof(err) == "string" then
			local name = if typeof(defId) == "string" then nameOf(defId) else "gear"
			local text = OTHER[action .. "_" .. err] or MESSAGES[err] or "Can't do that."
			HudController.showMessage((string.gsub(text, "%%s", name)), "error")
		end
	end)
end

return PlacementController
