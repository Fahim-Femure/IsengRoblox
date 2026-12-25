--!strict
-- The admin tools (D53): who may use them, and what each does to a player's data. Pure, like game/Actions, and
-- the only other code that changes data. AdminService asks `allowed` before every single request.
local Actions = require("../game/Actions")
local Bands = require("../clients/Bands")
local City = require("../city/City")
local Collection = require("../collection/Collection")
local Fit = require("../clients/Fit")
local Inventory = require("../studio/Inventory")
local Layout = require("../studio/Layout")
local Quests = require("../quests/Quests")
local Site = require("../plot/Site")
local Studios = require("../studio/Studios")
local archetypeList = require("../config/archetypes")
local cities = require("../config/cities")
local config = require("../config/admin")
local plot = require("../config/plot")

export type Place = { creatorId: number, creatorIsUser: boolean, studio: boolean }

local MOST_AMPS, MOST_STRIPS = 3, 4 -- in a room that `furnish` fills

local Admin = {}

-- Whether this user may use the tools in this game.
function Admin.allowed(userId: number, place: Place): boolean
	if place.studio then
		return true
	elseif userId <= 0 then
		return false
	end
	return (place.creatorIsUser and place.creatorId == userId) or table.find(config.userIds, userId) ~= nil
end

-- Numbers --------------------------------------------------------------------------

local function add(from: number, amount: number): number
	return math.clamp(from + amount, 0, config.max)
end

function Admin.addCash(data: any, amount: number)
	data.cash = add(data.cash, amount)
end

function Admin.addReputation(data: any, amount: number)
	data.reputation = add(data.reputation, amount)
end

function Admin.addEquity(data: any, amount: number)
	data.city.equity = add(data.city.equity, amount)
end

-- Rooms and gear -------------------------------------------------------------------

-- Builds the next kind of studio the player has none of, or one of each, where there is room. Returns how many.
function Admin.openRooms(data: any, _ctx: any, all: boolean): number
	local opened = 0
	for _, kind in Studios.types do
		if not data.studios[kind.id] and (all or opened == 0) then
			local spot = Site.nearest(kind.id, (plot.usual :: any)[kind.id], Site.list(data.studios))
			if spot then
				data.studios[kind.id] =
					{ unlocked = true, connections = {}, x = spot.x, z = spot.z, r = spot.r }
				opened += 1
			end
		end
	end
	return opened
end

function Admin.giveCables(data: any, ctx: any)
	for _, item in ctx.shop do
		if item.kind == "cable" then
			data.cables[item.refId] = true
		end
	end
end

