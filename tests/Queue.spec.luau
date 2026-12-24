local Queue = require("../src/shared/clients/Queue")
local Session = require("../src/shared/clients/Session")
local archetypes = require("../src/shared/config/archetypes")

local CONFIG = { maxSize = 3, firstArrivalSeconds = 5, arrivalSeconds = 25, patienceSeconds = 120 }

local function ids(list)
	local out = {}
	for _, w in list do
		table.insert(out, w.archetypeId)
	end
	return table.concat(out, ",")
end

return function(T)
	T.describe("Queue", function()
		T.it("first client arrives after firstArrivalSeconds, then one per gap", function()
			local q = Queue.new(CONFIG, 0, 42)
			T.eq(#Queue.tick(q, 4.9, 0, archetypes).arrived, 0)
			T.eq(#Queue.tick(q, 5, 0, archetypes).arrived, 1)
			T.eq(#Queue.tick(q, 29, 0, archetypes).arrived, 0)
			T.eq(#Queue.tick(q, 30, 0, archetypes).arrived, 1)
		end)

		T.it("never exceeds maxSize, even after a long pause", function()
			local q = Queue.new(CONFIG, 0, 42)
			Queue.tick(q, 1000, 100, archetypes)
			T.eq(#q.waiting, 3)
		end)

		T.it("a full queue does not bank arrivals", function()
			local q = Queue.new(CONFIG, 0, 7)
			Queue.tick(q, 60, 0, archetypes) -- 3 arrive (5, 30, 55)
			T.eq(#q.waiting, 3)
			Queue.tick(q, 100, 0, archetypes)
			T.truthy(Queue.take(q, q.waiting[1].id))
			T.eq(#Queue.tick(q, 101, 0, archetypes).arrived, 0, "no instant arrival after a slot frees")
			T.eq(#Queue.tick(q, 125, 0, archetypes).arrived, 1, "one gap later")
		end)

		T.it("only archetypes allowed by reputation arrive", function()
			local q = Queue.new(
				{ maxSize = 50, firstArrivalSeconds = 0, arrivalSeconds = 1, patienceSeconds = 1e9 },
				0,
				3
			)
			Queue.tick(q, 40, 0, archetypes)
			T.falsy(string.find(ids(q.waiting), "garage_duo"), "garage duo needs reputation 12")
			T.falsy(string.find(ids(q.waiting), "podcast_duo"), "podcast duo needs reputation 5")
			local q2 = Queue.new(
				{ maxSize = 50, firstArrivalSeconds = 0, arrivalSeconds = 1, patienceSeconds = 1e9 },
				0,
				3
			)
			Queue.tick(q2, 40, 20, archetypes)
			T.truthy(string.find(ids(q2.waiting), "garage_duo"), "reachable at reputation 20")
		end)

		T.it("same seed, same queue (deterministic)", function()
			local a, b = Queue.new(CONFIG, 0, 99), Queue.new(CONFIG, 0, 99)
			Queue.tick(a, 60, 20, archetypes)
			Queue.tick(b, 60, 20, archetypes)
			T.eq(ids(a.waiting), ids(b.waiting))
		end)

		T.it("force picks the next archetype (tutorial)", function()
			local q = Queue.new(CONFIG, 0, 5)
			Queue.tick(q, 5, 0, archetypes, { force = "solo_acoustic" })
			T.eq(q.waiting[1].archetypeId, "solo_acoustic")
		end)

		T.it("clients past patience leave", function()
			local q = Queue.new(CONFIG, 0, 1)
			Queue.tick(q, 5, 0, archetypes)
			local r = Queue.tick(q, 125, 0, archetypes)
			T.eq(#r.left, 1)
			T.eq(r.left[1].id, 1)
		end)

		T.it("take and decline remove once; a second call fails", function()
			local q = Queue.new(CONFIG, 0, 1)
			Queue.tick(q, 30, 0, archetypes)
			local first, second = q.waiting[1].id, q.waiting[2].id
			T.truthy(Queue.take(q, first))
			T.falsy(Queue.take(q, first), "already taken")
			T.truthy(Queue.decline(q, second))
			T.falsy(Queue.decline(q, second))
			T.falsy(Queue.take(q, 999), "unknown id")
		end)
	end)

	T.describe("Session", function()
		T.it("full happy path finishes exactly once", function()
			local s = Session.new(1, "solo_acoustic", "garage_booth")
			T.truthy(Session.seat(s))
			T.truthy(Session.start(s, 10, 45))
			T.falsy(Session.finish(s, 54.9), "not before the end")
			T.near(Session.remaining(s, 30) :: number, 25)
			T.truthy(Session.finish(s, 55))
			T.falsy(Session.finish(s, 99), "never twice (no double pay)")
			T.eq(s.state, "done")
		end)

		T.it("illegal transitions are rejected", function()
			local s = Session.new(1, "x", "y")
			T.falsy(Session.start(s, 0, 45), "start before seat")
			T.falsy(Session.finish(s, 100), "finish before start")
			T.truthy(Session.seat(s))
			T.falsy(Session.seat(s), "seat twice")
			T.falsy(Session.start(s, 0, 0), "zero duration")
			T.falsy(Session.start(s, 0, 0 / 0), "NaN duration")
		end)

		T.it("leave works before done, never after", function()
			local s = Session.new(1, "x", "y")
			T.truthy(Session.leave(s))
			T.falsy(Session.leave(s))
			T.falsy(Session.seat(s), "a client who left can't be seated")
			local done = Session.new(2, "x", "y")
			Session.seat(done)
			Session.start(done, 0, 1)
			Session.finish(done, 1)
			T.falsy(Session.leave(done), "a finished session can't turn into a leave")
		end)
	end)
end
