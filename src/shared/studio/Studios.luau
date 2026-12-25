--!strict
-- A player may have any number of studios of every kind (D54). Each has an id of its own: the first of a kind is
-- called like the kind ("garage_booth"), the next ones carry a number ("garage_booth_2"). `def` gives the kind's
-- data (config/studios) for such an id, with the name this one goes by.
local Economy = require("../economy/Economy")
local Types = require("../types")
local kinds = require("../config/studios")

local Studios = {}

local MOST = 500 -- of one kind; far more than fit on a plot

Studios.types = kinds

local typeById: { [string]: Types.StudioDef } = {}
for _, def in kinds do
	typeById[def.id] = def
end

local known: { [string]: Types.StudioDef } = {}

-- The kind a studio is of, and which one of that kind it is.
function Studios.split(studioId: string): (string, number)
	local typeId, number = string.match(studioId, "^(.-)_(%d+)$")
	if typeId and typeById[typeId] then
		return typeId, tonumber(number) :: number
	end
	return studioId, 1
end

function Studios.typeOf(studioId: string): string
	return (Studios.split(studioId))
end

function Studios.type(typeId: string): Types.StudioDef?
	return typeById[typeId]
end

-- Everything about one studio. `id` is its own, `typeId` its kind's. Nil for what is no studio.
function Studios.def(studioId: string): Types.StudioDef?
	local typeId, number = Studios.split(studioId)
	local def = typeById[typeId]
	if not def or number < 1 or number > MOST then
		return nil
	end
	local mine = known[studioId]
	if not mine then
		mine = table.clone(def)
		mine.id = studioId
		mine.typeId = typeId
		if number > 1 then
			mine.displayName = def.displayName .. " " .. number
			mine.short = def.short .. " " .. number
		end
		known[studioId] = mine
	end
	return mine
end

-- How many of a kind are among these ids (the keys of `owned`).
function Studios.count(owned: { [string]: any }, typeId: string): number
	local n = 0
	for studioId in owned do
		n += if Studios.typeOf(studioId) == typeId then 1 else 0
	end
	return n
end

-- The id the next studio of this kind gets.
function Studios.nextId(owned: { [string]: any }, typeId: string): string
	if not owned[typeId] then
		return typeId
	end
	local n = 2
	while owned[typeId .. "_" .. n] do
		n += 1
	end
	return typeId .. "_" .. n
end

-- What the next one of a kind costs when there are `owned` already.
function Studios.price(typeId: string, owned: number): number
	local def = typeById[typeId]
	if not def then
		return math.huge
	elseif owned <= 0 then
		return def.price
	end
	return Economy.itemCost(def.again, def.growth, owned - 1)
end

-- Ids in the order they are listed everywhere: small rooms first, then the older one.
function Studios.sorted(ids: { string }): { string }
	local result = {}
	for _, id in ids do
		if Studios.def(id) then
			table.insert(result, id)
		end
	end
	table.sort(result, function(a, b)
		local ta, na = Studios.split(a)
		local tb, nb = Studios.split(b)
		local sa, sb = typeById[ta].stage, typeById[tb].stage
		if sa ~= sb then
			return sa < sb
		end
		return na < nb
	end)
	return result
end

-- The studios of a save the player has, in that order.
function Studios.owned(studios: { [string]: any }): { Types.StudioDef }
	local ids = {}
	for id, saved in studios do
		if saved.unlocked then
			table.insert(ids, id)
		end
	end
	local result = {}
	for _, id in Studios.sorted(ids) do
		table.insert(result, Studios.def(id) :: Types.StudioDef)
	end
	return result
end

-- How far somebody with these studios is: the stage of the largest, and at least 2 with two of them.
function Studios.stage(studios: { [string]: any }): number
	local list = Studios.owned(studios)
	local stage = math.min(#list, 2)
	for _, def in list do
		stage = math.max(stage, def.stage)
	end
	return stage
end

return Studios
