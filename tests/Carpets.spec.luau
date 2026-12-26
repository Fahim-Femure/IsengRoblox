-- The carpets of the five studios (D66, the page "Gedung Studio" in Figma, section 6): they lie where the floor was, are
-- only there to be looked at, and nothing in them flickers.
local roblox = require("@lune/roblox")

local Offline = require("./lib/Offline")

local env = Offline.new()
local Blocks = env.require("server/lib/Blocks")
local Shells = env.require("server/lib/Shells")
local Studios = env.require("shared/studio/Studios")

local GROUND, FLOOR_TOP = Blocks.GROUND, Blocks.FLOOR_TOP
local V = roblox.Vector3
local LAYER = 0.025 -- between two layers

-- A studio in the plot's frame: x runs from -w to 0, z from the front to the back.
local function build(id)
	local kind = Studios.type(id)
	local root = roblox.Instance.new("Folder")
	Shells.build(roblox.CFrame.new(-kind.size[1], 0, 0), Studios.def(id), root)
	local pieces = {}
	for _, p in root:FindFirstChild("Carpet"):GetChildren() do
		local round = p.Shape == roblox.Enum.PartType.Cylinder
		table.insert(pieces, {
			part = p,
			round = round,
			top = p.CFrame.Position.Y + (if round then p.Size.X else p.Size.Y) / 2,
			bottom = p.CFrame.Position.Y - (if round then p.Size.X else p.Size.Y) / 2,
			w = if round then p.Size.Y else p.Size.X,
			d = p.Size.Z,
		})
	end
	return root, pieces, kind.size[1], kind.size[2], Studios.def(id)
end

-- Whether two pieces lie over each other, as seen from above.
local function overlap(a, b)
	local dx = math.abs(a.part.CFrame.Position.X - b.part.CFrame.Position.X)
	local dz = math.abs(a.part.CFrame.Position.Z - b.part.CFrame.Position.Z)
	if a.round and b.round then
		return math.sqrt(dx * dx + dz * dz) < (a.w + b.w) / 2 - 1e-3
	elseif a.round or b.round then
		local disc, box = if a.round then a else b, if a.round then b else a
		local x, z = math.max(0, dx - box.w / 2), math.max(0, dz - box.d / 2)
		return math.sqrt(x * x + z * z) < disc.w / 2 - 1e-3
	end
	return dx < (a.w + b.w) / 2 - 1e-3 and dz < (a.d + b.d) / 2 - 1e-3
end

return function(T)
	T.describe("The carpet of a studio", function()
		T.it(
			"lies as high as the floor was, and what one stands on and measures from has not moved",
			function()
				for _, kind in Studios.types do
					local root, pieces, w, d = build(kind.id)
					local top = 0
					for _, piece in pieces do
						top = math.max(top, piece.top)
					end
					T.near(top, FLOOR_TOP, 1e-4, kind.id .. ": gear, people and cables stand on it")
					local floor = root:FindFirstChild("StudioFloor")
					T.near(floor.CFrame.Position.Y + floor.Size.Y / 2, FLOOR_TOP - 0.01, 1e-4, kind.id)
					T.near(floor.Size.X, w, 1e-4)
					T.near(floor.Size.Z, d, 1e-4)
					T.truthy(floor.CanCollide and floor.CanQuery, "it carries people and answers taps")
					T.eq(floor.Transparency, 1, "nobody sees it")
					T.eq(floor:GetAttribute("StudioId"), kind.id)
				end
			end
		)

		T.it("covers the whole room, and stays inside the house", function()
			for _, kind in Studios.types do
				local _, pieces, w, d = build(kind.id)
				local ground = 0
				for _, piece in pieces do
					local at = piece.part.CFrame.Position
					T.truthy(at.X - piece.w / 2 > -w - 1e-3 and at.X + piece.w / 2 < 1e-3, kind.id)
					T.truthy(at.Z - piece.d / 2 > -1e-3 and at.Z + piece.d / 2 < d + 1e-3, kind.id)
					T.truthy(piece.bottom > GROUND - 1e-3, kind.id .. ": not in the lawn")
					if piece.w > w - 0.01 and piece.d > d - 0.01 then
						ground += 1
						T.near(piece.bottom, GROUND, 1e-3, "down to the ground, or one could see under it")
					end
				end
				T.eq(ground, 1, kind.id .. ": one piece from wall to wall")
				T.truthy(#pieces >= 5, kind.id .. ": a carpet, not a colour")
			end
		end)

		T.it("is only there to be looked at", function()
			for _, kind in Studios.types do
				local _, pieces = build(kind.id)
				for _, piece in pieces do
					local p = piece.part
					T.falsy(p.CanCollide or p.CanQuery or p.CanTouch or p.CastShadow, kind.id)
					T.truthy(p.Anchored)
					local concrete = kind.id == "garage_booth" and p.Material.Name == "Concrete"
					T.truthy(p.Material.Name == "Carpet" or concrete, kind.id .. " " .. p.Material.Name)
				end
			end
		end)

		T.it("does not flicker: what lies over each other is a layer apart", function()
			for _, kind in Studios.types do
				local _, pieces = build(kind.id)
				for i, a in pieces do
					for j = i + 1, #pieces do
						local b = pieces[j]
						if a.part.Color ~= b.part.Color and overlap(a, b) then
							local words = string.format("%s: %d and %d, %.3f", kind.id, i, j, a.top)
							T.truthy(math.abs(a.top - b.top) > LAYER - 1e-3, words)
						end
					end
				end
			end
		end)

		T.it("replaces the mat at the door and the tint of the control room", function()
			for _, kind in Studios.types do
				local root = build(kind.id)
				T.eq(root:FindFirstChild("DoorMat"), nil)
				T.eq(root:FindFirstChild("ControlFloor"), nil)
			end
		end)

		T.it("the walls of a control room stand on it, without a gap", function()
			for _, id in { "recording_studio", "pro_studio" } do
				local root, pieces, _, _, studio = build(id)
				local walls = 0
				for _, wall in root:GetChildren() do
					if wall.Name == "ControlWall" then
						walls += 1
						local foot = wall.CFrame.Position.Y - wall.Size.Y / 2
						-- The lowest carpet that can be seen along it: nothing lies higher on the line it stands on.
						local at = wall.CFrame.Position.X
						local floor = 0
						for _, piece in pieces do
							local p = piece.part.CFrame.Position
							local under = math.abs(p.X - at) < piece.w / 2
								and math.abs(p.Z - wall.CFrame.Position.Z) < piece.d / 2
							floor = if under then math.max(floor, piece.top) else floor
						end
						T.truthy(foot <= floor + 1e-3, string.format("%s: %.3f over %.3f", id, foot, floor))
					end
				end
				T.eq(walls, #studio.walls)
				for _, name in { "ControlGlass", "ControlSign", "ControlSill" } do
					T.truthy(root:FindFirstChild(name), id .. " " .. name)
				end
			end
		end)

		T.it("does not step aside with the roof or the walls", function()
			local root = build("band_room")
			T.eq(root:FindFirstChild("Carpet").Parent, root)
			for _, name in { "Inside", "Walls", "Front", "Roof" } do
				T.eq(root:FindFirstChild(name):FindFirstChild("Carpet"), nil)
			end
			T.truthy(
				(V.new(0, FLOOR_TOP, 0) - V.new(0, GROUND, 0)).Magnitude > 4 * LAYER,
				"room for the layers"
			)
		end)
	end)
end
