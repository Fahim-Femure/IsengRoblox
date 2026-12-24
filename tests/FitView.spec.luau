-- The wiring camera's framing: every point lands inside the free part of the screen.
local FitView = require("../src/shared/ui/FitView")

return function(T)
	T.describe("FitView", function()
		local points = {
			{ x = -8, y = 0, d = 3 },
			{ x = 9, y = 1, d = 4 },
			{ x = 2, y = 6, d = -2 },
			{ x = -1, y = -5, d = 7 },
		}

		local function shown(window, minBack)
			local cx, cy, back = FitView.fit(points, window, minBack)
			local box = { left = math.huge, right = -math.huge, bottom = math.huge, top = -math.huge }
			for _, p in points do
				local d = p.d + back
				T.truthy(d > 0, "in front of the lens")
				local x, y = (p.x - cx) / d, (p.y - cy) / d
				box.left, box.right = math.min(box.left, x), math.max(box.right, x)
				box.bottom, box.top = math.min(box.bottom, y), math.max(box.top, y)
			end
			return box, back
		end

		T.it("fills the window on its tighter side and never spills over", function()
			local window = { left = -0.3, right = 0.7, bottom = -0.2, top = 0.35 } -- off centre
			local box = shown(window, 1)
			local e = 1e-6
			T.truthy(box.left >= window.left - e and box.right <= window.right + e, "across")
			T.truthy(box.bottom >= window.bottom - e and box.top <= window.top + e, "up")
			local fillsX = math.abs((box.right - box.left) - 1) < 0.02
			local fillsY = math.abs((box.top - box.bottom) - 0.55) < 0.02
			T.truthy(fillsX or fillsY, "one side is filled")
		end)

		T.it("keeps its distance from a single point and centres it", function()
			local window = { left = 0, right = 0.4, bottom = -0.1, top = 0.1 }
			local cx, cy, back = FitView.fit({ { x = 1, y = 2, d = 0 } }, window, 10)
			T.eq(back, 10)
			T.near((1 - cx) / 10, 0.2)
			T.near((2 - cy) / 10, 0)
		end)
	end)
end
