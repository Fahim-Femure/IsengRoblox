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
local archetypeList = require("../config/archetypes")
local cities = require("../config/cities")
local config = require("../config/admin")

export type Place = { creatorId: number, creatorIsUser: boolean, studio: boolean }

local FULLEST = 40 -- pieces of gear a room may get before `furnish` gives up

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

local function byStage(ctx: any): { any }
	local list = {}
	for _, studio in ctx.studios do
		table.insert(list, studio)
	end
	table.sort(list, function(a, b)
		return a.stage < b.stage
	end)
	return list
end

-- Opens the next room, or all of them. Returns how many opened.
function Admin.openRooms(data: any, ctx: any, all: boolean): number
	local opened = 0
	for _, studio in byStage(ctx) do
		local saved = data.studios[studio.id]
		if not (saved and saved.unlocked) and (all or opened == 0) then
			data.studios[studio.id] = { unlocked = true, connections = {} }
			opened += 1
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

-- What the room needs next to be fit for this client, nil if nothing helps.
local function lacking(ctx: any, defIds: { string }, archetype: any): string?
	local verdict, about = Fit.check(defIds, archetype)
	if verdict == "GEAR" then
		local seen: { [string]: number } = {}
		for _, item in archetype.items do
			seen[item.defId] = (seen[item.defId] or 0) + 1
			if count(defIds, item.defId) < seen[item.defId] then
				return item.defId
			end
		end
		return nil
	end
	local candidates = if verdict == "POWER"
		then kinds(ctx, { power = true })
		elseif verdict == "SPEAKER" then kinds(ctx, { output = true })
		else kinds(ctx, { mixer = true, processor = true })
	-- The first one that changes anything; otherwise the largest, and look again.
	for _, defId in candidates do
		local more = table.clone(defIds)
		table.insert(more, defId)
		local after, still = Fit.check(more, archetype)
		if after ~= verdict or still ~= about then
			return defId
		end
	end
	return candidates[#candidates]
end

-- Fills every open room with what its usual client needs (config/studios `guide`), with some decor. What stands
-- there already stays. Returns the rooms that are fit for that client now.
function Admin.furnish(data: any, ctx: any): number
	local ready = 0
	for _, studio in byStage(ctx) do
		local saved = data.studios[studio.id]
		if not (saved and saved.unlocked) then
			continue
		end
		local archetype: any = nil
		for _, a in archetypeList do
			archetype = if a.id == studio.guide then a else archetype
		end
		local w, d = studio.size[1], studio.size[2]
		for _ = 1, FULLEST do
			local defIds = Actions.placedDefs(data, studio.id)
			local defId = if Fit.check(defIds, archetype) == "OK"
				then nil
				else lacking(ctx, defIds, archetype)
			if not defId then
				break
			end
			local kind = ctx.catalog.devices[defId].kind
			-- Players in the middle, the desk on one side, speakers and sockets on the other.
			local at = if kind == "source" or kind == "processor"
				then { w / 2, d * 0.62 }
				elseif kind == "mixer" then { w * 0.3, d * 0.2 }
				else { w * 0.75, d * 0.2 }
			if not put(data, ctx, studio, defId, at) then
				break
			end
		end
		for _, defId in { "rug_round", "lamp_floor" } do
			if count(Actions.placedDefs(data, studio.id), defId) == 0 then
				put(data, ctx, studio, defId, { w * 0.5, d * 0.5 })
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

-- The first gear is bought and stands, and the first session counts as played.
function Admin.skipTutorial(data: any, ctx: any)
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
