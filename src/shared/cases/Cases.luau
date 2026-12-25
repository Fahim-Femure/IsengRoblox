--!strict
-- The Encore cases (config/cases, D56): what a player has out of them, what is still in one and how likely it is, and
-- what stands on their Encore Stage. Pure; `chance` is a number from 0 to 1 the caller drew.
local config = require("../config/cases")

-- owned: by item; stage: the item on each place (config/cases slots); opened: how many cases in all.
export type State = { owned: { [string]: boolean }, stage: { [string]: string }, opened: number }
export type Odd = { item: config.Item, percent: number }

local Cases = {}

local items: { [string]: config.Item } = {}
for _, item in config.items do
	items[item.id] = item
end
local ratings: { [string]: config.Rating } = {}
for _, rating in config.ratings do
	ratings[rating.id] = rating
end

function Cases.new(): State
	return { owned = {}, stage = {}, opened = 0 }
end

function Cases.item(itemId: string): config.Item?
	return items[itemId]
end

function Cases.rating(ratingId: string): config.Rating
	return ratings[ratingId]
end

function Cases.get(caseId: string): config.Case?
	for _, case in config.cases do
		if case.id == caseId then
			return case
		end
	end
	return nil
end

-- What this player can still get out of a case, and how likely each is, in percent (together 100). Nobody gets
-- anything twice, so what is left shares the chances of what is gone. Empty: they have all of it.
function Cases.odds(owned: { [string]: boolean }, case: config.Case): { Odd }
	local left: { Odd }, sum = {}, 0
	for _, itemId in { case.legend, case.mythic } do
		if not owned[itemId] then
			local percent = ratings[items[itemId].rating].chance
			table.insert(left, { item = items[itemId], percent = percent })
			sum += percent
		end
	end
	for _, odd in left do
		odd.percent = odd.percent / sum * 100
	end
	return left
end

local function draw(owned: { [string]: boolean }, case: config.Case, chance: number): string?
	local odds = Cases.odds(owned, case)
	local at = chance * 100
	for i, odd in odds do
		at -= odd.percent
		if at < 0 or i == #odds then
			return odd.item.id
		end
	end
	return nil
end

-- The place for an item: the one asked for, else a free one, else nil.
local function placeFor(state: State, item: config.Item, wish: string?): string?
	for _, slot in config.slots do
		if slot.rating == item.rating and (if wish then slot.id == wish else state.stage[slot.id] == nil) then
			return slot.id
		end
	end
	return nil
end

-- Opens a case: the item is the player's, and goes on the stage if there is room. A case that is bought although it
-- is empty (it cannot be from inside the game) gives something out of the next one. Nil if they have everything.
function Cases.open(state: State, caseId: string, chance: number): string?
	local first = Cases.get(caseId)
	if not first then
		return nil
	end
	local itemId = draw(state.owned, first, chance)
	for _, case in config.cases do
		itemId = itemId or draw(state.owned, case, chance)
	end
	if itemId then
		state.owned[itemId] = true
		state.opened += 1
		local slot = placeFor(state, items[itemId], nil)
		if slot then
			state.stage[slot] = itemId
		end
	end
	return itemId
end

-- The place an item stands on, nil if it does not.
function Cases.placeOf(state: State, itemId: string): string?
	for _, slot in config.slots do
		if state.stage[slot.id] == itemId then
			return slot.id
		end
	end
	return nil
end

-- Puts an item on the stage, or takes it off (`on` false). If every place for its rating is taken, it takes the
-- first one over. False if there is nothing to do.
function Cases.show(state: State, itemId: string, on: boolean): boolean
	local item = items[itemId]
	local now = Cases.placeOf(state, itemId)
	if not item or not state.owned[itemId] or (now ~= nil) == on then
		return false
	elseif now then
		state.stage[now] = nil
		return true
	end
	local slot = placeFor(state, item, nil)
	for _, one in config.slots do
		slot = slot or (if one.rating == item.rating then one.id else nil)
	end
	state.stage[slot :: string] = itemId
	return true
end

-- What an instrument is good for, in a few words.
function Cases.gain(itemId: string): string
	return string.format("+%d%% Reputation", math.round(ratings[items[itemId].rating].reputation * 100))
end

-- The share of reputation that everything they own brings on top, on the stage or not.
function Cases.reputation(owned: { [string]: boolean }): number
	local sum = 0
	for itemId, has in owned do
		local item = items[itemId]
		if has and item then
			sum += ratings[item.rating].reputation
		end
	end
	return sum
end

function Cases.hasAny(state: State): boolean
	return next(state.owned) ~= nil
end

-- A save, without what cannot be right.
function Cases.restore(raw: any): State
	local state = Cases.new()
	if typeof(raw) ~= "table" then
		return state
	end
	for itemId in items do
		if typeof(raw.owned) == "table" and raw.owned[itemId] == true then
			state.owned[itemId] = true
		end
	end
	for _, slot in config.slots do
		local itemId = if typeof(raw.stage) == "table" then raw.stage[slot.id] else nil
		local item = if typeof(itemId) == "string" then items[itemId] else nil
		if
			item
			and state.owned[item.id]
			and item.rating == slot.rating
			and not Cases.placeOf(state, item.id)
		then
			state.stage[slot.id] = item.id
		end
	end
	local opened = raw.opened
	if typeof(opened) == "number" and opened >= 0 and opened < 1e9 then -- false for NaN
		state.opened = math.floor(opened)
	end
	return state
end

return Cases
