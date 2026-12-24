local Sprint = require("../src/shared/move/Sprint")
local config = require("../src/shared/config/movement")

local function input(changes)
	local base = { moving = true, key = false, touch = false, push = 1, allowed = true }
	for key, value in changes do
		base[key] = value
	end
	return base
end

-- The speed after `seconds` of this input at 60 frames a second.
local function after(state, seconds, changes)
	for _ = 1, seconds * 60 do
		Sprint.step(state, input(changes), 1 / 60)
	end
	return Sprint.speed(state)
end

return function(T)
	T.describe("Sprint", function()
		T.it("walks at Roblox's own speed until the key is down", function()
			local s = Sprint.new()
			T.eq(after(s, 2, {}), config.walk)
			local early = after(s, 0.1, { key = true })
			T.truthy(early > config.walk and early < config.sprint, "gets faster bit by bit")
			T.eq(after(s, 2, { key = true }), config.sprint)
			T.eq(after(s, 2, {}), config.walk)
			T.eq(Sprint.view(s), config.fieldOfView)
		end)

		T.it("not on the spot, and not with busy hands", function()
			local s = Sprint.new()
			T.eq(after(s, 2, { key = true, moving = false, push = 0 }), config.walk)
			T.eq(after(s, 2, { key = true, allowed = false }), config.walk)
		end)

		T.it("a thumb at the edge of the stick runs after a moment", function()
			local s = Sprint.new()
			T.eq(after(s, config.touchSeconds - 0.1, { touch = true }), config.walk)
			T.eq(after(s, 2, { touch = true }), config.sprint)
			T.eq(after(s, 2, { touch = true, push = 0.6 }), config.walk)
			T.eq(after(s, 5, { touch = false }), config.walk)
		end)
	end)
end
