--!strict
-- What a studio still needs before it can take the clients it is meant for (audit B3): the cheapest list of gear from the
-- Music Store that does it, next to what stands there already. The goal on the HUD, the list of clients, the store
-- and the admin tools all ask here, so they cannot disagree. Pure.
local Catalog = require("../signal/Catalog")
local Fit = require("../clients/Fit")
local Studios = require("./Studios")
local Types = require("../types")
local archetypeList = require("../config/archetypes")
local shop = require("../config/shop")

-- A studio that nobody can play in yet, and what it takes to change that. All lists hold device ids, one for each piece.
export type Goal = {
	studioId: string,
	name: string, -- of the studio
	client: string, -- who it is for
	pay: number, -- clients pay this many times as much there
	total: number, -- pieces it takes in all
	done: number, -- of them there already
	missing: { string }, -- the rest
	buy: { string }, -- of the rest: not even in the inventory
	loose: { string }, -- what the inventory has for it
}
type State = {
	studios: { string },
	items: { { defId: string, spot: { studio: string }? } },
	reputation: number,
}

local MOST_AMPS, MOST_STRIPS = 3, 4 -- in one room
local MOST_NAMES = 3 -- in a sentence

local Needs = {}

local catalog = Catalog.default()
local recipes: { [string]: { string } } = {}
local costs: { [string]: number } = {} -- of the first copy, by device
for _, entry in shop do
	costs[entry.refId] = entry.baseCost
end

-- The devices of a kind, the cheapest first.
local function kinds(kind: string): { string }
	local list = {}
	for defId, def in catalog.devices do
		if def.kind == kind and costs[defId] then
			table.insert(list, defId)
		end
	end
	table.sort(list, function(a, b)
		return if costs[a] ~= costs[b] then costs[a] < costs[b] else a < b
	end)
	return list
end

-- The cheapest list of gear that is fit for this client: what they play, a mixer, a speaker, and as few amps and power
-- strips as it takes. Nil if there is none.
function Needs.recipe(archetype: Types.Archetype): { string }?
	if recipes[archetype.id] then
		return recipes[archetype.id]
	end
	local speaker, amp = kinds("output")[1], kinds("processor")[1]
	local tries: { { cost: number, list: { string } } } = {}
	for _, mixer in kinds("mixer") do
		for _, strip in kinds("power") do
			for amps = 0, MOST_AMPS do
				for count = 1, MOST_STRIPS do
					local list, cost = {}, 0
					for _, item in archetype.items do
						table.insert(list, item.defId)
					end
					for _ = 1, amps do
						table.insert(list, amp)
					end
					table.insert(list, mixer)
					table.insert(list, speaker)
					for _ = 1, count do
						table.insert(list, strip)
					end
					for _, defId in list do
						cost += costs[defId] or 0
					end
					table.insert(tries, { cost = cost, list = list })
				end
			end
		end
	end
	table.sort(tries, function(a, b)
		return if a.cost ~= b.cost then a.cost < b.cost else #a.list < #b.list
	end)
	for _, try in tries do
		if Fit.check(try.list, archetype) == "OK" then
			recipes[archetype.id] = try.list
			return try.list
		end
	end
	return nil
end

local function joined(a: { string }, b: { string }, leaveOut: number?): { string }
	local list = table.clone(a)
	for i, defId in b do
		if i ~= leaveOut then
			table.insert(list, defId)
		end
	end
	return list
end

-- What has to be added to `placed` before this client can play there: nothing, or a part of the recipe. Something
-- better that does the same counts too. Nil if no gear would do.
function Needs.missing(placed: { string }, archetype: Types.Archetype): { string }?
	if Fit.check(placed, archetype) == "OK" then
		return {}
	end
	local recipe = Needs.recipe(archetype)
	if not recipe then
		return nil
	end
	local left, add = table.clone(placed), {}
	for _, defId in recipe do
		local at = table.find(left, defId)
		if at then
			table.remove(left, at)
		else
			table.insert(add, defId)
		end
	end
	for i = #add, 1, -1 do
		if Fit.check(joined(placed, add, i), archetype) == "OK" then
			table.remove(add, i)
		end
	end
	return add
end

