-- The admin tools: who gets them, and that what they do to a save is a save the rest of the game can live with.
local Actions = require("../src/shared/game/Actions")
local Admin = require("../src/shared/admin/Admin")
local Bands = require("../src/shared/clients/Bands")
local Fit = require("../src/shared/clients/Fit")
local Layout = require("../src/shared/studio/Layout")
local Inventory = require("../src/shared/studio/Inventory")
local Quests = require("../src/shared/quests/Quests")
local Schema = require("../src/shared/save/Schema")
local Starter = require("./lib/Starter")
local archetypes = require("../src/shared/config/archetypes")
local cities = require("../src/shared/config/cities")
local config = require("../src/shared/config/admin")

local ctx = Actions.context()

local function fresh()
	local data = Schema.template()
	Actions.claim(data, ctx, 0)
	return data
end

local function guideOf(studio)
	for _, archetype in archetypes do
		if archetype.id == studio.guide then
			return archetype
		end
	end
	error("no guide for " .. studio.id)
end

return function(T)
	T.describe("Admin.allowed", function()
		local online = { creatorId = 42, creatorIsUser = true, studio = false }

		T.it("is the owner of the game and whoever is listed, nobody else", function()
			T.truthy(Admin.allowed(42, online))
			T.falsy(Admin.allowed(43, online))
			table.insert(config.userIds, 43)
			T.truthy(Admin.allowed(43, online))
			table.remove(config.userIds)
			T.falsy(Admin.allowed(43, online))
		end)

		T.it("a group with the same number as a player makes nobody an admin", function()
			T.falsy(Admin.allowed(42, { creatorId = 42, creatorIsUser = false, studio = false }))
		end)

		T.it("no guests, and nobody in a game without an owner", function()
			for _, id in { 0, -1 } do
				T.falsy(Admin.allowed(id, { creatorId = id, creatorIsUser = true, studio = false }))
			end
		end)

		T.it("everybody in Studio", function()
			T.truthy(Admin.allowed(-1, { creatorId = 0, creatorIsUser = true, studio = true }))
		end)
	end)

	T.describe("Admin on a save", function()
		T.it("adds without ever leaving the numbers a save may hold", function()
			local data = fresh()
			Admin.addCash(data, 500)
			T.eq(data.cash, ctx.economy.startingCash + 500)
			for _ = 1, 3 do
				Admin.addCash(data, config.max)
				Admin.addReputation(data, config.max)
				Admin.addEquity(data, config.max)
			end
			T.eq(data.cash, config.max)
			T.eq(data.reputation, config.max)
			T.eq(data.city.equity, config.max)
		end)

		T.it("opens one room after the other", function()
			local data = fresh()
			T.eq(Admin.openRooms(data, ctx, false), 1)
			T.truthy(data.studios.garage_booth.unlocked)
			T.eq(Admin.openRooms(data, ctx, false), 1)
			T.truthy(data.studios.practice_room.unlocked)
			T.eq(data.studios.band_room, nil)
			T.eq(Admin.openRooms(data, ctx, true), 3)
			T.eq(Actions.studioCount(data, ctx), 5)
			T.eq(Admin.openRooms(data, ctx, true), 0)
		end)

		T.it("keeps the cables in a room that is open already", function()
			local data = Starter.furnished(ctx)
			data.studios.garage_booth.connections = { "mine" }
			Admin.openRooms(data, ctx, true)
			T.eq(data.studios.garage_booth.connections[1], "mine")
		end)

		T.it("furnishes every room for its usual client, on spots that are allowed", function()
			local data = fresh()
			Admin.openRooms(data, ctx, true)
			T.eq(Admin.furnish(data, ctx), 5)
			for _, studio in ctx.studios do
				T.eq(Fit.check(Actions.placedDefs(data, studio.id), guideOf(studio)), "OK", studio.id)
				local items = Inventory.placedIn(data.inventory, studio.id)
				T.truthy(#items < 18, studio.id .. " is full: " .. #items)
				for i, item in items do
					local others = table.clone(items)
					table.remove(others, i)
					T.truthy(
						Layout.check(studio, item.defId, item.spot, others),
						studio.id .. " " .. item.defId
					)
				end
			end
		end)

		T.it("furnishing twice adds nothing", function()
			local data = fresh()
			Admin.furnish(data, ctx)
			local before = #Inventory.placedIn(data.inventory, "garage_booth")
			Admin.furnish(data, ctx)
			T.eq(#Inventory.placedIn(data.inventory, "garage_booth"), before)
		end)

		T.it("hires everybody at the top level", function()
			local data = fresh()
			Admin.hireAll(data, ctx)
			for staffId in ctx.staff do
				T.truthy(Actions.onDuty(data, staffId))
				T.eq(Actions.nextLevel(data, ctx, staffId), nil, staffId)
			end
		end)

		T.it("skips the tutorial with a studio that can take a client", function()
			local data = fresh()
			Admin.skipTutorial(data, ctx)
			T.truthy(data.tutorial.done)
			T.eq(Fit.check(Actions.placedDefs(data, "garage_booth"), guideOf(ctx.studios.garage_booth)), "OK")
			T.truthy(data.stats.sessions >= 1)
		end)

		T.it("finishes quests so that they pay", function()
			local data = fresh()
			Admin.openRooms(data, ctx, true)
			Quests.refresh(data, 1798070400, 1, { garage_duo = true })
			T.truthy(#data.quests.daily > 0)
			T.eq(Admin.finishQuests(data), #data.quests.daily + #data.quests.weekly)
			T.truthy(Quests.claim(data, "daily", 1))
			Admin.dropQuests(data)
			T.eq(#data.quests.daily, 0)
		end)

		T.it("moves to any city, wherever the player is", function()
			for _, from in cities.list do
				for _, to in cities.list do
					local data = fresh()
					data.city.id = from.id
					T.eq(Admin.openCity(data, ctx, to.id), from.id ~= to.id, from.id .. " to " .. to.id)
					if from.id ~= to.id then
						T.truthy(Actions.move(data, ctx, to.id))
						T.eq(data.city.id, to.id)
					end
				end
			end
			T.falsy(Admin.openCity(fresh(), ctx, "nowhere"))
		end)

		T.it("collects one piece of every band, once", function()
			local data = fresh()
			T.eq(Admin.collectAll(data, 100, 3), #Bands.list)
			T.eq(Admin.collectAll(data, 100, 3), 0)
			T.truthy(next(data.collection.shown) ~= nil)
		end)

		T.it("leaves a save that loads as it is", function()
			local data = fresh()
			Admin.skipTutorial(data, ctx)
			Admin.openRooms(data, ctx, true)
			Admin.furnish(data, ctx)
			Admin.giveCables(data, ctx)
			Admin.hireAll(data, ctx)
			Admin.collectAll(data, 100, 3)
			Admin.addCash(data, 1e6)
			local before = { data.cash, #data.inventory.items, data.stats.sessions }
			local pieces, placed = 0, {}
			for _ in data.collection.items do
				pieces += 1
			end
			for id in ctx.studios do
				placed[id] = #Inventory.placedIn(data.inventory, id)
			end
			local loaded = Schema.migrate(data)
			T.eq(loaded.cash, before[1])
			T.eq(loaded.stats.sessions, before[3])
			local left = 0
			for _ in loaded.collection.items do
				left += 1
			end
			T.eq(left, pieces)
			for id, n in placed do
				T.eq(#Inventory.placedIn(loaded.inventory, id), n, id)
			end
		end)

		T.it("picks a band of the grade asked for, one that can play if there is one", function()
			for _, band in Bands.list do
				local grade = Bands.gradeOf(band.id)
				T.eq(
					Admin.pickBand(grade.id, { [band.id] = true }, function()
						return 0.99
					end),
					band.id
				)
				local any = Admin.pickBand(grade.id, {}, function()
					return 1
				end)
				T.eq(Bands.gradeOf(any).id, grade.id)
			end
			T.eq(Admin.pickBand("nothing", {}, math.random), nil)
		end)
	end)
end
