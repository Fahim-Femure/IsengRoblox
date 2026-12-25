local Tutorial = require("../src/shared/tutorial/Tutorial")
local economy = require("../src/shared/config/economy")
local steps = require("../src/shared/config/tutorial")

local function progress()
	return {
		claimed = false,
		built = false,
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

return function(T)
	T.describe("Tutorial", function()
		T.it("walks the steps in order as progress is made", function()
			local p = progress()
			T.eq(currentId(p), "claim_plot")
			p.claimed = true
			T.eq(currentId(p), "build_studio")
			p.built = true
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

		T.it("steps about a list count how far the player is", function()
			local p = progress()
			p.claimed, p.built = true, true
			local step = Tutorial.current(steps, p)
			local done, of = Tutorial.count(step, p)
			T.eq(done, 0)
			T.eq(of, 5)
			p.owned.mic_dynamic = 2 -- a second copy is not another item of the list
			p.owned.poster_band = 1
			T.eq((Tutorial.count(step, p)), 1)
			T.eq((Tutorial.count(steps[1], p)), nil, "nothing to count")
		end)

		T.it("only placing the gear can be handed over with a button", function()
			for _, step in steps do
				T.eq(step.button, if step.id == "place_gear" then "Set up" else nil, step.id)
			end
		end)

		T.it("a returning player skips what they already did", function()
			local p = progress()
			p.claimed, p.built = true, true
			for _, defId in economy.firstGear do
				p.owned[defId], p.placed[defId] = 1, 1
			end
			p.accepted = 3
			p.sessions = 2
			T.eq(currentId(p), "DONE", "ready is implied once a session has finished")
		end)

		T.it("an earlier unmet step comes first even if later ones are met", function()
			local p = progress()
			p.claimed, p.built = true, true
			p.accepted = 1
			T.eq(currentId(p), "buy_gear")
		end)
	end)
end
