--!strict
-- What lies in the player's inventory (D63), as the shelf shows it: by section, the same things on one pile. Pure. The
-- list of items is the one the server tells the client (EconomyService snapshot).
local Inventory = require("./Inventory")
local decor = require("../config/decor")
local devices = require("../config/devices")
local sections = require("../config/gearSections")
local store = require("../config/store")

export type Item = { id: string, defId: string, spot: Inventory.Spot? }
export type Pile = { defId: string, name: string, section: string, ids: { string } } -- ids: the oldest first

local Stock = {}

local nameOf: { [string]: string } = {}
for _, def in devices do
	nameOf[def.id] = def.displayName
end
for _, def in decor do
	nameOf[def.id] = def.displayName
end

local sectionOf: { [string]: string } = {}
local orderOf: { [string]: number } = {}
for order, section in sections do
	orderOf[section.id] = order
	for _, shelf in store.sections do
		if table.find(section.store, shelf.id) then
			for _, item in shelf.items do
				if item.ref then
					sectionOf[item.ref] = section.id
				end
			end
		end
	end
end

function Stock.nameOf(defId: string): string
	return nameOf[defId] or defId
end

-- The section (config/gearSections) of a device or a piece of decor.
function Stock.sectionOf(defId: string): string
	return sectionOf[defId] or "decor"
end

local function before(a: string, b: string): boolean
	local sa, sb = orderOf[Stock.sectionOf(a)], orderOf[Stock.sectionOf(b)]
	if sa ~= sb then
		return sa < sb
	end
	local na, nb = Stock.nameOf(a), Stock.nameOf(b)
	return if na ~= nb then na < nb else a < b
end

local function older(a: string, b: string): boolean
	local na, nb = Inventory.numberOf(a), Inventory.numberOf(b)
	return if na ~= nb then na < nb else a < b
end

-- Everything that stands nowhere.
function Stock.loose(items: { Item }): { Pile }
	local piles: { [string]: Pile } = {}
	local list: { Pile } = {}
	for _, item in items do
		if item.spot == nil then
			local pile = piles[item.defId]
			if not pile then
				pile = {
					defId = item.defId,
					name = Stock.nameOf(item.defId),
					section = Stock.sectionOf(item.defId),
					ids = {},
				}
				piles[item.defId] = pile
				table.insert(list, pile)
			end
			table.insert(pile.ids, item.id)
		end
	end
	for _, pile in list do
		table.sort(pile.ids, older)
	end
	table.sort(list, function(a, b)
		return before(a.defId, b.defId)
	end)
	return list
end

-- What stands in one studio, each by itself.
function Stock.placedIn(items: { Item }, studioId: string): { Item }
	local list: { Item } = {}
	for _, item in items do
		if item.spot and item.spot.studio == studioId then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a, b)
		return if a.defId ~= b.defId then before(a.defId, b.defId) else older(a.id, b.id)
	end)
	return list
end

return Stock
