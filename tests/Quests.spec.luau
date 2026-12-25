-- Daily and weekly quests (M2 K9): when they change, what counts, and that a reward is paid once.
local Quests = require("../src/shared/quests/Quests")
local Schema = require("../src/shared/save/Schema")
local Starter = require("./lib/Starter")
local archetypes = require("../src/shared/config/archetypes")
local config = require("../src/shared/config/quests")

local DAY = 86400
local THURSDAY = 1798070400 -- 2026-12-24 00:00 UTC
local CLIENTS = { solo_acoustic = true, garage_duo = true }

local function owner()
	local data = Schema.template()
	Starter.open(data, "practice_room")
	return data
end

local function session(pay, tier, archetypeId)
	return { pay = pay or 50, tier = tier or "normal", archetypeId = archetypeId or "podcast_duo" }
end

local function ids(list)
	local out = {}
	for _, q in list do
		table.insert(out, q.id .. (q.archetypeId or ""))
	end
	return table.concat(out, " ")
end

local function finish(quest)
	quest.progress = quest.goal
end

return function(T)
	T.describe("Quests: time", function()
		T.it("days change at midnight UTC, weeks on Monday", function()
			T.eq(Quests.dayOf(THURSDAY - 1) + 1, Quests.dayOf(THURSDAY))
			T.eq(Quests.weekOf(THURSDAY), Quests.weekOf(THURSDAY + 4 * DAY - 1), "to Sunday night")
			T.eq(Quests.weekOf(THURSDAY) + 1, Quests.weekOf(THURSDAY + 4 * DAY), "Monday")
			T.eq(Quests.endsIn(THURSDAY + 10, "daily"), DAY - 10)
			T.eq(Quests.endsIn(THURSDAY + 10, "weekly"), 4 * DAY - 10)
			T.eq(Quests.endsIn(THURSDAY + 4 * DAY, "weekly"), 7 * DAY)
		end)
	end)

	T.describe("Quests.refresh", function()
		T.it("nothing before the second studio", function()
			local data = Schema.template()
			T.eq(Quests.refresh(data, THURSDAY, 1, CLIENTS), false)
			T.eq(#data.quests.daily, 0)
		end)

		T.it("three different daily ones and one weekly, the same on every server", function()
			local a, b = owner(), owner()
			T.eq(Quests.refresh(a, THURSDAY, 77, CLIENTS), true)
			Quests.refresh(b, THURSDAY + 5000, 77, CLIENTS)
			T.eq(#a.quests.daily, config.dailyCount)
			T.eq(#a.quests.weekly, config.weeklyCount)
			T.eq(ids(a.quests.daily), ids(b.quests.daily))
			local seen = {}
			for _, q in a.quests.daily do
				T.falsy(seen[q.id], q.id .. " twice")
				seen[q.id] = true
			end
			T.eq(Quests.refresh(a, THURSDAY + DAY - 1, 77, CLIENTS), false, "the same day")
		end)

		T.it("a new day brings new daily quests and leaves the weekly one", function()
			local data = owner()
			Quests.refresh(data, THURSDAY, 5, CLIENTS)
			Quests.record(data, session())
			local weekly = data.quests.weekly[1]
			T.eq(Quests.refresh(data, THURSDAY + DAY, 5, CLIENTS), true)
			T.eq(data.quests.weekly[1], weekly)
			for _, q in data.quests.daily do
				T.eq(q.progress, 0)
			end
		end)

		T.it("days and players differ", function()
			local kinds = {}
			for day = 0, 20 do
				local data = owner()
				Quests.refresh(data, THURSDAY + day * DAY, 5, CLIENTS)
				kinds[ids(data.quests.daily)] = true
			end
			local n = 0
			for _ in kinds do
				n += 1
			end
			T.truthy(n >= 5, "only " .. n .. " different days in 21")
		end)

		T.it("only asks for clients the player can serve", function()
			for seed = 1, 100 do
				local data = owner()
				Quests.refresh(data, THURSDAY, seed, {})
				T.eq(#data.quests.daily, config.dailyCount)
				for _, q in data.quests.daily do
					T.eq(q.archetypeId, nil)
				end
				local other = owner()
				Quests.refresh(other, THURSDAY, seed, CLIENTS)
				for _, q in other.quests.daily do
					T.truthy(q.archetypeId == nil or CLIENTS[q.archetypeId])
				end
			end
		end)

		T.it("finished and not claimed is paid when the day is over, the rest is not", function()
			local data = owner()
			Quests.refresh(data, THURSDAY, 9, CLIENTS)
			local list = data.quests.daily
			finish(list[1])
			finish(list[2])
			Quests.claim(data, "daily", 2)
			local cash = data.cash
			local _, paid = Quests.refresh(data, THURSDAY + 3 * DAY, 9, CLIENTS)
			T.eq(paid, list[1].cash)
			T.eq(data.cash, cash + paid)
		end)

		T.it("a clock that is a day behind changes nothing; a nonsense date does not lock them", function()
			local data = owner()
			Quests.refresh(data, THURSDAY, 3, CLIENTS)
			T.eq(Quests.refresh(data, THURSDAY - 60, 3, CLIENTS), false)
			data.quests.day, data.quests.week = 9e9, 9e9
			T.eq(Quests.refresh(data, THURSDAY, 3, CLIENTS), true)
			T.eq(data.quests.day, Quests.dayOf(THURSDAY))
		end)
	end)

	T.describe("Quests.record and claim", function()
		local function only(id, archetypeId)
			local data = owner()
			local q = {
				id = id,
				goal = 3,
				progress = 0,
				cash = 100,
				reputation = 2,
				archetypeId = archetypeId,
				claimed = false,
			}
			data.quests = { day = 1, week = 1, daily = { q }, weekly = {} }
			return data, q
		end

		T.it("each kind counts its own thing, never past the goal", function()
			local data, q = only("d_sessions")
			for _ = 1, 9 do
				Quests.record(data, session())
			end
			T.eq(q.progress, 3)
			data, q = only("d_great")
			Quests.record(data, session(50, "normal"))
			Quests.record(data, session(50, "bonus"))
			T.eq(q.progress, 1)
			data, q = only("d_client", "garage_duo")
			Quests.record(data, session())
			Quests.record(data, session(50, "poor", "garage_duo"))
			T.eq(q.progress, 1)
			data, q = only("d_earn")
			q.goal = 100
			Quests.record(data, session(40))
			T.eq(q.progress, 40)
		end)

		T.it("pays once, and only when it is done", function()
			local data, q = only("d_sessions")
			T.eq(select(2, Quests.claim(data, "daily", 1)), "NOT_DONE")
			finish(q)
			T.eq(Quests.claim(data, "daily", 1), 100)
			T.eq(data.cash, 100)
			T.eq(data.reputation, 2)
			T.eq(select(2, Quests.claim(data, "daily", 1)), "ALREADY_OWNED")
			T.eq(data.cash, 100)
			T.eq(data.stats.revenue, 0, "not income from clients")
		end)

		T.it("nonsense is refused", function()
			local data = only("d_sessions")
			for _, bad in { { "daily", 2 }, { "daily", 0 }, { "weekly", 1 }, { "day", 1 }, { "", 1 } } do
				T.eq(select(2, Quests.claim(data, bad[1], bad[2])), "GONE")
			end
		end)
	end)

	T.describe("Quests: save and texts", function()
		T.it("survives saving", function()
			local data = owner()
			Quests.refresh(data, THURSDAY, 21, CLIENTS)
			Quests.record(data, session(70, "bonus", "garage_duo"))
			finish(data.quests.weekly[1])
			Quests.claim(data, "weekly", 1)
			local m = Schema.migrate(data)
			T.eq(ids(m.quests.daily), ids(data.quests.daily))
			for i, q in data.quests.daily do
				T.eq(m.quests.daily[i].progress, q.progress)
			end
			T.eq(m.quests.weekly[1].claimed, true)
			T.eq(Quests.refresh(m, THURSDAY + 5, 21, CLIENTS), false)
		end)

		T.it("broken saves become harmless", function()
			local data = owner()
			data.quests = {
				day = 0 / 0,
				week = "x",
				daily = { 5, { id = "gone" }, { id = "d_sessions", goal = 0 }, { id = "w_earn", goal = 5 } },
				weekly = { { id = "w_earn", goal = 5, progress = 99, cash = -5, reputation = math.huge } },
			}
			local m = Schema.migrate(data)
			T.eq(m.quests.day, 0)
			T.eq(#m.quests.daily, 0)
			T.eq(m.quests.weekly[1].progress, 5)
			T.eq(m.quests.weekly[1].cash, 0)
			data.quests = nil
			T.eq(#Schema.migrate(data).quests.daily, 0)
		end)

		T.it("every template has a text and sensible numbers", function()
			for _, list in { config.daily, config.weekly } do
				for _, t in list do
					local q = { id = t.id, goal = 1234, archetypeId = archetypes[1].id }
					T.truthy(string.find(Quests.textOf(q), "1%.?23"), t.id .. ": " .. Quests.textOf(q))
					T.truthy(t.goal > 0 and t.cash > 0 and t.reputation >= 0)
				end
			end
			T.truthy(#config.daily > config.dailyCount, "without a client quest there must still be enough")
			T.eq(Quests.textOf({ id = "d_earn", goal = 1200 }), "Earn 1.2K Cash from clients")
			T.eq(Quests.textOf({ id = "d_earn", goal = 600 }), "Earn 600 Cash from clients")
		end)
	end)
end
