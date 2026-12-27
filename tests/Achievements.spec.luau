-- Achievements (GDD 9, audit E2), with and without Roblox badges.
local Achievements = require("../src/shared/collection/Achievements")
local Actions = require("../src/shared/game/Actions")
local Offline = require("./lib/Offline")
local Schema = require("../src/shared/save/Schema")
local list = require("../src/shared/config/achievements")

local ctx = Actions.context()

local function rowOf(data, id)
	for _, row in Achievements.view(data) do
		if row.id == id then
			return row
		end
	end
	return nil
end

return function(T)
	T.describe("Achievements", function()
		T.it("each has a name of its own, a goal and a way to count it; a new player has none", function()
			local names, data = {}, Schema.template()
			for _, a in list do
				T.falsy(names[a.name], a.name)
				names[a.name] = true
				T.truthy(a.goal >= 1, a.id)
				T.eq(rowOf(data, a.id).have, 0, a.id)
			end
			T.eq(#Achievements.check(data), 0)
		end)

		T.it("is reached once, and stays when the numbers start over", function()
			local data = Schema.template()
			for i = 1, 5 do
				data.regulars["c0" .. (if i == 5 then 6 else i)] = 3
			end
			T.eq(table.concat(Achievements.check(data), " "), "regulars")
			T.eq(#Achievements.check(data), 0)
			data.regulars = {}
			T.eq(rowOf(data, "regulars").done, true)
			T.eq(rowOf(data, "regulars").have, 5)
			T.eq(rowOf(data, "superfan").have, 0)
		end)

		T.it("the first and the last city count as four cities", function()
			local data = Schema.template()
			data.city.moves = 3
			table.sort(Achievements.check(data))
			T.eq(data.achieved.world_tour, true)
			T.eq(data.achieved.on_the_road, true)
		end)

		T.it("comes with the save, without what cannot be right", function()
			local data = Schema.template()
			data.achieved = { collector = true, nonsense = true, superfan = "yes" } :: any
			local loaded = Schema.migrate(data)
			T.eq(loaded.achieved.collector, true)
			T.eq(loaded.achieved.nonsense, nil)
			T.eq(loaded.achieved.superfan, nil)
			data.version, data.achieved = 10, nil
			data.stats.sessions = 150
			local old = Schema.migrate(data)
			T.eq(next(old.achieved), nil)
			T.eq(#Achievements.check(old), 2, "an older save gets what it has earned already")
		end)

		T.it("changes nothing a player owns", function()
			local data = Schema.template()
			Actions.claim(data, ctx, 1)
			data.stats.sessions, data.city.moves = 5000, 9
			local cash, reputation, equity = data.cash, data.reputation, data.city.equity
			Achievements.check(data)
			T.eq(data.cash, cash)
			T.eq(data.reputation, reputation)
			T.eq(data.city.equity, equity)
		end)
	end)

	T.describe("AchievementService", function()
		-- `numbers`: the badges by achievement; `owned`: what Roblox says the player has.
		local function world(numbers, owned)
			local w = { asked = 0, awarded = {} }
			local pushing, loaded
			local env = Offline.new({
				EconomyService = {
					onPushing = function(callback)
						pushing = callback
					end,
				},
				SaveService = {
					onLoaded = function(callback)
						loaded = callback
					end,
					onRemoving = function() end,
				},
			}, {
				BadgeService = {
					UserHasBadgeAsync = function(_, _, badge)
						w.asked += 1
						return owned[badge] == true
					end,
					AwardBadgeAsync = function(_, userId, badge)
						table.insert(w.awarded, userId .. ":" .. badge)
						return true
					end,
				},
			})
			env.task.spawn = function(run, ...)
				run(...)
			end
			for _, a in env.require("shared/config/achievements") do
				a.badge = numbers[a.id] or 0
			end
			env.require("server/services/AchievementService").init()
			w.load, w.push = loaded, pushing
			return w
		end
		local PLAYER = { UserId = 7 }

		T.it("asks Roblox nothing as long as there are no badges", function()
			local w, data = world({}, {}), Schema.template()
			data.stats.sessions = 1000
			w.load(PLAYER, data)
			local extra = w.push(PLAYER, data)
			T.eq(w.asked, 0)
			T.eq(#extra.achievements, #list)
			T.eq(data.achieved.sessions_1000, true)
		end)

		T.it("gives a badge when it is reached, once on a visit, and not to who has it", function()
			local w, data =
				world({ first_session = 11, sessions_100 = 12 }, { [12] = true }), Schema.template()
			w.load(PLAYER, data)
			data.stats.sessions = 1
			w.push(PLAYER, data)
			w.push(PLAYER, data)
			T.eq(table.concat(w.awarded, " "), "7:11")
			data.stats.sessions = 100
			w.push(PLAYER, data)
			T.eq(table.concat(w.awarded, " "), "7:11")
			T.eq(w.asked, 2)
		end)

		T.it("gives what was earned before the badges were made, on the next visit", function()
			local w, data = world({ sessions_100 = 12 }, {}), Schema.template()
			data.achieved.sessions_100 = true
			w.load(PLAYER, data)
			T.eq(table.concat(w.awarded, " "), "7:12")
		end)
	end)
end
