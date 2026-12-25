--!strict
-- The Encore Hall (D57): a round open stage in the very middle of the town where the Encore cases are. Six podiums stand
-- in a ring under a roof on pillars; the middle stays free, that is where people arrive. The cases themselves turn on
-- every screen (client/world/CaseHall); a podium says which one it is for with the attribute `Case`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("cases"):WaitForChild("Art") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("cases") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local GradeTag = require(script.Parent:WaitForChild("GradeTag") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any

local hex = Color3.fromHex
local M = Enum.Material
local CHARCOAL, SLATE, GOLD = hex("#2B2A2E"), hex("#45434B"), hex("#E0A94A")
local VELVET, DEEP, WALNUT = hex("#A8322A"), hex("#8A2620"), hex("#6F4429")
local BULB, AMBER, PINK, CREAM = hex("#FFE3B0"), hex("#FF9A3D"), hex("#FF4F93"), hex("#F3E7D1")

local R = plotConfig.street.hall -- of the floor
local GROUND = Blocks.GROUND
local FLOOR = 0.5 -- over the ground
local RING = 11.5 -- where the podiums stand
local HIGH = 14 -- underside of the roof
local TAU = 2 * math.pi

local EncoreHall = {}
EncoreHall.NAME = "EncoreHall"

-- Where the middle of a podium is, seen from the middle of the hall: x, z.
function EncoreHall.podium(i: number): (number, number)
	local a = TAU * (i - 1) / #config.cases -- the first one towards the plots across the street
	return RING * math.sin(a), RING * math.cos(a)
end

-- Where the `n`-th visitor arrives: around the middle, looking at a case.
function EncoreHall.arrival(n: number): CFrame
	local x, z = EncoreHall.podium(n % #config.cases + 1)
	local at = Vector3.new(-x * 0.22, GROUND + FLOOR + 3, -z * 0.22)
	return CFrame.lookAt(at, Vector3.new(x, at.Y, z))
end

function EncoreHall.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = EncoreHall.NAME
	local k = Kit.at(CFrame.new(0, GROUND, 0), folder, "Hall")
	local solid = Kit.solid
	-- A ring of boards around the middle: `n` pieces at radius `r`.
	local function ring(
		n: number,
		r: number,
		y: number,
		h: number,
		d: number,
		paint: (i: number) -> (Color3, Enum.Material)
	)
		for i = 1, n do
			local a = TAU * (i - 0.5) / n
			local color, material = paint(i)
			k.box(
				r * math.sin(a),
				y,
				r * math.cos(a),
				2 * r * math.tan(math.pi / n) + 0.05,
				h,
				d,
				color,
				material,
				0,
				math.deg(a)
			)
		end
	end

	-- The floor: a step all the way round, boards, a star in the middle, light at the edge.
	solid(k.drum(0, 0, 0, R + 1.4, 0.25, SLATE, M.Concrete))
	solid(k.drum(0, 0, 0, R, FLOOR, CHARCOAL, M.Slate))
	k.drum(0, FLOOR - 0.02, 0, R - 0.8, 0.05, WALNUT, M.WoodPlanks)
	k.drum(0, FLOOR, 0, 5.4, 0.05, GOLD, M.Metal)
	k.drum(0, FLOOR + 0.01, 0, 5.1, 0.06, CHARCOAL, M.Slate)
	for i = 0, 4 do
		k.box(
			0,
			FLOOR + 0.05 + i * 0.015,
			0,
			0.7,
			0.06,
			8.6,
			if i % 2 == 0 then AMBER else PINK,
			M.Neon,
			0,
			i * 36
		)
	end
	ring(28, R + 0.05, 0.14, 0.2, 0.12, function(i)
		return if i <= 14 then AMBER else PINK, M.Neon
	end)

	-- Pillars between the podiums, and the roof they carry.
	for i = 1, 6 do
		local a = TAU * (i - 0.5) / 6
		local x, z = (R - 1.7) * math.sin(a), (R - 1.7) * math.cos(a)
		solid(k.drum(x, FLOOR, z, 0.62, HIGH - FLOOR, CREAM, M.Marble))
		k.drum(x, FLOOR, z, 1.1, 0.6, GOLD, M.Metal)
		k.drum(x, HIGH - 0.6, z, 1.1, 0.6, GOLD, M.Metal)
	end
	ring(24, R - 2.6, HIGH, 0.9, 6.4, function()
		return CHARCOAL, M.SmoothPlastic
	end)
	ring(24, R + 0.7, HIGH - 0.1, 1.3, 0.35, function()
		return GOLD, M.Metal
	end)
	ring(24, R + 0.5, HIGH - 1.9, 1.9, 0.16, function(i)
		return if i % 2 == 0 then VELVET else DEEP, M.Fabric
	end)
	ring(24, R - 5.7, HIGH - 0.12, 0.2, 0.3, function()
		return BULB, M.Neon
	end)
	for i = 1, 24 do
		local a = TAU * i / 24
		k.ball((R + 0.95) * math.sin(a), HIGH + 0.5, (R + 0.95) * math.cos(a), 0.28, BULB, M.Neon)
	end
	-- Its name to all four sides.
	for i = 0, 3 do
		local at = CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, GROUND + HIGH + 2.3, -(R - 0.4))
		Art.build("stage", "sign", at, 1.15, folder)
	end

	-- A podium for each case.
	for i, case in config.cases do
		local x, z = EncoreHall.podium(i)
		solid(k.drum(x, FLOOR, z, 2.9, 0.35, SLATE, M.Concrete))
		solid(k.drum(x, FLOOR + 0.35, z, 2.4, 1.3, hex(case.face), M.SmoothPlastic))
		k.drum(x, FLOOR + 1.6, z, 2.55, 0.16, GOLD, M.Metal)
		local top = k.drum(x, FLOOR + 1.76, z, 2.2, 0.05, BULB, M.Neon)
		top.Name = "CasePodium"
		top:SetAttribute("Case", case.id)
		local rating, other = config.ratings[1], config.ratings[2]
		GradeTag.add(
			top,
			{ displayName = "Encore", color = "#F2A33A", ink = "#2B2A2E" },
			case.name,
			string.format("%d%% %s, %d%% %s", rating.chance, rating.name, other.chance, other.name),
			6.6,
			60
		)
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Right -- a drum lies on its side, so this looks up
		light.Range = 12
		light.Brightness = 1.6
		light.Color = BULB
		light.Shadows = false
		light.Parent = top
	end
	folder.Parent = parent
end

return EncoreHall
