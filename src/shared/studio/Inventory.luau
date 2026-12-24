--!strict
-- Owned items and where they stand (D36: anywhere in a studio, see Layout). Plain tables with string
-- keys only, so the whole inventory saves as-is. The rules of the room are checked by Actions.
export type Spot = { studio: string, x: number, z: number, r: number }

export type Item = { defId: string, spot: Spot? } -- no spot = in the player's gear, not placed

export type Inventory = {
	items: { [string]: Item }, -- instance id ("i1", "i2", ...) -> item
	nextId: number,
}

local Inventory = {}

function Inventory.new(): Inventory
	return { items = {}, nextId = 1 }
end

function Inventory.add(inv: Inventory, defId: string): string
	local id = "i" .. inv.nextId
	inv.nextId += 1
	inv.items[id] = { defId = defId, spot = nil }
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

export type Placed = { itemId: string, defId: string, spot: Spot }

-- Items are numbered in the order they were bought.
function Inventory.numberOf(itemId: string): number
	return tonumber(string.match(itemId, "%d+")) or 0
end

-- Items placed in one studio, oldest first (stable order for graphs and UI).
function Inventory.placedIn(inv: Inventory, studioId: string): { Placed }
	local list: { Placed } = {}
	for itemId, item in inv.items do
		local spot = item.spot
		if spot and spot.studio == studioId then
			table.insert(list, { itemId = itemId, defId = item.defId, spot = spot })
		end
	end
	table.sort(list, function(a, b)
		local na, nb = Inventory.numberOf(a.itemId), Inventory.numberOf(b.itemId)
		if na ~= nb then
			return na < nb
		end
		return a.itemId < b.itemId
	end)
	return list
end

return Inventory
