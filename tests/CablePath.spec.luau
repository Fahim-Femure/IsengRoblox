-- The line a cable follows on the floor between two plugs, and in the player's hand.
local CablePath = require("../src/shared/signal/CablePath")
local Layout = require("../src/shared/studio/Layout")

local FLOOR = 0.1
local STREET = { x = 0, y = 0, z = -1 } -- plugs point to the street
local ROOM = { x0 = 0.7, z0 = 0.7, x1 = 23.3, z1 = 23.3 }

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
			T.truthy(distance(q, points[i - 1]) < 30, name .. " stays in the room")
		end
	end
end

return function(T)
	-- The cable of a device: where it leaves the plug in one of its ports, and which way that points.
	local function plugOf(defId, spot)
		local f = Layout.facing(spot.r)
		local _, front = Layout.footprint(defId)
		local out = front + 1
		return p(spot.x + f.x * out, 0.6, spot.z + f.z * out), p(f.x, 0, f.z)
	end

	local function touches(q, box)
		local dot = { x = q.x, z = q.z, r = 0, half = 0.05, front = 0.05, back = 0.05 }
		return Layout.overlaps(dot, box)
	end

	T.describe("CablePath.plugged", function()
		local mic = { defId = "mic_dynamic", spot = { x = 6, z = 12, r = 0 } }
		local mixer = { defId = "mixer_2ch", spot = { x = 6, z = 19, r = 0 } } -- straight behind the mic
		local amp = { defId = "amp_basic", spot = { x = 12, z = 14, r = 90 } }
		local speaker = { defId = "speaker_small", spot = { x = 20, z = 14, r = 270 } }
		local boxes = Layout.obstacles({ mic, mixer, amp, speaker })

		T.it("lies on the floor and goes round all the gear, in every lane", function()
			for lane = 0, 7 do
				for _, pair in { { mic, mixer }, { mixer, speaker }, { mic, speaker }, { amp, mixer } } do
					local a, aDir = plugOf(pair[1].defId, pair[1].spot)
					local b, bDir = plugOf(pair[2].defId, pair[2].spot)
					local points = CablePath.plugged(a, aDir, b, bDir, FLOOR, lane, boxes, ROOM)
					local name = pair[1].defId .. " to " .. pair[2].defId .. " lane " .. lane
					checkLine(T, points, a, b, name)
					T.near(lowest(points), FLOOR, 1e-6, name .. " lies on the floor")
					for i = 2, #points do
						for t = 0, 1, 0.1 do
							local q = points[i - 1]
							local r = points[i]
							local at = p(q.x + (r.x - q.x) * t, 0, q.z + (r.z - q.z) * t)
							for index, box in boxes do
								T.falsy(touches(at, box), name .. " runs into box " .. index)
							end
						end
					end
				end
			end
		end)

		T.it("lanes lie beside each other", function()
			local a, aDir = plugOf(mic.defId, mic.spot)
			local b, bDir = plugOf(mixer.defId, mixer.spot)
			local function side(lane)
				local x = -math.huge
				for _, q in CablePath.plugged(a, aDir, b, bDir, FLOOR, lane, boxes, ROOM) do
					x = math.max(x, math.abs(q.x - 6))
				end
				return x
			end
			T.truthy(side(1) > side(0) + 0.1 and side(2) > side(1) + 0.1, "further out per lane")
		end)

		T.it("works for neighbours, long runs, the same spot and plugs against a wall", function()
			local a = p(8, 2.1, 18)
			for _, b in { p(12, 1, 20), p(21, 2.1, 18), p(8.4, 2.1, 18), p(8, 2.1, 18), p(23, 1, 5) } do
				local points = CablePath.plugged(a, STREET, b, p(1, 0, 0), FLOOR, 1, {}, ROOM)
				checkLine(T, points, a, b, "cable")
				for i = 2, #points - 1 do
					T.truthy(points[i].x < 23.4, "stays inside the wall")
				end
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
