--!strict
-- Owned items and where they sit (D27 K3: fixed rack slots per studio). Plain tables with string
-- keys only, so the whole inventory saves as-is. One item sits in at most one slot, and one slot
-- holds at most one item.
local Types = require("../types")

export type Item = { defId: string, slot: string? } -- slot = "studioId/slotId" while placed

export type Inventory = {
	items: { [string]: Item }, -- instance id ("i1", "i2", ...) -> item
	slots: { [string]: string }, -- "studioId/slotId" -> instance id
	nextId: number,
}

export type PlaceError = "NOT_OWNED" | "ALREADY_PLACED" | "SLOT_TAKEN" | "WRONG_SLOT" | "UNKNOWN_SLOT"

local Inventory = {}

-- Which slot kind a device or decor kind goes into.
local SLOT_FOR_KIND: { [string]: Types.SlotKind } = {
	source = "source",
	processor = "rack",
	mixer = "rack",
	output = "output",
	power = "power",
	decor = "decor",
}

function Inventory.slotKindFor(itemKind: string): Types.SlotKind?
	return SLOT_FOR_KIND[itemKind]
end

function Inventory.slotKey(studioId: string, slotId: string): string
	return studioId .. "/" .. slotId
end

function Inventory.new(): Inventory
	return { items = {}, slots = {}, nextId = 1 }
end

function Inventory.add(inv: Inventory, defId: string): string
	local id = "i" .. inv.nextId
	inv.nextId += 1
	inv.items[id] = { defId = defId, slot = nil }
	return id
end

function Inventory.count(inv: Inventory, defId: string): number
	local n = 0
	for _, item in inv.items do
		if item.defId == defId then
			n += 1
		end
	end
	return n
end

-- Place an owned, unplaced item into a slot of the right kind.
-- `slotKind` comes from the studio config, `itemKind` from the device or decor catalog.
function Inventory.place(
	inv: Inventory,
	itemId: string,
	studioId: string,
	slotId: string,
	slotKind: Types.SlotKind?,
	itemKind: string
): (boolean, PlaceError?)
	local item = inv.items[itemId]
	if not item then
		return false, "NOT_OWNED"
	end
	if slotKind == nil then
		return false, "UNKNOWN_SLOT"
	end
	if item.slot then
		return false, "ALREADY_PLACED"
	end
	local key = Inventory.slotKey(studioId, slotId)
	if inv.slots[key] then
		return false, "SLOT_TAKEN"
	end
	if SLOT_FOR_KIND[itemKind] ~= slotKind then
		return false, "WRONG_SLOT"
	end
	inv.slots[key] = itemId
	item.slot = key
	return true, nil
end

-- Take the item out of a slot (it stays owned). Returns its instance id.
function Inventory.unplace(inv: Inventory, studioId: string, slotId: string): string?
	local key = Inventory.slotKey(studioId, slotId)
	local itemId = inv.slots[key]
	if not itemId then
		return nil
	end
	inv.slots[key] = nil
	local item = inv.items[itemId]
	if item then
		item.slot = nil
	end
	return itemId
end

export type Placed = { slotId: string, itemId: string, defId: string }

-- Items placed in one studio, sorted by slot id (stable order for graphs and UI).
function Inventory.placedIn(inv: Inventory, studioId: string): { Placed }
	local prefix = studioId .. "/"
	local list: { Placed } = {}
	for key, itemId in inv.slots do
		if string.sub(key, 1, #prefix) == prefix then
			local item = inv.items[itemId]
			if item then
				table.insert(
					list,
					{ slotId = string.sub(key, #prefix + 1), itemId = itemId, defId = item.defId }
				)
			end
		end
	end
	table.sort(list, function(a, b)
		return a.slotId < b.slotId
	end)
	return list
end

-- Repairs a loaded inventory so items and slots agree: dangling slot entries are dropped and an
-- item points at a slot only if that slot points back at it. Returns the number of fixes.
function Inventory.repair(inv: Inventory): number
	local fixes = 0
	for key, itemId in inv.slots do
		local item = inv.items[itemId]
		if not item or item.slot ~= key then
			inv.slots[key] = nil
			fixes += 1
		end
	end
	for _, item in inv.items do
		if item.slot and inv.slots[item.slot] == nil then
			item.slot = nil
			fixes += 1
		end
	end
	return fixes
end

return Inventory
