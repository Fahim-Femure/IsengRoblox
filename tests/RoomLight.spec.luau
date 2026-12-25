-- The light of the studios (D61): bright enough inside, and none of it outside.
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
			T.truthy(early > 0 and early < full / 2, "not at once")
			for _ = 1, 60 do
				RoomLight.step(0.05)
			end
			for _, lamp in lampsOf(garage) do
				T.eq(lamp.Enabled, true)
				T.near(lamp.Brightness, full, 1e-6)
			end
			RoomLight.light(band)
			for _ = 1, 60 do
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
			for _ = 1, 60 do
				RoomLight.step(0.05)
			end
			T.eq(lampsOf(band)[1].Enabled, false)
		end)

		T.it("inside is the floor and the doorstep, not the yard and not the roof", function()
			local size = roblox.Vector3.new(36, 0.25, 32)
			local function at(x, y, z)
				return RoomLight.isIn(roblox.Vector3.new(x, y, z), size, 15)
			end
			T.truthy(at(0, 3, 0) and at(17, 3, 15) and at(0, 3, -18))
			T.falsy(at(0, 3, -24) or at(30, 3, 0) or at(0, 25, 0))
		end)

		T.it("inside it is even, and not glaring", function()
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
				T.truthy(low > 0.7, words)
				T.truthy(high < 1.55 and high < low * 2.1, words)
			end
		end)
	end)
end
