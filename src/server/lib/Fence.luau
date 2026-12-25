--!strict
-- The edge of the town (D53): a fence like a staff, five rails with a tune on them, all the way round, and a tunnel
-- where the street leaves. What really holds players is an invisible wall behind it, too high to jump.
local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any

local hex = Color3.fromHex
local M = Enum.Material

local STONE, CHARCOAL, CREAM = hex("#B9B3AA"), hex("#2B2A2E"), hex("#FAF6EF")
local BRICK, DARK, LIT = hex("#A55642"), hex("#141316"), hex("#FFE3B0")
local NOTES = { hex("#F2A33A"), hex("#DE5A3E"), hex("#2E8C86") }

local BASE, RAILS, STEP = 1.3, 5, 1.15 -- height of the wall below, rails, studs from one to the next
local BAR = 24 -- studs between two posts
local WALL_HEIGHT, WALL_THICK = 140, 6
local TUNNEL_HALF = 17 -- the fence leaves this much of the east side to the tunnel
-- Where the notes sit, in half steps from the lowest rail. Four to a bar, over and over; 0 is a rest.
local TUNE = { 1, 3, 5, 3, 6, 5, 3, 0, 2, 4, 6, 4, 7, 6, 4, 0, 5, 3, 1, 3, 2, 4, 1, 0 }

local Fence = {}

local folder: Folder

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

