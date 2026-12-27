-- The building of the Music Store (D73): it fits the rooms of config/store, leaves the doors free, keeps the way in for
-- writing and light, and is made of what a phone can take.
local roblox = require("@lune/roblox")

local Offline = require("./lib/Offline")
local store = require("../src/shared/config/store")

return function(T)
	T.describe("The Music Store", function()
		local env = Offline.new()
		local StoreCase = env.require("server/lib/StoreCase")
		local folder = roblox.Instance.new("Folder")
		-- In lot coordinates: x to the right as seen from the street, z away from it.
		StoreCase.build(roblox.CFrame.new(0, 0, 0), folder)
		local parts = Offline.parts(folder)
		local b = store.building

		-- The corners of a part in the lot.
		local function box(p)
			local a, s = p.at, p.size
			local function reach(row)
				return (math.abs(a[row]) * s[1] + math.abs(a[row + 1]) * s[2] + math.abs(a[row + 2]) * s[3])
					/ 2
			end
			local x, z = b.x0 - a[1], b.z0 + a[3]
			local rx, ry, rz = reach(4), reach(7), reach(10)
			return x - rx, x + rx, a[2] - ry, a[2] + ry, z - rz, z + rz
		end

		T.it("is as long and as wide as the rooms are", function()
			T.eq(StoreCase.SIZE[1], b.x1 - b.x0)
			T.eq(StoreCase.SIZE[2], b.z1 - b.z0, "change D in art/music-store/store.py")
			T.eq(StoreCase.SIZE[3], store.hall.height)
		end)

		T.it("nothing stands in the door, in the way to the hall or in the rooms", function()
			local free = {
				{ "the door", 26.3, 37.7, 0.2, 9.5, 14, 18.5 },
				{ "the way to the hall", store.doorway[1] + 0.3, store.doorway[2] - 0.3, 0.2, 9.7, 58, 61 },
				{ "the shop", b.x0 + 2, b.x1 - 2, 0.3, 9, 20, 57 },
				{ "the hall", b.x0 + 2, b.x1 - 2, 0.3, 9, 62, b.z1 - 2 },
			}
			for _, p in parts do
				local x0, x1, y0, y1, z0, z1 = box(p)
				for _, f in free do
					local clear = x1 <= f[2]
						or x0 >= f[3]
						or y1 <= f[4]
						or y0 >= f[5]
						or z1 <= f[6]
						or z0 >= f[7]
					T.truthy(
						clear or p.clear == 1,
						string.format("%s in %s at %.1f %.1f %.1f", p.name, f[1], x0, y0, z0)
					)
				end
			end
		end)

		T.it("its walls stop everybody, and nothing thin does", function()
			local solid = 0
			for _, p in parts do
				if p.solid then
					solid += 1
					T.truthy(p.size[1] * p.size[2] * p.size[3] >= 8, p.name)
				end
			end
			T.eq(solid, 23)
		end)

		T.it("only the outline and the strings shine, and the lamps stay with the guitar", function()
			local lamps = 0
			for _, inst in folder:GetDescendants() do
				if inst:IsA("BasePart") then
					local neon = inst.Material.Name == "Neon"
					T.falsy(neon and (inst.Name == "StoreWall" or inst.Name == "StoreLid"), inst.Name)
					T.truthy(inst.Material.Name ~= "Glass", "Roblox draws no writing behind it (D1)")
					if inst.Name == "SignGlow" or inst.Name == "SignGuitar" or inst.Name == "StoreLid" then
						T.falsy(inst.CastShadow or inst.CanCollide, inst.Name)
					end
				elseif inst:IsA("PointLight") then
					lamps += 1
					T.truthy(inst.Range <= 20 and not inst.Shadows and inst.Brightness <= 2)
				end
			end
			T.eq(lamps, 11)
		end)

		T.it(
			"has a line for the light round the guitar, inside its sheet and short enough for a Path2D",
			function()
				local sheet = folder:FindFirstChild("StoreHalo")
				T.truthy(sheet and sheet.Transparency == 1)
				local n = 0
				for x, y in string.gmatch(sheet:GetAttribute("Halo"), "(%S+) (%S+)") do
					n += 1
					x, y = tonumber(x), tonumber(y)
					T.truthy(x > 0.03 and x < 0.97 and y > 0.03 and y < 0.97, x .. " " .. y)
				end
				T.truthy(n > 20 and n <= 100, n .. " points")
			end
		)

		T.it("says what it is, and where the case has been", function()
			local seen, sheets = {}, 0
			for _, inst in folder:GetDescendants() do
				if inst:IsA("TextLabel") then
					seen[inst.Text] = true
					T.truthy(math.abs(inst.Rotation) < 15, inst.Text .. " can be read: " .. inst.Rotation)
				elseif inst.Name == "StoreText" then
					sheets += 1
				end
			end
			for _, text in { "MUSIC STORE", "ROCK CITY", "JAZZ CITY", "ELECTRO CITY", "POP CITY" } do
				T.truthy(seen[text], text)
			end
			T.eq(sheets, 4, "one sheet for each side: parts are few")
		end)
	end)
end
