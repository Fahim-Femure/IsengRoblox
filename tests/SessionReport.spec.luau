-- The report of one play session (PLAN_M2 wave E), and what tools/report makes of it.
local serde = require("@lune/serde")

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

		T.it("keeps when each step of the opening was done", function()
			local r = SessionReport.new(100, BEFORE)
			SessionReport.step(r, 110, "claim_plot")
			SessionReport.step(r, 170, "buy_gear")
			SessionReport.step(r, 190, "place_gear")
			local s = SessionReport.summary(r, 200, FINISH)
			T.eq(s.step, "place_gear", "the last one")
			T.eq(s.steps.claim_plot, 10)
			T.eq(s.steps.buy_gear, 70)
			T.eq(s.steps.place_gear, 90)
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

		-- What Studio does to a printed line: something in front, and nothing past 1023 characters.
		local function logged(lines)
			local out = {}
			for _, text in lines do
				local whole = "2026-12-24T16:48:34.574Z,36550.574219,6314,6,Info [FLog::CreatorOutput] "
					.. text
				table.insert(out, string.sub(whole, 1, 1023))
				table.insert(out, "2026-12-24T16:48:34.574Z,36550.574219,6314,6 [FLog::Other] something else")
			end
			return table.concat(out, "\n")
		end

		local function json(id, seconds, padding)
			return serde.encode("json", { id = id, seconds = seconds, bought = { string.rep("x", padding) } })
		end

		local function decode(text)
			return serde.decode("json", text)
		end

		T.it("a long session survives the log, which cuts lines at 1023 characters", function()
			local lines = SessionReport.lines("a", 1, json("a", 1800, 6000))
			local found, broken = Playtests.read(logged(lines), decode)
			T.eq(#found, 1)
			T.eq(found[1].seconds, 1800)
			T.eq(#found[1].bought[1], 6000)
			T.eq(broken, 0)
		end)

		T.it("the last whole print of each session counts, in the order they began", function()
			local a1 = SessionReport.lines("a", 1, json("a", 300, 2000))
			local b1 = SessionReport.lines("b", 1, json("b", 90, 10))
			local a2 = SessionReport.lines("a", 2, json("a", 600, 2000))
			local a3 = SessionReport.lines("a", 3, json("a", 900, 2000))
			table.remove(a3) -- Studio was closed in the middle of it
			local log = table.concat({ logged(a1), logged(b1), logged(a2), logged(a3) }, "\n")
			local found, broken = Playtests.read(log, decode)
			T.eq(#found, 2)
			T.eq(found[1].id, "a")
			T.eq(found[1].seconds, 600)
			T.eq(found[2].id, "b")
			T.eq(broken, 0)
		end)

		T.it("a session that cannot be read is counted, not passed over in silence", function()
			local lines = SessionReport.lines("a", 1, json("a", 300, 2000))
			table.remove(lines, 1)
			local found, broken = Playtests.read(logged(lines), decode)
			T.eq(#found, 0)
			T.eq(broken, 1)
		end)

		T.it("also reads what was copied from the Output window", function()
			local lines = {}
			for _, text in SessionReport.lines("a", 1, json("a", 300, 2000)) do
				table.insert(lines, "  22:18:28.553  " .. text .. "  -  Server - TelemetryService:80")
			end
			T.eq(#Playtests.read(table.concat(lines, "\r\n"), decode), 1)
		end)

		T.it("shows how long buying and placing the first gear took, each on its own", function()
			local r = SessionReport.new(0, BEFORE)
			SessionReport.step(r, 5, "claim_plot")
			SessionReport.step(r, 69, "buy_gear")
			SessionReport.step(r, 331, "place_gear")
			SessionReport.mark(r, 330, "setUp")
			local s = SessionReport.summary(r, 400, FINISH)
			s.id = "a"
			local function row(name)
				return string.match(Playtests.describe({ s }), name .. "%s+(%S+)")
			end
			T.eq(row("buying the first gear %(s%)"), "64")
			T.eq(row("placing the first gear %(s%)"), "262")
			T.eq(row("pressed Set up at %(s%)"), "330")
			s.steps = nil -- printed by a build that did not keep them
			T.eq(row("placing the first gear %(s%)"), "-")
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