-- One straight piece from `a` to `b` on the ground. `beat`: where the tune goes on.
local function run(a: Vector3, b: Vector3, beat: number): number
	local length = (b - a).Magnitude
	local at = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0) -- along its own X
	part("FenceBase", Vector3.new(length, BASE, 1.4), at * CFrame.new(0, BASE / 2, 0), STONE, M.Concrete)
	part("FenceCap", Vector3.new(length, 0.25, 1.8), at * CFrame.new(0, BASE, 0), CREAM, M.Concrete)
	for i = 0, RAILS - 1 do
		local y = BASE + 1 + i * STEP
		part("FenceRail", Vector3.new(length, 0.16, 0.16), at * CFrame.new(0, y, 0), CHARCOAL, M.Metal)
	end
	local bars = math.max(1, math.floor(length / BAR + 0.5))
	local top = BASE + 1 + (RAILS - 1) * STEP
	for i = 0, bars do
		local x = -length / 2 + length * i / bars
		part(
			"FencePost",
			Vector3.new(0.45, top - BASE, 0.45),
			at * CFrame.new(x, (top + BASE) / 2, 0),
			CHARCOAL,
			M.Metal
		)
	end
	for i = 0, bars * 2 - 1 do
		local step = TUNE[beat % #TUNE + 1]
		beat += 1
		if step > 0 then
			local x = -length / 2 + length * (i + 0.5) / (bars * 2)
			local y = BASE + 1 + (step - 1) * STEP / 2
			local color = NOTES[(beat // 4) % #NOTES + 1]
			local head = part("FenceNote", Vector3.new(1.15, 1.15, 1.15), at * CFrame.new(x, y, 0), color)
			head.Shape = Enum.PartType.Ball
			local up = if step > 4 then -1 else 1 -- high notes hang, low ones stand
			local stem = at * CFrame.new(x + up * 0.5, y + up * 1.6, 0)
			part("FenceStem", Vector3.new(0.18, 3.1, 0.18), stem, color)
		end
	end
	return beat
end

-- The street goes into a hill, on to other towns.
local function tunnel(x: number)
	local at = CFrame.new(x, 0, 0) * CFrame.Angles(0, math.pi / 2, 0) -- -Z looks down the street into the town
	local function box(
		name: string,
		w: number,
		h: number,
		d: number,
		bx: number,
		y: number,
		z: number,
		color: Color3,
		m: Enum.Material?
	): Part
		return part(name, Vector3.new(w, h, d), at * CFrame.new(bx, y + h / 2, z), color, m)
	end
	for _, side in { -1, 1 } do
		box("TunnelSide", 5, 15, 7, side * 14.5, 0, 0, BRICK, M.Brick)
		box("TunnelFoot", 6, 2, 8, side * 14.5, 0, 0, STONE, M.Concrete)
	end
	box("TunnelWall", 34, 20, 1, 0, 0, 3.4, BRICK, M.Brick)
	-- The mouth: half a disc on a box, with stones round it.
	local spring, reach = 4, 12.2
	local mouth = box("TunnelDark", 1, 1, 1, 0, spring, 2.6, DARK)
	mouth.Shape = Enum.PartType.Cylinder
	mouth.Size = Vector3.new(0.7, 2 * reach, 2 * reach)
	mouth.CFrame = at * CFrame.new(0, spring, 2.6) * CFrame.Angles(0, math.pi / 2, 0)
	mouth.CastShadow = false
	box("TunnelDark", 2 * reach, spring, 0.7, 0, 0, 2.6, DARK).CastShadow = false
	local stones = 11
	for i = 0, stones - 1 do
		local a = math.pi * (i + 0.5) / stones
		local r = reach + 1.2
		part(
			"TunnelStone",
			Vector3.new(math.pi * r / stones + 0.5, 2.8, 5.6),
			at
				* CFrame.new(-r * math.cos(a), spring + r * math.sin(a), 0)
				* CFrame.Angles(0, 0, math.pi / 2 - a),
			if i % 2 == 0 then STONE else CREAM,
			M.Concrete
		)
	end
	box("TunnelTop", 34, 6, 6.6, 0, 18.4, 0.6, BRICK, M.Brick)
	box("TunnelCap", 36, 1.2, 8, 0, 24.4, 0.4, STONE, M.Concrete)
	for i = -1, 1 do
		local light = box("TunnelLight", 1.6, 0.3, 0.8, i * 6.4, 13 - math.abs(i) * 2, 1.9, LIT, M.Neon)
		light.CastShadow = false
	end
	local sign = box("TunnelSign", 20, 3, 0.4, 0, 20, -3.1, hex("#2E8C86"))
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(0.94, 0.86)
	text.Position = UDim2.fromScale(0.03, 0.07)
	text.BackgroundTransparency = 1
	text.FontFace = Blocks.SIGN_FONT
	text.TextScaled = true
	text.TextColor3 = CREAM
	text.Text = "SEE YOU ON TOUR"
	text.Parent = gui
	gui.Parent = sign
	-- A barrier across the road, and cones.
	for i = 0, 7 do
		box("Barrier", 2.6, 0.9, 0.4, -9.1 + i * 2.6, 3, -8, if i % 2 == 0 then NOTES[2] else CREAM)
	end
	for _, side in { -10.6, 10.6 } do
		box("BarrierPost", 0.7, 4.4, 0.7, side, 0, -8, CHARCOAL, M.Metal)
		local lamp = box("BarrierLamp", 0.9, 0.9, 0.9, side, 4.4, -8, NOTES[1], M.Neon)
		lamp.Shape = Enum.PartType.Ball
	end
	for _, c in { -7, -2.4, 2.4, 7 } do
		box("Cone", 1.7, 0.2, 1.7, c, 0.2, -10.4, CHARCOAL)
		box("Cone", 1.1, 0.8, 1.1, c, 0.4, -10.4, NOTES[2])
		box("Cone", 0.8, 0.5, 0.8, c, 1.2, -10.4, CREAM)
		box("Cone", 0.5, 0.7, 0.5, c, 1.7, -10.4, NOTES[2])
	end
end

local function wall(size: Vector3, at: Vector3)
	local p = part("Boundary", size, CFrame.new(at), CREAM)
	p.Transparency = 1
	p.CastShadow = false
	p.CanCollide = true
end

-- Around the ground from x0 to x1 and from -z to z. The street leaves at x1.
function Fence.build(x0: number, x1: number, z: number, parent: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Edge"
	local function at(x: number, pz: number): Vector3
		return Vector3.new(x, 0, pz)
	end
	local beat = run(at(x0, z), at(x1, z), 0)
	beat = run(at(x1, z), at(x1, TUNNEL_HALF), beat)
	beat = run(at(x1, -TUNNEL_HALF), at(x1, -z), beat)
	beat = run(at(x1, -z), at(x0, -z), beat)
	run(at(x0, -z), at(x0, z), beat)
	tunnel(x1)

	local w, d, up = x1 - x0, 2 * z, WALL_HEIGHT / 2 - 10
	local out = WALL_THICK / 2 - 0.7 -- its face lies on the base of the fence
	for _, side in { -1, 1 } do
		wall(
			Vector3.new(w + 2 * WALL_THICK, WALL_HEIGHT, WALL_THICK),
			at((x0 + x1) / 2, side * (z + out)) + Vector3.new(0, up, 0)
		)
	end
	wall(Vector3.new(WALL_THICK, WALL_HEIGHT, d + 2 * WALL_THICK), at(x0 - out, 0) + Vector3.new(0, up, 0))
	wall(Vector3.new(WALL_THICK, WALL_HEIGHT, d + 2 * WALL_THICK), at(x1 + out, 0) + Vector3.new(0, up, 0))
	folder.Parent = parent
end

return Fence
