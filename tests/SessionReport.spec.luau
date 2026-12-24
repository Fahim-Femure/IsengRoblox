-- The report of one play session (PLAN_M2 wave E), and what tools/report makes of it.
local Playtests = require("../tools/lib/Playtests")
local SessionReport = require("../src/server/lib/SessionReport")

local BEFORE = { sessions = 0, stage = 1, played = 0 }
local FINISH = { cash = 10, reputation = 3, sessions = 1, stage = 1 }

return function(T)
	T.describe("SessionReport", function()
		T.it("keeps the first time of each thing", function()
			local r = SessionReport.new(100, BEFORE)
			T.truthy(SessionReport.mark(r, 130, "plot"))
			T.falsy(SessionReport.mark(r, 190, "plot"))
			T.eq(r.marks.plot, 30)
			SessionReport.cash(r, 160, true, 50, "Shop", "buy_mic_dynamic")
			SessionReport.cash(r, 170, true, 80, "Shop", "buy_mixer_2ch")
			T.eq(r.marks.buy, 60)
			T.eq(r.spent.Shop, 130)
			T.eq(r.bought[2], "buy_mixer_2ch@1.2")
		end)

		T.it("counts clients by kind", function()
			local r = SessionReport.new(0, BEFORE)
			SessionReport.client(r, "punk_trio").came += 2
			SessionReport.client(r, "punk_trio").declined += 1
			SessionReport.accepted(r, 20, "punk_trio", 12)
			SessionReport.settled(r, 60, "punk_trio", "bonus", 255)
			SessionReport.settled(r, 90, "punk_trio", "poor", 85)
			local c = r.clients.punk_trio
			T.eq(c.accepted, 1)
			T.eq(c.paid, 2)
			T.eq(c.great, 1)
			T.eq(c.poor, 1)
			T.eq(c.cash, 340)
			T.eq(r.marks.pay, 60, "the first pay")
		end)

		T.it("cable time leaves out breaks, and refused cables count by rule", function()
			local r = SessionReport.new(0, BEFORE)
			for _, now in { 10, 14, 20, 200, 203 } do
				SessionReport.cable(r, now, {})
			end
			SessionReport.cable(r, 204, { "CONNECTOR_MISMATCH" })
			T.eq(r.plugs, 5)
			T.eq(r.failed.CONNECTOR_MISMATCH, 1)
			T.eq(SessionReport.median(r.cableGaps), 4, "of 4, 6 and 3")
			T.eq(SessionReport.median({}), nil)
			T.eq(SessionReport.median({ 1, 2, 3, 10 }), 2.5)
		end)

		T.it("finds the longest pause, also the one at the end", function()
			local r = SessionReport.new(0, BEFORE)
			SessionReport.action(r, 10, "RequestBuy")
			SessionReport.action(r, 95, "RequestHint")
			SessionReport.action(r, 100, "RequestConnect")
			local s = SessionReport.summary(r, 110, FINISH)
			T.eq(s.pause.seconds, 85)
			T.eq(s.pause.after, "RequestBuy")
			T.eq(s.last.what, "RequestConnect")
			local later = SessionReport.summary(r, 400, FINISH)
			T.eq(later.pause.after, "RequestConnect")
			T.eq(later.pause.seconds, 300)
			T.eq(r.pause.seconds, 85, "taking a summary changes nothing")
		end)

		T.it("time in the store, still inside or not", function()
			local r = SessionReport.new(0, BEFORE)
			SessionReport.store(r, 10, true)
			SessionReport.store(r, 12, true)
			SessionReport.store(r, 40, false)
			SessionReport.store(r, 41, false)
			SessionReport.store(r, 100, true)
			local s = SessionReport.summary(r, 105, FINISH)
			T.eq(s.store.visits, 2)
			T.eq(s.store.seconds, 35)
		end)
	end)

	T.describe("tools/report", function()
		local function line(id, seconds, extra)
			local r = SessionReport.new(0, BEFORE)
			SessionReport.mark(r, 20, "plot")
			SessionReport.cash(r, 60, true, 50, "Shop", "buy_mic_dynamic")
			SessionReport.accepted(r, 100, "solo_acoustic", 5)
			SessionReport.cable(r, 130, {})
			local s = SessionReport.summary(r, seconds, FINISH)
			s.id = id
			for key, value in extra or {} do
				s[key] = value
			end
			return s
		end

		T.it("reads the lines in a log, the last one of each session", function()
			local json = {
				[ [[{"id":"a","seconds":300}]] ] = { id = "a", seconds = 300 },
				[ [[{"id":"a","seconds":600}]] ] = { id = "a", seconds = 600 },
				[ [[{"id":"b","seconds":90}]] ] = { id = "b", seconds = 90 },
			}
			local log = table.concat({
				[[2026-12-24T15:31:53.333Z,1,2,6 [FLog::CreatorOutput] [PlaytestData] {"id":"a","seconds":300}]],
				"something else",
				[[[PlaytestData] {"id":"b","seconds":90}]],
				[[  22:18:28.553  [PlaytestData] {"id":"a","seconds":600}  -  Server - TelemetryService:80]],
				[[[PlaytestData] {broken]],
			}, "\n")
			local found = Playtests.read(log, function(text)
				return assert(json[text], "not json: " .. text)
			end)
			T.eq(#found, 2)
			T.eq(found[1].id, "a")
			T.eq(found[1].seconds, 600)
		end)

		T.it("sums up several testers", function()
			local text = Playtests.describe({
				line("a", 900, { step = "done" }),
				line("b", 1000),
			})
			T.truthy(string.find(text, "2 sessions", 1, true), text)
			T.truthy(string.find(text, "solo_acoustic", 1, true), "clients are listed")
			T.truthy(string.find(text, "15.0", 1, true), "minutes of the first")
			T.truthy(string.find(Playtests.describe({}), "No playtest", 1, true))
		end)
	end)
end