-- Everybody on the staff, at their best.
function Admin.hireAll(data: any, ctx: any)
	for staffId, person in ctx.staff do
		data.staff[staffId] = { on = true, level = #person.work }
	end
end

-- An item of this kind that stands nowhere, or a new one.
local function spare(data: any, defId: string): string
	local found: string? = nil
	for itemId, item in data.inventory.items do
		if item.defId == defId and not item.spot then
			if found == nil or Inventory.numberOf(itemId) < Inventory.numberOf(found) then
				found = itemId
			end
		end
	end
	return found or Inventory.add(data.inventory, defId)
end

local function put(data: any, ctx: any, studio: any, defId: string, at: { number }): boolean
	local wish = { x = at[1], z = at[2], r = 0 }
	local spot = Layout.nearest(studio, defId, wish, Inventory.placedIn(data.inventory, studio.id))
	if not spot then
		return false
	end
	return (Actions.place(data, ctx, spare(data, defId), studio.id, spot.x, spot.z, spot.r))
end

local function count(list: { string }, value: string): number
	local n = 0
	for _, entry in list do
		n += if entry == value then 1 else 0
	end
	return n
end

-- The devices of a kind, the smallest first.
local function kinds(ctx: any, wanted: { [string]: boolean }): { string }
	local list = {}
	for defId, def in ctx.catalog.devices do
		if wanted[def.kind] then
			table.insert(list, defId)
		end
	end
	table.sort(list, function(a, b)
		local pa, pb = #ctx.catalog.devices[a].ports, #ctx.catalog.devices[b].ports
		return if pa ~= pb then pa < pb else a < b
	end)
	return list
end

-- The shortest list of gear that is fit for this client: what they play, one mixer, one speaker, and as few amps
-- and power strips as it takes. Nil if there is none.
local function recipe(ctx: any, archetype: any): { string }?
	local speaker = kinds(ctx, { output = true })[1]
	local amp = kinds(ctx, { processor = true })[1]
	for _, mixer in kinds(ctx, { mixer = true }) do
		for amps = 0, MOST_AMPS do
			for strips = 1, MOST_STRIPS do
				for _, strip in kinds(ctx, { power = true }) do
					local list = {}
					for _, item in archetype.items do
						table.insert(list, item.defId)
					end
					for _ = 1, amps do
						table.insert(list, amp)
					end
					table.insert(list, mixer)
					table.insert(list, speaker)
					for _ = 1, strips do
						table.insert(list, strip)
					end
					if Fit.check(list, archetype) == "OK" then
						return list
					end
				end
			end
		end
	end
	return nil
end

-- Where things go in a room, as shares of its width and depth: players side by side, amps behind them, the desk
-- on the left at the front and the speaker on the right.
local SPOTS: { [string]: { { number } } } = {
	source = {
		{ 0.5, 0.55 },
		{ 0.24, 0.6 },
		{ 0.76, 0.6 },
		{ 0.38, 0.74 },
		{ 0.62, 0.74 },
		{ 0.14, 0.76 },
		{ 0.86, 0.76 },
	},
	processor = { { 0.24, 0.86 }, { 0.76, 0.86 }, { 0.5, 0.9 } },
	mixer = { { 0.24, 0.2 } },
	output = { { 0.8, 0.2 } },
	power = { { 0.5, 0.86 }, { 0.12, 0.45 }, { 0.88, 0.45 } },
}

-- Fills every open room with what its usual client needs (config/studios `guide`), with some decor. What stands
-- there already stays and counts. Returns the rooms that are fit for that client now.
function Admin.furnish(data: any, ctx: any): number
	local ready = 0
	for _, studio in Studios.owned(data.studios) do
		local archetype: any = nil
		for _, a in archetypeList do
			archetype = if a.id == studio.guide then a else archetype
		end
		local w, d = studio.size[1], studio.size[2]
		local wanted: { [string]: number }, used: { [string]: number } = {}, {}
		local missing = Fit.check(Actions.placedDefs(data, studio.id), archetype) ~= "OK"
		for _, defId in if missing then recipe(ctx, archetype) or {} else {} do
			wanted[defId] = (wanted[defId] or 0) + 1
			local kind = ctx.catalog.devices[defId].kind
			used[kind] = (used[kind] or 0) + 1
			if count(Actions.placedDefs(data, studio.id), defId) < wanted[defId] then
				local spots = SPOTS[kind]
				local at = spots[(used[kind] - 1) % #spots + 1]
				put(data, ctx, studio, defId, { w * at[1], d * at[2] })
			end
		end
		for defId, at in { rug_round = { 0.5, 0.42 }, lamp_floor = { 0.93, 0.93 } } do
			if count(Actions.placedDefs(data, studio.id), defId) == 0 then
				put(data, ctx, studio, defId, { w * at[1], d * at[2] })
			end
		end
		ready += if Fit.check(Actions.placedDefs(data, studio.id), archetype) == "OK" then 1 else 0
	end
	return ready
end

-- One piece of gear of every special band. Returns how many are new.
function Admin.collectAll(data: any, time: number): number
	local new = 0
	for _, band in Bands.list do
		local owned = false
		for _, item in data.collection.items do
			owned = owned or item.band == band.id
		end
		local key = if owned then nil else Collection.add(data.collection, band.id, 1, time)
		if key then
			Collection.show(data.collection, key, nil)
			new += 1
		end
	end
	return new
end

-- Progress -------------------------------------------------------------------------

-- The first studio and gear stand, and the first session counts as played.
function Admin.skipTutorial(data: any, ctx: any)
	if next(data.studios) == nil then
		Admin.openRooms(data, ctx, false)
	end
	for _, defId in ctx.economy.firstGear do
		if Inventory.count(data.inventory, defId) == 0 then
			Inventory.add(data.inventory, defId)
		end
	end
	Actions.setUp(data, ctx)
	data.stats.sessions = math.max(1, data.stats.sessions)
	data.city.sessions = math.max(1, data.city.sessions)
	data.tutorial.done = true
end

-- Every open quest can be claimed. Returns how many there are.
function Admin.finishQuests(data: any): number
	local n = 0
	for _, list in { data.quests.daily, data.quests.weekly } do
		for _, quest in list do
			if not quest.claimed then
				quest.progress = quest.goal
				n += 1
			end
		end
	end
	return n
end

-- The next look (QuestService) hands out others.
function Admin.dropQuests(data: any)
	data.quests = Quests.new()
end

-- Everything it takes to leave for the next city.
function Admin.readyToMove(data: any, ctx: any)
	while Actions.studioCount(data, ctx) < cities.needs.studios do
		if Admin.openRooms(data, ctx, false) == 0 then
			break
		end
	end
	for _, need in City.needs(data.city, Actions.studioCount(data, ctx), data.reputation) do
		if need.id == "reputation" then
			data.reputation = math.max(data.reputation, need.need)
		elseif need.id == "sessions" then
			data.city.sessions = math.max(data.city.sessions, need.need)
		end
	end
end

-- Any city may be next, not only the one that is on.
function Admin.openCity(data: any, ctx: any, cityId: string): boolean
	if not City.get(cityId) or data.city.id == cityId then
		return false
	end
	Admin.readyToMove(data, ctx)
	if not table.find(City.choices(data.city), cityId) then
		data.city.moves = math.max(data.city.moves, #cities.list - 1)
	end
	return Actions.moveProblem(data, ctx, cityId) == nil
end

-- A band of this grade: one the studios have the gear for if there is one, any otherwise.
function Admin.pickBand(gradeId: string, servable: { [string]: boolean }, random: () -> number): string?
	local fit, all = {}, {}
	for _, band in Bands.list do
		local grade = Bands.gradeOf(band.id)
		if grade and grade.id == gradeId then
			table.insert(all, band.id)
			if servable[band.id] then
				table.insert(fit, band.id)
			end
		end
	end
	local from = if #fit > 0 then fit else all
	return if #from > 0 then from[math.min(#from, math.floor(random() * #from) + 1)] else nil
end

return Admin
