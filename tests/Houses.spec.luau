-- The outside of the five studios (D60, the page "Gedung Studio" in Figma): each is a giant piece of studio gear, in the
-- colours of the town, with nothing that flickers, nothing in the way of the door and nothing in a neighbour.
local roblox = require("@lune/roblox")

local Offline = require("./lib/Offline")

local env = Offline.new()
local Shells = env.require("server/lib/Shells")
local Studios = env.require("shared/studio/Studios")
local plot = env.require("shared/config/plot")
local ports = env.require("shared/config/portStyles")
local town = env.require("shared/config/town")

local GROUND = env.require("server/lib/Blocks").GROUND
local OUTSIDE = { Walls = true, Front = true, Roof = true }
local V = roblox.Vector3

local function hexOf(p)
	local function byte(share)
		return string.format("%02X", math.round(share * 255))
	end
	return "#" .. byte(p.color[1]) .. byte(p.color[2]) .. byte(p.color[3])
end

-- The studio `id` with its parts, each with its place; x runs from -w to 0, as in the plot's frame.
local function build(id, name)
	local kind = Studios.type(id)
	local def = table.clone(Studios.def(id))
	def.displayName = name or def.displayName
	local root = roblox.Instance.new("Folder")
	Shells.build(roblox.CFrame.new(-kind.size[1], 0, 0), def, root)
	local parts = {}
	for _, p in Offline.parts(root) do
		p.cf = roblox.CFrame.new(table.unpack(p.at))
		p.half = V.new(p.size[1] / 2, p.size[2] / 2, p.size[3] / 2)
		table.insert(parts, p)
	end
	return parts, kind.size[1], kind.size[2], root
end

-- Whether a point lies in a part, in its real shape; `grow`: this much around it as well.
local function holds(p, at, grow)
	local g = grow or 0
	local on = p.cf:PointToObjectSpace(at)
	if math.abs(on.X) >= p.half.X + g or math.abs(on.Y) >= p.half.Y + g or math.abs(on.Z) >= p.half.Z + g then
		return false
	elseif p.shape == "Cylinder" then
		return math.sqrt(on.Y ^ 2 + on.Z ^ 2) < p.half.Y + g
	elseif p.shape == "Ball" then
		return on.Magnitude < p.half.X + g
	elseif p.shape == "WedgePart" then
		return on.Y / p.half.Y < on.Z / p.half.Z
	end
	return true
end

