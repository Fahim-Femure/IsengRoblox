--!strict
-- Trees and bushes out of a few plain parts (D36), in the low-poly look of the models. Decoration: no
-- collisions, no taps.
local hex = Color3.fromHex
local TRUNK = { hex("#6F4429"), hex("#7A5233"), hex("#5E3B25") }
local LEAVES = { hex("#4E8B3A"), hex("#5F9E43"), hex("#417A35"), hex("#6FA84A"), hex("#7FB04E") }
local PINE = { hex("#2F6B45"), hex("#377A4E"), hex("#2A5E40") }
local LIGHT, DARK = hex("#FAF6EF"), hex("#2B2A2E")

local Trees = {}

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.LeafyGrass
	p.Parent = parent
	return p
end

local function trunk(base: CFrame, height: number, scale: number, color: Color3, parent: Instance)
	local p = part(
		"Trunk",
		Vector3.new(height, 0.9 * scale, 0.9 * scale),
		base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		parent
	)
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.Wood
end

-- A round tree standing on `at`; about 10 studs high at scale 1.
function Trees.round(at: Vector3, scale: number, random: Random, parent: Instance)
	local height = random:NextNumber(5.5, 8) * scale
	local color = LEAVES[random:NextInteger(1, #LEAVES)]
	local base = CFrame.new(at) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	trunk(base, height, scale, TRUNK[random:NextInteger(1, #TRUNK)], parent)
	local crown = {
		{ 0, height + 1.2 * scale, 0, 6.2 },
		{ 1.9 * scale, height, 0.7 * scale, 4.4 },
		{ -1.7 * scale, height + 0.3 * scale, -1 * scale, 4.7 },
		{ -0.2 * scale, height + 2.9 * scale, 0.6 * scale, 4 },
	}
	for i, b in crown do
		local d = b[4] * scale * random:NextNumber(0.92, 1.08)
		local leaves = part(
			"Leaves",
			Vector3.new(d, d, d),
			base * CFrame.new(b[1], b[2], b[3]),
			color:Lerp(if i % 2 == 0 then LIGHT else DARK, 0.07),
			parent
		)
		leaves.Shape = Enum.PartType.Ball
		leaves.CastShadow = i <= 2
	end
end

-- A pine out of stacked, turned blocks; about 11 studs high at scale 1.
function Trees.pine(at: Vector3, scale: number, random: Random, parent: Instance)
	local color = PINE[random:NextInteger(1, #PINE)]
	local base = CFrame.new(at)
	trunk(base, 3 * scale, scale, TRUNK[random:NextInteger(1, #TRUNK)], parent)
	local turn = random:NextNumber(0, math.pi)
	for i = 0, 4 do
		local w = (6.4 - i * 1.25) * scale
		local layer = part(
			"Leaves",
			Vector3.new(w, 1.9 * scale, w),
			base * CFrame.new(0, (3.1 + i * 1.75) * scale, 0) * CFrame.Angles(0, turn + i * 0.55, 0),
			color:Lerp(LIGHT, i * 0.03),
			parent
		)
		layer.CastShadow = i < 3
	end
end

function Trees.any(at: Vector3, scale: number, random: Random, parent: Instance)
	if random:NextNumber() < 0.35 then
		Trees.pine(at, scale, random, parent)
	else
		Trees.round(at, scale, random, parent)
	end
end

function Trees.bush(at: Vector3, scale: number, random: Random, parent: Instance)
	local color = LEAVES[random:NextInteger(1, #LEAVES)]
	for i = 1, 2 do
		local d = random:NextNumber(2.2, 3.2) * scale
		local leaves = part(
			"Bush",
			Vector3.new(d, d, d),
			CFrame.new(at + Vector3.new((i - 1.5) * 1.6 * scale, d * 0.2, random:NextNumber(-0.4, 0.4))),
			color,
			parent
		)
		leaves.Shape = Enum.PartType.Ball
		leaves.CastShadow = false
	end
end

return Trees
