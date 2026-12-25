-- Free placement (D36): the rules of the room, and the way over the floor round the gear.
local FloorRoute = require("../src/shared/studio/FloorRoute")
local Layout = require("../src/shared/studio/Layout")
local devices = require("../src/shared/config/devices")
local decor = require("../src/shared/config/decor")
local economy = require("../src/shared/config/economy")
local studios = require("../src/shared/config/studios")

local booth = studios[1]
local W, D = booth.size[1], booth.size[2]

local function spot(x, z, r)
	return { x = x, z = z, r = r or 0 }
end

local function err(defId, s, others)
	return select(2, Layout.check(booth, defId, s, others or {}))
end

local function inside(point)
	return point.x >= Layout.WALL - 1e-6
		and point.x <= W - Layout.WALL + 1e-6
		and point.z >= Layout.WALL - 1e-6
		and point.z <= D - Layout.WALL + 1e-6
end

return function(T)
	T.describe("Layout.check", function()
		T.it("free floor is fine at any turn", function()
			for r = 0, 345, 15 do
				T.truthy(Layout.check(booth, "mic_dynamic", spot(9, 13, r), {}), "turn " .. r)
			end
		end)

		T.it("the room, the doorway and other gear are off limits", function()
			T.eq(err("mic_dynamic", spot(0.7, 12)), "OUT_OF_ROOM")
			T.eq(err("mic_dynamic", spot(-50, 12)), "OUT_OF_ROOM")
			T.eq(err("mic_dynamic", spot(W / 2, 4)), "BLOCKS_DOOR")
			local mic = { defId = "mic_dynamic", spot = spot(9, 13) }
			T.eq(err("mic_dynamic", spot(9.5, 13.5), { mic }), "OVERLAP")
			T.truthy(Layout.check(booth, "mic_dynamic", spot(9 + 2.4, 13), { mic }), "side by side")
		end)

		T.it("turning matters: a power strip fits lengthwise where it does not fit across", function()
			local left = { defId = "speaker_small", spot = spot(7, 13) }
			local right = { defId = "speaker_small", spot = spot(12, 13) }
			T.eq(err("power_strip_4", spot(9.3, 13, 0), { left, right }), "OVERLAP")
			T.truthy(Layout.check(booth, "power_strip_4", spot(9.3, 13, 90), { left, right }))
		end)

		T.it("gear may stand on a rug, but two rugs may not lie on each other", function()
			local rug = { defId = "rug_round", spot = spot(12, 14) }
			T.truthy(Layout.check(booth, "mic_dynamic", spot(12, 14), { rug }))
			T.eq(err("rug_round", spot(13, 14), { rug }), "OVERLAP")
			T.truthy(Layout.check(booth, "rug_round", spot(W / 2, 3.2), {}), "a rug may lie in the doorway")
		end)

		T.it("ports facing a wall keep room for a plug", function()
			local half, front = Layout.footprint("speaker_small")
			T.truthy(half > 0 and front > 0)
			local s = Layout.fit(booth, "speaker_small", spot(W, 12, 90)) -- faces the right wall
			T.truthy(s.x + front + 1 <= W - Layout.WALL + 1e-6, "room for the plug: " .. s.x)
			local back = Layout.fit(booth, "speaker_small", spot(W, 12, 270)) -- its back to that wall
			T.truthy(back.x > s.x, "closer to the wall with its back to it")
		end)
	end)

	T.describe("Layout.fit", function()
		T.it("always ends inside the room and passes its own check", function()
			local ids = {}
			for _, def in devices do
				table.insert(ids, def.id)
			end
			for _, def in decor do
				table.insert(ids, def.id)
			end
			for _, studio in studios do
				for _, id in ids do
					for r = 0, 345, 15 do
						for _, wish in { { -9, -9 }, { 99, 99 }, { 3.337, 11.119 }, { 20.013, 22.9 } } do
							local s = Layout.fit(studio, id, spot(wish[1], wish[2], r))
							local why = select(2, Layout.check(studio, id, s, {}))
							T.truthy(
								why == nil or why == "BLOCKS_DOOR" or why == "IN_WALL",
								id .. " " .. r .. " " .. tostring(why)
							)
						end
					end
				end
			end
		end)

		T.it("whole footprint stays between the walls", function()
			for r = 0, 345, 15 do
				local s = Layout.fit(booth, "amp_basic", spot(0, D, r))
				for _, corner in Layout.corners(Layout.box("amp_basic", s)) do
					T.truthy(inside(corner), "turn " .. r)
				end
			end
		end)

		T.it("turns go in steps", function()
			T.eq(Layout.fit(booth, "mic_dynamic", spot(9, 13, 52)).r, 45)
			T.eq(Layout.fit(booth, "mic_dynamic", spot(9, 13, -15)).r, 345)
			T.eq(Layout.fit(booth, "mic_dynamic", spot(9, 13, 359)).r, 0)
		end)

		T.it("a poster goes to the nearest wall and faces the room", function()
			local left = Layout.fit(booth, "poster_band", spot(2, 12))
			T.eq(left.r, 90)
			T.truthy(left.x < 1)
			local right = Layout.fit(booth, "poster_band", spot(W - 2, 12))
			T.eq(right.r, 270)
			local back = Layout.fit(booth, "poster_band", spot(12, D - 1))
			T.eq(back.r, 0)
			T.truthy(back.z > D - 1)
			T.truthy(Layout.facing(left.r).x > 0.99, "faces right, into the room")
		end)
	end)

	T.describe("Layout.nearest", function()
		T.it("keeps a good wish and finds the closest free spot otherwise", function()
			local mic = { defId = "mic_dynamic", spot = spot(9, 13) }
			local same = Layout.nearest(booth, "mic_dynamic", spot(15, 13), { mic })
			T.eq(same.x, 15)
			local other = Layout.nearest(booth, "mic_dynamic", spot(9, 13), { mic })
			T.truthy(Layout.check(booth, "mic_dynamic", other, { mic }))
			T.truthy(math.abs(other.x - 9) + math.abs(other.z - 13) < 4, "close to the wish")
		end)

		T.it("the first gear all fits in the Garage Booth, wherever it is dropped", function()
			local placed = {}
			for _, defId in economy.firstGear do
				local s = Layout.nearest(booth, defId, spot(W / 2, D / 2), placed)
				T.truthy(s, defId)
				table.insert(placed, { defId = defId, spot = s })
			end
		end)

		T.it("a full room says so", function()
			local placed = {}
			for _ = 1, 200 do
				local s = Layout.nearest(booth, "amp_basic", spot(12, 12), placed)
				if not s then
					T.truthy(#placed > 8, "many amps fit first")
					return
				end
				table.insert(placed, { defId = "amp_basic", spot = s })
			end
			T.truthy(false, "never full")
		end)
	end)

	T.describe("FloorRoute", function()
		local function box(x, z, half, depth)
			return { x = x, z = z, r = 0, half = half, front = depth, back = depth }
		end
		local function lengthOf(path)
			local total = 0
			for i = 2, #path do
				total += math.sqrt((path[i].x - path[i - 1].x) ^ 2 + (path[i].z - path[i - 1].z) ^ 2)
			end
			return total
		end

		T.it("is a straight line when nothing is in the way", function()
			local path = FloorRoute.find({ x = 0, z = 0 }, { x = 10, z = 0 }, { box(5, 5, 1, 1) }, 0.5)
			T.eq(#path, 2)
		end)

		T.it("goes round a box on the short side, keeping its distance", function()
			local path = FloorRoute.find({ x = 0, z = 0 }, { x = 10, z = 0 }, { box(5, 1, 1, 2) }, 0.5)
			T.eq(#path, 4)
			for i = 2, 3 do
				T.near(path[i].z, -1.5, 1e-6, "below the box")
			end
			T.truthy(lengthOf(path) < 11.5)
		end)

		T.it("finds a way between boxes and stays in the room", function()
			local boxes = { box(5, 3, 1, 3), box(5, 9, 1, 2) } -- a wall with a gap at z 6..7
			local bounds = { x0 = 0, z0 = 0, x1 = 10, z1 = 11 }
			local path = FloorRoute.find({ x = 1, z = 2 }, { x = 9, z = 2 }, boxes, 0.3, bounds)
			T.truthy(#path > 2, "goes round")
			for _, p in path do
				T.truthy(p.z >= 0 and p.z <= 11, "inside")
			end
			T.truthy(path[2].z > 6 and path[2].z < 7, "through the gap: " .. path[2].z)
		end)

		T.it("an end close to a box still gets a way out; one inside a box is let through", function()
			local path = FloorRoute.find({ x = 3.9, z = 0 }, { x = 9, z = 0 }, { box(5, 0, 1, 1) }, 0.5)
			T.truthy(#path > 2, "close to the box")
			local through = FloorRoute.find({ x = 5, z = 0 }, { x = 9, z = 0 }, { box(5, 0, 1, 1) }, 0.5)
			T.eq(#through, 2)
		end)

		T.it("turned boxes count as they stand", function()
			local turnedBox = { x = 5, z = 0, r = 45, half = 3, front = 0.3, back = 0.3 }
			local path = FloorRoute.find({ x = 0, z = 0 }, { x = 10, z = 0 }, { turnedBox }, 0.2)
			T.truthy(#path > 2, "goes round")
			T.truthy(lengthOf(path) < 12, "the short way")
		end)
	end)
end
