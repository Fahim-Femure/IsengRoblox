--!strict
-- Tells a click of the right mouse button from a drag with it, which turns the view. The mouse may be locked in place
-- while it turns the camera, so how far it went is added up from its steps.
local MOST_MOVE = 8 -- pixels
local MOST_SECONDS = 0.35

export type RightClick = {
	press: (now: number) -> (),
	move: (by: number) -> (),
	release: (now: number) -> boolean, -- it was a click
}

local RightClick = {}

function RightClick.new(): RightClick
	local since: number? = nil
	local way = 0
	return {
		press = function(now)
			since, way = now, 0
		end,
		move = function(by)
			way += by
		end,
		release = function(now)
			local began = since
			since = nil
			return began ~= nil and now - began <= MOST_SECONDS and way <= MOST_MOVE
		end,
	}
end

return RightClick
