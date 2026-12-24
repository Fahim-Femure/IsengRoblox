-- The line a cable follows on the floor between two plugs, and in the player's hand.
local CablePath = require("../src/shared/signal/CablePath")

local FLOOR = 0.1
local STREET = { x = 0, y = 0, z = -1 } -- plugs point to the street

local function p(x, y, z)
	return { x = x, y = y, z = z }
end

local function distance(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

local function lowest(points)
	local y = math.huge
	for _, q in points do
		y = math.min(y, q.y)
	end
	return y
end

local function checkLine(T, points, a, b, name)
	T.near(distance(points[1], a), 0, 1e-6, name .. " starts at the first plug")
	T.near(distance(points[#points], b), 0, 1e-6, name .. " ends at the second plug")
	for i, q in points do
		T.truthy(q.x == q.x and q.y == q.y and q.z == q.z, name .. " is finite")
		T.truthy(q.y >= FLOOR - 1e-6, name .. " never goes through the floor")
		if i > 1 then
			T.truthy(distance(q, points[i - 1]) < 2.5, name .. " has no long straight jumps")
		end
	end
end

return function(T)
	T.describe("CablePath.plugged", function()
		T.it("runs along the floor from the mic to the mixer behind it", function()
			local mic, mixer = p(6, 0.8, 12), p(8, 2.1, 18)
			local points = CablePath.plugged(mic, STREET, mixer, STREET, FLOOR, 0.6)
			checkLine(T, points, mic, mixer, "mic cable")
			T.near(lowest(points), FLOOR, 1e-6, "it lies on the floor")
		end)

		T.it("goes round the device it comes from, not through it", function()
			local mic, mixer = p(6, 0.8, 12), p(6, 2.1, 18) -- straight behind the mic
			for _, slack in { 0.6, -0.6 } do
				for _, q in CablePath.plugged(mic, STREET, mixer, STREET, FLOOR, slack) do
					if q.z > 12.4 and q.z < 13.8 then
						T.truthy(math.abs(q.x - 6) > 1.2, "beside the stand, at x " .. q.x)
					end
				end
			end
		end)

		T.it("works for neighbours, long runs and even the same spot", function()
			local a = p(8, 2.1, 18)
			for _, b in { p(12, 1, 20), p(21, 2.1, 18), p(8.4, 2.1, 18), p(8, 2.1, 18) } do
				checkLine(T, CablePath.plugged(a, STREET, b, STREET, FLOOR, 0.5), a, b, "cable")
			end
		end)
	end)

	T.describe("CablePath.inHand", function()
		T.it("sags between the plug and the hand, and rests on the floor", function()
			local a, tip = p(6, 0.8, 12), p(12, 1.5, 15)
			local points = CablePath.inHand(a, tip, FLOOR)
			checkLine(T, points, a, tip, "cable in hand")
			T.truthy(lowest(points) < 0.8, "it hangs lower than both ends")
		end)

		T.it("a tip at the plug is fine", function()
			local a = p(1, 1, 1)
			checkLine(T, CablePath.inHand(a, a, FLOOR), a, a, "no length")
		end)
	end)
end
