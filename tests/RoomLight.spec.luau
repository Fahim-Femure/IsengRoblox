-- The light of the studios (D61, D62): enough inside and no more, none of it outside, and never all at once.
local roblox = require("@lune/roblox")

local Offline = require("./lib/Offline")

local env = Offline.new()
local RoomLight = env.require("client/world/RoomLight")
local Shells = env.require("server/lib/Shells")
local Studios = env.require("shared/studio/Studios")

local function lampsOf(root)
	local list = {}
	for _, inst in root:GetDescendants() do
		if inst:IsA("Light") then
			table.insert(list, inst)
		end
	end
	return list
end

local function build(id)
	local kind = Studios.type(id)
	local root = roblox.Instance.new("Folder")
	root.Name = id
	Shells.build(roblox.CFrame.new(-kind.size[1], 0, 0), Studios.def(id), root)
	return root, kind
end

-- Roughly what arrives at a point: less with every stud. Walls do not stop it.
local function lightAt(lamps, at)
	local sum = 0
	for _, lamp in lamps do
		if lamp.Enabled then
			local away = (lamp.Parent.CFrame.Position - at).Magnitude
			sum += lamp.Brightness * math.max(0, 1 - away / lamp.Range)
		end
	end
	return sum
end

return function(T)
	T.describe("The light of the studios", function()
		T.it("no lamp shines while nobody is inside: it would go through the walls", function()
			for _, kind in Studios.types do
				local root = build(kind.id)
				local lamps = lampsOf(root)
				T.truthy(#lamps >= 4, kind.id)
				for x = -kind.size[1] - 6, 6, 6 do
					T.eq(lightAt(lamps, roblox.Vector3.new(x, 8, -2)), 0, kind.id)
				end
			end
		end)

		T.it("in a studio its own lamps come on, slowly, and go out behind the player", function()
			local garage, band = build("garage_booth"), build("band_room")
			local full = lampsOf(garage)[1].Brightness
			RoomLight.light(garage)
			RoomLight.step(0.05)
			local early = lampsOf(garage)[1].Brightness
			T.truthy(early > 0 and early < full / 10, "not at once")
			for _ = 1, 9 do
				RoomLight.step(0.05)
			end
			T.truthy(lampsOf(garage)[1].Brightness < full * 0.6, "still coming after half a second")
			for _ = 1, 100 do
				RoomLight.step(0.05)
			end
			for _, lamp in lampsOf(garage) do
				T.eq(lamp.Enabled, true)
				T.near(lamp.Brightness, full, 1e-6)
			end
			RoomLight.light(band)
			for _ = 1, 100 do
				RoomLight.step(0.05)
			end
			for _, lamp in lampsOf(garage) do
				T.eq(lamp.Enabled, false)
				T.near(lamp.Brightness, full, 1e-6, "ready for the next time")
			end
			for _, lamp in lampsOf(band) do
				T.eq(lamp.Enabled, true)
			end
			RoomLight.light(nil)
			for _ = 1, 100 do
				RoomLight.step(0.05)
			end
			T.eq(lampsOf(band)[1].Enabled, false)
		end)

		T.it("with the roof out of the way the sun shines in, so the lamps go down to half", function()
			local garage = build("garage_booth")
			local full = lampsOf(garage)[1].Brightness
			RoomLight.light(garage, true)
			for _ = 1, 100 do
				RoomLight.step(0.05)
			end
			T.near(lampsOf(garage)[1].Brightness, full / 2, 1e-6)
			RoomLight.light(garage, false)
			for _ = 1, 100 do
				RoomLight.step(0.05)
			end
			T.near(lampsOf(garage)[1].Brightness, full, 1e-6)
			RoomLight.light(nil)
			for _ = 1, 100 do
				RoomLight.step(0.05)
			end
			T.near(lampsOf(garage)[1].Brightness, full, 1e-6, "ready for the next time")
		end)

		T.it("no strip in a room is so bright that it glares", function()
			for _, kind in Studios.types do
				local root = build(kind.id)
				for _, p in root:GetDescendants() do
					if p:IsA("BasePart") and p.Material == roblox.Enum.Material.Neon then
						local c = p.Color
						local bright = 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
						T.truthy(bright < 0.76, string.format("%s %s: %.2f", kind.id, p.Name, bright))
					end
				end
			end
		end)

		T.it("inside is the floor and the doorstep, not the yard and not the roof", function()
			local size = roblox.Vector3.new(36, 0.25, 32)
			local function at(x, y, z)
				return RoomLight.isIn(roblox.Vector3.new(x, y, z), size, 15)
			end
			T.truthy(at(0, 3, 0) and at(17, 3, 15) and at(0, 3, -18))
			T.falsy(at(0, 3, -24) or at(30, 3, 0) or at(0, 25, 0))
		end)

		-- In the middle of a room it was about 0.5 before D59, and nobody called that glaring; 1.1 to 1.3 hurt.
		T.it("inside it is even, not dark and not glaring", function()
			for _, kind in Studios.types do
				local root = build(kind.id)
				local lamps = lampsOf(root)
				T.truthy(#lamps <= 8, kind.id .. ": " .. #lamps .. " lamps")
				for _, lamp in lamps do
					T.truthy(lamp.Range <= 60, "Roblox has no more")
					lamp.Enabled = true
				end
				local w, d = kind.size[1], kind.size[2]
				local low, high = math.huge, 0
				for x = 1.5, w - 1.5, 3 do
					for z = 1.5, d - 1.5, 3 do
						local sum = lightAt(lamps, roblox.Vector3.new(x - w, 3, z))
						low, high = math.min(low, sum), math.max(high, sum)
					end
				end
				local words = string.format("%s: %.2f to %.2f", kind.id, low, high)
				T.truthy(low > 0.25, words)
				T.truthy(high < 0.6 and high < low * 2.1, words)
			end
		end)
	end)
end
