--!strict
-- Placing items in fixed rack slots (D27 K3). Tap an empty slot pad -> choose an unplaced item
-- that fits; tap a placed item -> remove it to the inventory. WiringController routes taps here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("signal"):WaitForChild("Catalog") :: ModuleScript) :: any
local Inventory = require(Shared:WaitForChild("studio"):WaitForChild("Inventory") :: ModuleScript) :: any
local decorList = require(Shared:WaitForChild("config"):WaitForChild("decor") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local MESSAGES: { [string]: string } = {
	NOT_ENOUGH_CASH = "Not enough Cash.",
	SAVE_FOR_FIRST_CLIENT = "Buy the gear for your first client first.",
	PLOT_TAKEN = "Someone just took that plot. Pick another one.",
	LOCKED = "You need more reputation for that.",
	ALREADY_OWNED = "You already own that.",
	NEEDS_PREVIOUS_STUDIO = "Open the previous studio first.",
	STUDIO_LOCKED = "That studio isn't yours yet.",
	SLOT_TAKEN = "That slot is taken.",
	WRONG_SLOT = "That item doesn't fit this slot.",
	ALREADY_PLACED = "That item is already placed.",
	CABLE_LOCKED = "Unlock that cable in the Shop first.",
	EMPTY_SLOT = "Nothing to remove there.",
	BUSY = "Finish the current client first.",
	NOT_SERVABLE = "This studio is missing gear for that client. Check the Shop.",
	GONE = "That client already left.",
	BAD_STATE = "Not now.",
	NOT_READY = "Not everything reaches the speaker yet. Tap Suggest connection.",
}

local SLOT_TITLE: { [string]: string } = {
	source = "Place a mic or instrument",
	rack = "Place a mixer",
	output = "Place a speaker",
	power = "Place a power strip",
	decor = "Place decor",
}

local PlacementController = {}

local catalog: any
local decor: { [string]: any } = {}

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local function kindOf(defId: string): string?
	local d = catalog.devices[defId]
	if d then
		return d.kind
	end
	return if decor[defId] then "decor" else nil
end

local function nameOf(defId: string): string
	local d = catalog.devices[defId]
	if d then
		return d.displayName
	end
	return if decor[defId] then decor[defId].displayName else defId
end

function PlacementController.onSlotTapped(studioId: string, slotId: string, slotKind: string)
	local state = StateController.get()
	if not state then
		return
	end
	local rows = {}
	for _, item in state.items do
		local kind = kindOf(item.defId)
		if item.slot == nil and kind and Inventory.slotKindFor(kind) == slotKind then
			table.insert(rows, {
				text = nameOf(item.defId),
				sub = "In your inventory",
				button = "Place",
				enabled = true,
				onClick = function()
					Panel.close()
					remote("RequestPlace"):FireServer(item.id, studioId, slotId)
				end,
			})
		end
	end
	Panel.open(SLOT_TITLE[slotKind] or "Place", rows)
	if #rows == 0 then
		HudController.showMessage("Nothing in your inventory fits here. Buy it in the Shop.", "info")
	end
end

function PlacementController.onItemTapped(studioId: string, slotId: string, itemId: string)
	local state = StateController.get()
	local defId = itemId
	if state then
		for _, item in state.items do
			if item.id == itemId then
				defId = item.defId
			end
		end
	end
	Panel.open(nameOf(defId), {
		{
			text = "Move to inventory",
			sub = "Its cables in this studio are unplugged",
			button = "Remove",
			enabled = true,
			onClick = function()
				Panel.close()
				remote("RequestUnplace"):FireServer(studioId, slotId)
			end,
		},
	})
end

function PlacementController.init()
	catalog = Catalog.default()
	for _, d in decorList do
		decor[d.id] = d
	end
end

function PlacementController.start()
	remote("ActionResult").OnClientEvent:Connect(function(action, ok, err)
		if ok then
			local done = {
				buy = "Bought!",
				place = "Placed!",
				unplace = "Moved to inventory.",
				accept = "Client is in the studio. Wire it up, then Start session.",
				start = "Session started!",
			}
			HudController.showMessage(done[action] or "Done.", "success")
		elseif typeof(err) == "string" then
			HudController.showMessage(MESSAGES[err] or "Can't do that.", "error")
		end
	end)
end

return PlacementController
