--!strict
-- Where a camera must stand so that given points just fill the free part of the screen (D36). Plain
-- math in the camera's own axes: x right, y up, d ahead.
export type Point = { x: number, y: number, d: number }

-- The free part of the screen as slopes seen from the lens: a point at (x, y, d) shows at x/d, y/d.
export type Window = { left: number, right: number, bottom: number, top: number }

local FitView = {}

-- How far the camera must stand back for one axis, and between which positions it may then stand.
local function axis(points: { Point }, name: string, low: number, high: number): (number, (number) -> number)
	local most, least = -math.huge, math.huge
	for _, p in points do
		local v = (p :: any)[name]
		most, least = math.max(most, v - high * p.d), math.min(least, v - low * p.d)
	end
	return (most - least) / (high - low),
		function(back: number): number
			return ((most - high * back) + (least - low * back)) / 2
		end
end

-- Camera position (x, y) and how far behind the origin it stands, at least `minBack`.
function FitView.fit(points: { Point }, window: Window, minBack: number): (number, number, number)
	local backX, atX = axis(points, "x", window.left, window.right)
	local backY, atY = axis(points, "y", window.bottom, window.top)
	local back = math.max(minBack, backX, backY)
	return atX(back), atY(back), back
end

return FitView
