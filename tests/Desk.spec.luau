-- What the key of the client banner does next (D69).
local Desk = require("../src/shared/clients/Desk")

local function guest(studioId, state, score, eager)
	return { studioId = studioId, state = state, score = score or 60, goal = 55, eager = eager }
end

return function(T)
	T.describe("Desk", function()
		local function next_(guests, offers, helped)
			local n = Desk.next(guests, offers or {}, "garage", helped == true)
			if not n then
				return "nothing"
			end
			return n.kind .. " " .. (if n.offer then n.offer.id else n.guest.studioId)
		end
		local cheap, dear =
			{ id = 1, studioId = "garage", cash = 50 }, { id = 2, studioId = "practice", cash = 400 }

		T.it("nobody there and nobody waiting: nothing", function()
			T.eq(next_({}), "nothing")
		end)

		T.it("lets the one who pays most in, whatever studio they go to", function()
			T.eq(next_({}, { cheap, dear }), "offer 2")
			T.eq(next_({ guest("practice", "playing") }, { cheap }), "offer 1")
			T.eq(
				next_({ guest("garage", "playing") }, { dear }),
				"offer 2",
				"one plays here, another is free"
			)
		end)

		T.it("whoever is in the studio on the screen comes first", function()
			T.eq(next_({ guest("garage", "seated") }, { dear }), "here garage")
			T.eq(
				next_({ guest("practice", "seated"), guest("garage", "seated", 10) }, { dear }),
				"here garage"
			)
			T.eq(
				next_({ guest("garage", "waiting") }),
				"here garage",
				"the start can be asked for on their way in"
			)
		end)

		T.it("then those in the other studios: to start first, then where cables are missing", function()
			T.eq(next_({ guest("practice", "seated") }, { cheap }), "start practice")
			T.eq(next_({ guest("practice", "seated", 10) }, { cheap }), "go practice")
			T.eq(
				next_({
					guest("practice", "seated", 10),
					guest("band", "waiting"),
					guest("garage", "playing"),
				}),
				"start band"
			)
		end)

		T.it("with a technician nobody has to go anywhere for the cables", function()
			T.eq(next_({ guest("practice", "seated", 10) }, { cheap }, true), "offer 1")
			T.eq(next_({ guest("garage", "seated", 10) }, {}, true), "here garage")
		end)

		T.it("what was asked for already needs no second press", function()
			T.eq(next_({ guest("garage", "waiting", 60, true) }, { dear }), "offer 2")
			T.eq(next_({ guest("garage", "waiting", 60, true) }), "here garage", "it still says who comes")
			T.eq(next_({ guest("practice", "waiting", 60, true) }), "nothing")
		end)
	end)
end
