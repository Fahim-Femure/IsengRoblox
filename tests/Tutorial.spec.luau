local Tutorial = require("../src/shared/tutorial/Tutorial")
local steps = require("../src/shared/config/tutorial")

local function progress()
	return { acks = {}, owned = {}, placed = {}, accepted = 0, ready = false, sessions = 0 }
end

local function currentId(p)
	local step = Tutorial.current(steps, p)
	return if step then step.id else "DONE"
end

return function(T)
	T.describe("Tutorial", function()
		T.it("walks the steps in order as progress is made", function()
			local p = progress()
			T.eq(currentId(p), "welcome")
			p.acks.welcome = true
			T.eq(currentId(p), "buy_guitar")
			p.owned.guitar_acoustic = 1
			T.eq(currentId(p), "place_guitar")
			p.placed.guitar_acoustic = 1
			T.eq(currentId(p), "accept_client")
			p.accepted = 1
			T.eq(currentId(p), "wire_up")
			p.ready = true
			T.eq(currentId(p), "first_session")
			p.sessions = 1
			T.eq(currentId(p), "DONE")
		end)

		T.it("the last step talks about the pay while the client plays", function()
			local last = steps[#steps]
			T.eq(Tutorial.textOf(last, false), last.text)
			T.eq(Tutorial.textOf(last, true), last.playingText)
			T.truthy(last.playingText)
			T.eq(Tutorial.textOf(steps[1], true), steps[1].text, "other steps keep their text")
		end)

		T.it("a returning player skips what they already did", function()
			local p = progress()
			p.acks.welcome = true
			p.owned.guitar_acoustic = 1
			p.placed.guitar_acoustic = 1
			p.accepted = 3
			p.sessions = 2
			T.eq(currentId(p), "DONE", "ready is implied once a session has finished")
		end)

		T.it("an earlier unmet step comes first even if later ones are met", function()
			local p = progress()
			p.acks.welcome = true
			p.accepted = 1
			T.eq(currentId(p), "buy_guitar")
		end)
	end)
end
