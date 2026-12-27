--!strict
-- A piece of gear in the player's hand (D36): putting it anywhere in a studio, moving and turning it. The preview
-- follows shared/studio/Layout, the same rules the server checks. What there is to place is on the shelf of
-- InventoryController.
--
-- WiringController owns the pointer and the close-up view; it passes presses on while an item is being
-- placed, and gives this module what it needs through `setHost`.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any
local Stock = require(Shared:WaitForChild("studio"):WaitForChild("Stock") :: ModuleScript) :: any
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any

local world = script.Parent.Parent:WaitForChild("world")
local GearPreview = require(world:WaitForChild("GearPreview") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local Pointer = require(world:WaitForChild("Pointer") :: ModuleScript) :: any
local Room = require(world:WaitForChild("Room") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local MESSAGES: { [string]: string } = {
	NOT_ENOUGH_CASH = "Not enough Cash.",
	SAVE_FOR_FIRST_CLIENT = "Buy the gear for your first client first.",
	PLOT_TAKEN = "Someone just took that plot. Pick another one.",
	LOCKED = "You need more reputation for that.",
	OTHER_CITY = "That is only sold to players in another city.",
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
	NOTHING_LOOSE = "Everything here is placed already.",
	NO_ROOM = "There is no room left in this studio.",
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
	NOT_READY = "Not everything reaches the speaker yet. Tap Suggest.",
	SILENT = "Nothing is connected yet, nobody would hear them. Tap Suggest.",
	SOLD_OUT = "They are all sold. There will be no more of these.",
	OFFLINE = "The sale did not go through, and you paid nothing. Try again.",
	ONE_PER_VISIT = "They sell one piece per visit.",
	NO_PEDESTAL = "All your pedestals are taken. Take something down first.",
	WRONG_PEDESTAL = "It does not belong there.",
	NOT_OWNED = "That isn't yours.",
	NOT_ENOUGH_EQUITY = "Not enough Brand Equity. You earn it by moving to another city.",
	NOT_READY_TO_MOVE = "Not yet. The board in your lobby says what is missing.",
	TRADE_SAVING = "Your last trade is still being saved. Try again in a moment.",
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

-- StoreController, BandGearController, CityController, RobuxController and AdminController say these themselves, and
-- TradeController everything about trades.
-- What went well, if it cannot be seen anyway.
local DONE: { [string]: string } = {
	sell = "Sold! Its gear is back in your Inventory.",
	questsPaid = "Finished quests you had not claimed were paid out.",
	bonus = "That bonus is yours for good!",
	setUp = "All set up! Tap a piece in the Wire view to move it.",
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
	wasLoose: boolean, -- it comes from the inventory
	waiting: number?, -- asked the server at this time
	hold: Vector2?, -- finger to item centre, in studs
	turning: number?, -- when the held turn key turns next
}

local PlacementController = {}

local player = Players.LocalPlayer
local host: Host
local placing: Placing? = nil
-- How it ended: "placed", "back" (the player thought better of it) or "stopped" (something else took the screen).
local done: { (how: string, itemId: string, defId: string, wasLoose: boolean, spot: any) -> () } = {}

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local nameOf = Stock.nameOf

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

function PlacementController.isPlacing(): boolean
	return placing ~= nil
end

local function showState(p: Placing)
	local label = nameOf(p.defId)
	if p.problem then
		label = SHORT[p.problem] or "Not here"
	elseif p.wasLoose then
		local more = -1 -- without the one in the hand
		for _, item in PlacementController.unplaced() do
			more += if item.defId == p.defId then 1 else 0
		end
		label = if more > 0 then string.format("%s, %d more", label, more) else label
	end
	HudController.setPlacing({ label = label, ok = p.problem == nil })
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

local function finish(how: string)
	local p = placing
	if not p then
		return
	end
	p.preview.remove(how == "placed")
	placing = nil
	HudController.setPlacing(nil)
	host.moved()
	host.setCloseUp(p.closeUpBefore)
	for _, callback in done do
		callback(how, p.itemId, p.defId, p.wasLoose, p.spot)
	end
end

-- Something else takes the screen.
function PlacementController.cancel()
	finish("stopped")
end

-- Starts placing (or moving) an item in its studio, or in the one the player is in. `near`: a spot to begin beside,
-- and the way to face.
function PlacementController.begin(itemId: string, near: any?)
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
		local at = { x = studio.size[1] / 2, z = studio.size[2] / 2, r = 0 }
		if near then
			at = near
		elseif root and root:IsA("BasePart") then
			local p = Room.toRoom(floor, root.Position)
			if p.x > 0 and p.x < studio.size[1] and p.z > 0 and p.z < studio.size[2] then
				at = { x = p.x, z = p.z, r = 0 }
			end
		end
		local others = PlacementController.gearIn(studioId, itemId)
		spot = Layout.nearest(studio, item.defId, { x = at.x, z = at.z, r = at.r }, others)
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
		wasLoose = item.spot == nil,
		waiting = nil,
		hold = nil,
		turning = nil,
	}
	placing = p
	p.closeUpBefore = host.setCloseUp(true)
	showState(p)
	if not HudController.isTeaching() then
		HudController.hint(
			"place",
			if Pointer.isMouse()
				then "Move the mouse, press R to turn, click to place."
				else "Drag it where you want it, then tap Place."
		)
	end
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
		finish("back") -- the room or the item was rebuilt meanwhile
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

-- A piece that stands in the room was tapped, there or on the shelf.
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
			buttonIcon = "move",
			enabled = true,
			onClick = function()
				Panel.close()
				PlacementController.begin(itemId)
			end,
		},
		{
			text = "Put away",
			icon = "gear",
			sub = "Back to your inventory, cables unplugged",
			button = "Remove",
			enabled = true,
			onClick = function()
				Panel.close()
				remote("RequestUnplace"):FireServer(itemId)
			end,
		},
	}, nil, "Inventory")
end

function PlacementController.onDone(callback: (
	how: string,
	itemId: string,
	defId: string,
	wasLoose: boolean,
	spot: any
) -> ())
	table.insert(done, callback)
end

function PlacementController.setHost(value: Host)
	host = value
end

function PlacementController.start()
	HudController.onPlacer(function(action: string)
		if not placing then
			return
		elseif action == "Place" then
			PlacementController.confirm()
		elseif action == "Cancel" then
			finish("back")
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
			finish("back")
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
				finish("placed")
			else
				placing.waiting = nil
			end
		end
		if ok then
			if DONE[action] then
				HudController.showMessage(DONE[action], "success")
			end
		elseif typeof(err) == "string" and action ~= "trade" then
			local name = if typeof(defId) == "string" then nameOf(defId) else "gear"
			local text = OTHER[action .. "_" .. err] or MESSAGES[err] or "Can't do that."
			HudController.showMessage((string.gsub(text, "%%s", name)), "error")
		end
	end)
end

return PlacementController