return function(T)
	T.describe("The outside of a studio", function()
		T.it("is in the colours of the town, without textures and without the colour of a socket", function()
			local palette = { ["#B9844F"] = true, ["#A9D3DC"] = true } -- oak, and the glass of the windows
			for _, value in town.colors do
				palette[value] = true
			end
			for id, style in ports.styles do
				local c = style.color
				T.falsy(palette[string.format("#%02X%02X%02X", c[1], c[2], c[3])], id)
			end
			for _, kind in Studios.types do
				local parts, w, d = build(kind.id)
				local ceiling = GROUND + plot.studios[kind.id].height + 0.31
				for _, p in parts do
					if OUTSIDE[p.group] and p.clear < 1 then
						-- What the room sees of the walls and the ceiling keeps its own colours (lib/Shells).
						local on = p.cf.Position
						local inside = on.X > -w + 0.21 and on.X < -0.21 and on.Z > 0.6 and on.Z < d - 0.21
						if not (inside and on.Y < ceiling) then
							T.truthy(palette[hexOf(p)], kind.id .. " " .. p.group .. " " .. hexOf(p))
							T.truthy(
								p.material == "SmoothPlastic" or p.material == "Neon" or p.material == "Glass",
								kind.id .. " " .. p.material
							)
						end
						if p.material == "Glass" then
							T.eq(p.group, "Front", "glass only in the windows")
						end
					end
				end
			end
		end)

		T.it("does not glare: only a small amber or red pilot lamp glows on the street", function()
			for _, kind in Studios.types do
				local parts, w, d = build(kind.id)
				local ceiling = GROUND + plot.studios[kind.id].height
				local glowing = 0
				for _, p in parts do
					local on = p.cf.Position
					local inside = on.X > -w and on.X < 0 and on.Z > 0.6 and on.Z < d and on.Y < ceiling
					if OUTSIDE[p.group] and p.material == "Neon" and not inside then
						glowing += 1
						local hex = hexOf(p)
						T.truthy(hex == town.colors.amber or hex == town.colors.tomato, kind.id .. " " .. hex)
						T.truthy(math.max(p.size[1], p.size[2], p.size[3]) <= 3, kind.id .. ": a large one")
					end
				end
				T.truthy(glowing <= 2, kind.id .. ": " .. glowing .. " glow")
			end
		end)

		T.it("stays off its neighbours and the path, and out of the door", function()
			for _, kind in Studios.types do
				local parts, w, d = build(kind.id)
				for _, p in parts do
					if not OUTSIDE[p.group] then
						continue
					end
					local cf = p.cf
					local function reach(axis)
						return math.abs(cf.RightVector[axis]) * p.half.X
							+ math.abs(cf.UpVector[axis]) * p.half.Y
							+ math.abs(cf.LookVector[axis]) * p.half.Z
					end
					local x, z = reach("X"), reach("Z")
					local words = string.format("%s: %s at %s", kind.id, hexOf(p), tostring(cf.Position))
					T.truthy(cf.X + x < 1 and cf.X - x > -w - 1, words) -- studios stand 2 studs apart
					T.truthy(cf.Z + z < d + 1, words)
					T.truthy(cf.Z - z > -3.5, words)
					T.truthy(cf.Y - reach("Y") > GROUND - 1e-3, words .. " under the ground")
					-- The way in, higher than a player.
					for dx = -3.6, 3.6, 0.6 do
						for _, y in { 0.7, 3, 5.4, 7 } do
							for _, at in { -3, -2, -1, -0.4, 0.3 } do
								T.falsy(holds(p, V.new(-w / 2 + dx, GROUND + y, at)), words .. " in the door")
							end
						end
					end
					-- The sign with the style hangs over the door (Shells.SIGN): nothing in front of it.
					for dx = -4.3, 4.3, 0.5 do
						for y = Shells.SIGN.low + 0.1, Shells.SIGN.high - 0.1, 0.4 do
							for _, at in { -0.3, -0.5, -0.9, -1.4 } do
								T.falsy(holds(p, V.new(-w / 2 + dx, y, at)), words .. " in front of the sign")
							end
						end
					end
				end
			end
		end)

		T.it("has its name on it, with its number if there is more than one", function()
			for _, kind in Studios.types do
				local name = Studios.def(kind.id).displayName
				local _, _, _, root = build(kind.id, name .. " 3")
				local words = {}
				for _, group in { "Front", "Roof" } do
					for _, inst in root:FindFirstChild(group):GetDescendants() do
						if inst:IsA("TextLabel") then
							table.insert(words, { text = inst.Text, y = inst.Position.Y.Scale })
						end
					end
				end
				table.sort(words, function(a, b)
					return a.y < b.y
				end)
				local text = ""
				for i, word in words do
					text ..= (if i > 1 then " " else "") .. word.text
				end
				T.eq(text, string.upper(name) .. " 3")
			end
		end)

		T.it("what it earns hangs at the top of the doorway, clear of everything", function()
			for _, kind in Studios.types do
				local parts, w, _, root = build(kind.id)
				local gui = root:FindFirstChild("StudioFloor"):FindFirstChild("Income")
				T.eq(gui.AlwaysOnTop, false, "not through the house")
				local at = root:FindFirstChild("StudioFloor").CFrame * gui.Adornee.CFrame.Position
				T.near(at.X, -w / 2, 1e-3)
				T.truthy(at.Z < 0, "before the front")
				local high = gui.Size.Y.Scale / 2
				T.truthy(at.Y + high < Shells.SIGN.low, "under the sign with the style")
				T.truthy(at.Y - high > GROUND + 7, "over the heads")
				for dx = -3.6, 3.6, 0.6 do
					for _, y in { -high, 0, high } do
						for z = 0, 3 do -- also not from in front
							for _, p in parts do
								T.falsy(holds(p, at + V.new(dx, y, -z * 0.8)), kind.id .. " " .. hexOf(p))
							end
						end
					end
				end
			end
		end)

		-- Two colours in one plane flicker when the camera moves, and no picture shows it.
		T.it("has no two colours in one plane", function()
			local function rounded(n)
				local value = math.round(n * 100)
				return if value == 0 then 0 else value
			end
			for _, kind in Studios.types do
				local parts = {}
				for _, p in build(kind.id) do
					if OUTSIDE[p.group] and p.clear < 0.9 then
						table.insert(parts, p)
					end
				end
				-- Every flat side: which way it looks, how far out it lies.
				local planes = {}
				for _, p in parts do
					local halves = { p.half.X, p.half.Y, p.half.Z }
					for j, axis in { p.cf.RightVector, p.cf.UpVector, -p.cf.LookVector } do
						local flat = p.shape == "Block" or (j == 1 and p.shape ~= "Ball")
						for _, sign in if flat then { 1, -1 } else {} do
							local out = axis * sign
							local key = rounded(out.X) .. " " .. rounded(out.Y) .. " " .. rounded(out.Z)
							local far = out:Dot(p.cf.Position) + halves[j]
							if not (out.Y < -0.99 and far > -GROUND - 0.01) then -- the underside on the ground
								planes[key] = planes[key] or {}
								table.insert(
									planes[key],
									{ far = far, p = p, j = j, sign = sign, out = out, halves = halves }
								)
							end
						end
					end
				end
				for _, list in planes do
					table.sort(list, function(a, b)
						return a.far < b.far
					end)
					for i, a in list do
						for k = i + 1, #list do
							local b = list[k]
							if b.far - a.far > 0.012 then
								break
							end
							if hexOf(a.p) == hexOf(b.p) and a.p.material == b.p.material then
								continue
							end
							-- Points of the smaller side that lie on both and are seen from outside.
							local small, large = a, b
							if a.p.half.Magnitude > b.p.half.Magnitude then
								small, large = b, a
							end
							local others = {}
							for other = 1, 3 do
								if other ~= small.j then
									table.insert(others, other)
								end
							end
							local seen = 0
							for u = -5, 5 do
								for v = -5, 5 do
									local at = { 0, 0, 0 }
									at[small.j] = small.sign * (small.halves[small.j] - 0.006)
									at[others[1]] = u / 5.5 * small.halves[others[1]]
									at[others[2]] = v / 5.5 * small.halves[others[2]]
									local on = small.p.cf * V.new(at[1], at[2], at[3])
									if holds(small.p, on) and holds(large.p, on, 0.004) then
										local before, covered = on + small.out * 0.03, false
										for _, p in parts do
											covered = covered or holds(p, before)
										end
										seen += if covered then 0 else 1
									end
								end
							end
							T.truthy(
								seen <= 1,
								string.format(
									"%s: %s and %s at %s",
									kind.id,
									hexOf(small.p),
									hexOf(large.p),
									tostring(small.p.cf.Position)
								)
							)
						end
					end
				end
			end
		end)
	end)
end
