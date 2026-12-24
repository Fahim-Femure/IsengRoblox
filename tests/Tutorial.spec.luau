local Tutorial = require("../src/shared/tutorial/Tutorial")
local economy = require("../src/shared/config/economy")
local steps = require("../src/shared/config/tutorial")

local function progress()
	return {
		claimed = false,
		owned = {},
		placed = {},
		accepted = 0,
		ready = false,
		sessions = 0,
	}
end

local function currentId(p)
	local step = Tutorial.current(steps, p)
	return if step then step.id else "DONE"
end

local function text(p)
	local step = Tutorial.current(steps, p)
	return Tutorial.textOf(step, false, p)
end

return function(T)
	T.describe("Tutorial", function()
		T.it("walks the steps in order as progress is made", function()
			local p = progress()
			T.eq(currentId(p), "claim_plot")
			p.claimed = true
			T.eq(currentId(p), "buy_gear")
			for _, defId in economy.firstGear do
				T.eq(currentId(p), "buy_gear", "still missing " .. defId)
				p.owned[defId] = 1
			end
			for _, defId in economy.firstGear do
				T.eq(currentId(p), "place_gear", "not placed yet: " .. defId)
				p.placed[defId] = 1
			end
			T.eq(currentId(p), "accept_client")
			p.accepted = 1
			T.eq(currentId(p), "wire_up")
			p.ready = true
			T.eq(currentId(p), "first_session")
			p.sessions = 1
			T.eq(currentId(p), "DONE")
		end)

		T.it("steps about a list show how far the player is", function()
			local p = progress()
			p.claimed = true
			T.eq(string.sub(text(p), -5), "(0/5)")
			p.owned.mic_dynamic = 2 -- a second copy is not another item of the list
			p.owned.poster_band = 1
			T.eq(string.sub(text(p), -5), "(1/5)")
		end)

		T.it("only placing the gear can be handed over with a button", function()
			for _, step in steps do
				T.eq(step.button, if step.id == "place_gear" then "Set up" else nil, step.id)
			end
		end)

		T.it("the last step talks about the pay while the client plays", function()
			local p = progress()
			local last = steps[#steps]
			T.eq(Tutorial.textOf(last, false, p), last.text)
			T.eq(Tutorial.textOf(last, true, p), last.playingText)
			T.truthy(last.playingText)
			T.eq(Tutorial.textOf(steps[1], true, p), steps[1].text, "other steps keep their text")
		end)

		T.it("a returning player skips what they already did", function()
			local p = progress()
			p.claimed = true
			for _, defId in economy.firstGear do
				p.owned[defId], p.placed[defId] = 1, 1
			end
			p.accepted = 3
			p.sessions = 2
			T.eq(currentId(p), "DONE", "ready is implied once a session has finished")
		end)

		T.it("an earlier unmet step comes first even if later ones are met", function()
			local p = progress()
			p.claimed = true
			p.accepted = 1
			T.eq(currentId(p), "buy_gear")
		end)
	end)
end