-- Which pieces from the inventory a studio gets for this client, as places in `loose`: as few as it takes, also if one
-- is better than what the recipe says. If they are not enough, those that are on the list.
function Needs.choose(placed: { string }, loose: { string }, archetype: Types.Archetype): { number }
	local chosen: { number } = {}
	if Fit.check(joined(placed, loose), archetype) ~= "OK" then
		local left = Needs.missing(placed, archetype) or {}
		for i, defId in loose do
			local at = table.find(left, defId)
			if at then
				table.remove(left, at)
				table.insert(chosen, i)
			end
		end
		return chosen
	end
	local kept = table.clone(loose)
	for i = #loose, 1, -1 do
		if Fit.check(joined(placed, kept, i), archetype) == "OK" then
			table.remove(kept, i)
		else
			table.insert(chosen, 1, i)
		end
	end
	return chosen
end

-- The same as words: "1 more Dynamic Mic", "Drum Kit, Bass Guitar and 4 more".
function Needs.words(missing: { string }, placed: { string }): string
	local order: { string }, counts: { [string]: number } = {}, {}
	for _, defId in missing do
		if not counts[defId] then
			table.insert(order, defId)
		end
		counts[defId] = (counts[defId] or 0) + 1
	end
	local names, left = {}, 0
	for i, defId in order do
		local name = catalog.devices[defId].displayName
		if i > MOST_NAMES then
			left += counts[defId]
		elseif table.find(placed, defId) then
			table.insert(names, counts[defId] .. " more " .. name .. (if counts[defId] > 1 then "s" else ""))
		elseif counts[defId] > 1 then
			table.insert(names, counts[defId] .. " " .. name .. "s")
		else
			table.insert(names, name)
		end
	end
	local last = if left > 0 then left .. " more" else nil
	if not last and #names > 1 then
		last = table.remove(names)
	end
	return table.concat(names, ", ") .. (if last then " and " .. last else "")
end

-- The client a kind of studio is meant for (config/studios `guide`).
function Needs.clientOf(studio: Types.StudioDef): Types.Archetype?
	for _, archetype in archetypeList do
		if archetype.id == studio.guide then
			return archetype
		end
	end
	return nil
end

-- Whether any client at all can come to a studio with this gear. Without `reputation`: ever.
function Needs.serves(placed: { string }, reputation: number?): boolean
	for _, archetype in archetypeList do
		local comes = reputation == nil or reputation >= archetype.minReputation
		if comes and Fit.check(placed, archetype) == "OK" then
			return true
		end
	end
	return false
end

-- The studio to fill next: the best one that nobody can play in, unless a better one is running already. `state`: what the
-- server tells a player about themself (EconomyService).
function Needs.goal(state: State): Goal?
	local placed: { [string]: { string } }, loose: { string } = {}, {}
	for _, studioId in state.studios do
		placed[studioId] = {}
	end
	for _, item in state.items do
		local room = if item.spot then placed[item.spot.studio] else loose
		if room and catalog.devices[item.defId] then
			table.insert(room, item.defId)
		end
	end
	local best: Types.StudioDef?, running = nil, 0
	for _, studioId in state.studios do
		local def = Studios.def(studioId) :: Types.StudioDef
		local pay = def.pay or 1
		if Needs.serves(placed[studioId], state.reputation) then
			running = math.max(running, pay)
		elseif not best or pay > (best.pay or 1) then
			best = def
		end
	end
	if not best or (best.pay or 1) < running then
		return nil
	end
	local archetype = Needs.clientOf(best)
	local recipe = if archetype then Needs.recipe(archetype) else nil
	if not archetype or not recipe then
		return nil
	end
	local missing = Needs.missing(placed[best.id], archetype) or {}
	if #missing == 0 then
		return nil -- all there; the clients come with more reputation
	end
	local buy = Needs.missing(joined(placed[best.id], loose), archetype) or missing
	local mine = {}
	for _, i in Needs.choose(joined(placed[best.id], buy), loose, archetype) do
		table.insert(mine, loose[i])
	end
	return {
		studioId = best.id,
		name = best.displayName,
		client = archetype.displayName,
		pay = best.pay or 1,
		total = #recipe,
		done = #recipe - #missing,
		missing = missing,
		buy = buy,
		loose = mine,
	}
end

return Needs
