--!strict
-- Something to see on every piece of open ground (D53): the gardens behind the stations, a different park on each
-- plot that nobody has, and the four corners of the town. All with lib/Kit: x to the right as seen from the
-- street, z away from it, y up from the ground.
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any
local Trees = require(script.Parent:WaitForChild("Trees") :: ModuleScript) :: any

local hex = Color3.fromHex
local M = Enum.Material

local STONE, PAVING, SAND = hex("#B9B3AA"), hex("#CFC8BB"), hex("#E2CFA4")
local WALNUT, OAK, CHARCOAL = hex("#6F4429"), hex("#B9844F"), hex("#2B2A2E")
local CREAM, WHITE, INK = hex("#F3E7D1"), hex("#FAF6EF"), hex("#1B1A1D")
local STEEL, GOLD, LIT = hex("#AEB4BE"), hex("#D9A441"), hex("#FFE3B0")
local TOMATO, AMBER, TEAL, PLUM = hex("#DE5A3E"), hex("#F2A33A"), hex("#2E8C86"), hex("#6B4A8A")
local WATER, HEDGE, LAWN = hex("#4F9CC0"), hex("#4E8B3A"), hex("#6F9A4F")
local BLOOMS = { TOMATO, AMBER, hex("#F3C6D3"), WHITE, hex("#9B7BC4") }

local Park = {}

-- Small things -----------------------------------------------------------------------

local function path(k: any, x: number, z: number, w: number, d: number)
	k.box(x, 0, z, w, 0.1, d, PAVING, M.Pavement)
end

local function tree(k: any, random: any, x: number, z: number, scale: number, parent: Instance)
	Trees.any(k.world(x, 0, z), scale, random, parent)
end

-- A flower bed with a wooden edge.
local function bed(k: any, random: any, x: number, z: number, w: number, d: number)
	k.box(x, 0, z, w, 0.55, d, WALNUT, M.Wood)
	k.box(x, 0.1, z, w - 0.4, 0.7, d - 0.4, HEDGE, M.LeafyGrass)
	local n = math.clamp(math.floor(w * d / 4), 4, 9)
	for i = 1, n do
		local bx = x + (random:NextNumber() - 0.5) * (w - 1)
		local bz = z + ((i - 0.5) / n - 0.5) * (d - 0.8)
		if w > d then
			bx, bz = x + ((i - 0.5) / n - 0.5) * (w - 0.8), z + (random:NextNumber() - 0.5) * (d - 1)
		end
		k.ball(bx, 0.95, bz, random:NextNumber(0.32, 0.5), BLOOMS[random:NextInteger(1, #BLOOMS)])
	end
end

-- `turn`: 0 looks at the street, 90 to the left as seen from there.
local function bench(k: any, x: number, z: number, turn: number)
	local a = math.rad(turn)
	local bx, bz = math.sin(a) * 0.75, math.cos(a) * 0.75
	Kit.solid(k.box(x, 1.25, z, 4.6, 0.3, 1.5, OAK, M.Wood, 0, turn))
	k.box(x + bx, 1.7, z + bz, 4.6, 1.3, 0.25, OAK, M.Wood, 0, turn)
	k.box(x, 0, z, 3.6, 1.25, 0.9, CHARCOAL, M.Metal, 0, turn)
end

local function lamp(k: any, x: number, z: number)
	k.box(x, 0, z, 0.4, 9, 0.4, CHARCOAL, M.Metal)
	k.box(x, 9, z, 1.5, 0.3, 1.5, CHARCOAL, M.Metal)
	k.ball(x, 9.9, z, 0.75, LIT, M.Neon)
end

local function picnic(k: any, x: number, z: number)
	k.box(x, 2, z, 5, 0.25, 2.4, OAK, M.Wood)
	for _, side in { -1, 1 } do
		k.box(x, 1.1, z + side * 2, 5, 0.25, 0.9, OAK, M.Wood)
		k.box(x + side * 1.8, 0, z, 0.3, 2, 4.2, WALNUT, M.Wood)
	end
end

local function parasol(k: any, x: number, z: number, color: Color3)
	k.drum(x, 1.9, z, 1.6, 0.2, WHITE)
	k.drum(x, 0, z, 0.16, 7, STEEL, M.Metal)
	k.drum(x, 6.2, z, 3.2, 0.5, color, M.Fabric)
	k.drum(x, 6.7, z, 1.9, 0.5, WHITE, M.Fabric)
	k.drum(x, 7.2, z, 0.8, 0.5, color, M.Fabric)
	for i = 0, 2 do
		local a = i * 2.1 + x
		k.drum(x + 2.6 * math.cos(a), 0, z + 2.6 * math.sin(a), 0.65, 1.2, color)
	end
end

local function bulbs(k: any, x0: number, z0: number, x1: number, z1: number, h: number)
	local n = math.floor(math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) / 4)
	for i = 0, n do
		local s = i / n
		local y = h - 1.6 * (1 - (2 * s - 1) ^ 2)
		k.ball(x0 + (x1 - x0) * s, y, z0 + (z1 - z0) * s, 0.24, LIT, M.Neon)
	end
	for _, p in { { x0, z0 }, { x1, z1 } } do
		k.box(p[1], 0, p[2], 0.3, h + 0.3, 0.3, WALNUT, M.Wood)
	end
end

-- A stall under a striped roof; `front` = 1 opens away from the street, -1 towards it.
local function stall(k: any, x: number, z: number, front: number, color: Color3, goods: number)
	for _, sx in { -3.6, 3.6 } do
		k.box(x + sx, 0, z + front * 1.8, 0.3, 6.4, 0.3, WALNUT, M.Wood)
		k.box(x + sx, 0, z - front * 1.8, 0.3, 7.6, 0.3, WALNUT, M.Wood)
	end
	for i = 0, 4 do
		k.box(
			x - 3.4 + i * 1.7,
			6.7,
			z + front * 0.3,
			1.7,
			0.25,
			5.2,
			if i % 2 == 0 then color else WHITE,
			M.Fabric,
			front * 14
		)
	end
	Kit.solid(k.box(x, 0, z + front * 1.2, 7.4, 2.4, 1.6, OAK, M.Wood))
	for i = -1, 1 do
		k.box(x + i * 2.4, 2.4, z + front * 1.2, 1.9, 0.6, 1.3, WALNUT, M.Wood)
		if goods == 1 then -- records, standing in crates
			for r = 0, 2 do
				k.disc(
					x + i * 2.4,
					3.3,
					z + front * 1.2 - 0.4 + r * 0.35,
					0.75,
					0.1,
					if r == 0 then BLOOMS[(i + 3) % 5 + 1] else INK
				)
			end
		else
			for r = 0, 2 do
				k.ball(
					x + i * 2.4 - 0.5 + r * 0.5,
					3.1,
					z + front * 1.2 + (r % 2) * 0.3,
					0.4,
					BLOOMS[(i + goods + r) % 5 + 1]
				)
			end
		end
	end
end

local function truck(k: any, x: number, z: number, color: Color3, treat: number)
	Kit.solid(k.box(x, 1.2, z, 13, 7, 6.4, color))
	k.box(x, 1.2, z, 13.2, 1.2, 6.6, WHITE)
	k.box(x + 8, 1.2, z, 3.4, 4.6, 6, color)
	k.box(x + 9.4, 3.4, z, 0.9, 2, 5.2, hex("#7FA7B5"), M.Glass)
	k.box(x - 0.5, 3.6, z - 3.2, 7, 2.8, 0.3, LIT, M.Neon)
	k.box(x - 0.5, 3.2, z - 3.9, 7.6, 0.25, 1.4, STEEL, M.Metal)
	for i = 0, 5 do
		k.box(
			x - 4 + i * 1.4,
			6.7,
			z - 4.3,
			1.4,
			0.2,
			2.6,
			if i % 2 == 0 then TOMATO else WHITE,
			M.Fabric,
			-16
		)
	end
	for _, wx in { -4, 7 } do
		for _, wz in { -3.4, 2.7 } do
			k.disc(x + wx, 1.2, z + wz, 1.2, 0.7, INK)
		end
	end
	-- What they sell, large, on the roof.
	if treat == 1 then
		k.bar({ x - 1, 8.2, z }, { x - 1, 10.4, z }, 1.4, OAK)
		k.ball(x - 1, 11.3, z, 1.5, hex("#F3C6D3"))
		k.ball(x - 1, 13, z, 1.2, WHITE)
	elseif treat == 2 then
		k.bar({ x - 3.6, 9.2, z }, { x + 1.6, 9.2, z }, 2, hex("#D8954A"))
		k.bar({ x - 4.2, 9.8, z }, { x + 2.2, 9.8, z }, 1.2, TOMATO)
	elseif treat == 3 then
		k.drum(x - 1, 8.2, z, 1.1, 3, WHITE)
		k.drum(x - 1, 11.2, z, 1.25, 0.4, WALNUT)
	else
		k.drum(x - 1, 8.2, z, 2, 0.9, hex("#D8954A"))
		k.drum(x - 1, 9.1, z, 2.2, 0.5, HEDGE)
		k.drum(x - 1, 9.6, z, 2, 0.6, WALNUT)
		k.drum(x - 1, 10.2, z, 2, 0.9, hex("#D8954A"))
	end
end

-- Statues for the ends of the gardens ------------------------------------------------

local function plinth(k: any, x: number, z: number)
	Kit.solid(k.box(x, 0, z, 6, 1, 6, STONE, M.Concrete))
	k.box(x, 1, z, 4.4, 2.2, 4.4, WHITE, M.Marble)
	k.box(x, 3.2, z, 5, 0.4, 5, STONE, M.Concrete)
end

local function gramophone(k: any, x: number, z: number)
	plinth(k, x, z)
	k.box(x, 3.6, z, 3.4, 1.4, 3.4, WALNUT, M.Wood)
	k.drum(x, 5, z, 1.5, 0.2, INK)
	k.drum(x, 5.2, z, 0.5, 0.1, TOMATO)
	k.bar({ x + 1.2, 5, z + 1.2 }, { x + 1.4, 7.4, z + 1.4 }, 0.4, GOLD, M.Metal)
	for i = 0, 5 do
		local s = i / 5
		k.bar(
			{ x + 1.4 - 2.6 * s, 7.4 + 1.5 * s, z + 1.4 - 2.8 * s },
			{ x + 1.4 - 2.6 * s - 0.5, 7.7 + 1.5 * s, z + 1.4 - 2.8 * s - 0.55 },
			0.7 + 4 * s * s,
			GOLD,
			M.Metal
		)
	end
end

local function recordFountain(k: any, x: number, z: number)
	Kit.solid(k.drum(x, 0, z, 5.4, 1.2, STONE, M.Concrete))
	k.drum(x, 1.05, z, 4.8, 0.25, WATER, M.Glass)
	k.drum(x, 1.2, z, 0.6, 3.4, STONE, M.Concrete)
	k.drum(x, 4.6, z, 2.8, 0.35, INK)
	k.drum(x, 4.95, z, 1, 0.1, AMBER)
	k.drum(x, 5, z, 0.35, 2, STONE, M.Concrete)
	k.drum(x, 7, z, 1.6, 0.3, INK)
	k.drum(x, 7.3, z, 0.6, 0.1, TEAL)
	for i = 0, 5 do
		local a = i * math.pi / 3
		k.bar(
			{ x + 2.6 * math.cos(a), 4.7, z + 2.6 * math.sin(a) },
			{ x + 3.5 * math.cos(a), 1.3, z + 3.5 * math.sin(a) },
			0.25,
			hex("#A9DCEB"),
			M.Glass
		)
	end
end

-- Two eighth notes on one beam.
local function goldenNotes(k: any, x: number, z: number)
	plinth(k, x, z)
	for _, side in { -1.4, 1.4 } do
		k.ball(x + side - 0.6, 4.7 + side * 0.15, z, 1, GOLD, M.Metal)
		k.bar(
			{ x + side + 0.2, 4.8 + side * 0.15, z },
			{ x + side + 0.2, 9.4 + side * 0.15, z },
			0.4,
			GOLD,
			M.Metal
		)
	end
	k.box(x + 0.2, 8.9, z, 3.4, 1, 0.5, GOLD, M.Metal, 0, 0, -6)
end

local function guitarStatue(k: any, x: number, z: number)
	plinth(k, x, z)
	k.disc(x, 5.6, z - 0.6, 2.1, 1.2, TOMATO)
	k.disc(x, 7.9, z - 0.6, 1.6, 1.2, TOMATO)
	k.disc(x, 6.8, z - 0.75, 0.6, 1.2, INK)
	k.box(x, 8.6, z, 0.7, 6.4, 0.6, WALNUT, M.Wood)
	k.box(x, 15, z, 1.2, 1.7, 0.6, OAK, M.Wood)
end

local STATUES = { gramophone, recordFountain, goldenNotes, guitarStatue }

-- Half-way down a garden --------------------------------------------------------------

local function busker(k: any, x: number, z: number)
	k.drum(x, 0, z, 3.4, 0.6, WALNUT, M.Wood)
	k.drum(x, 0.6, z - 1.4, 0.7, 0.12, CHARCOAL)
	k.bar({ x, 0.7, z - 1.4 }, { x, 4.6, z - 1.4 }, 0.16, STEEL, M.Metal)
	k.ball(x, 4.8, z - 1.4, 0.36, CHARCOAL)
	k.box(x + 1.8, 0.6, z + 1, 1.6, 1.8, 1, CHARCOAL)
	k.disc(x + 1.8, 1.5, z + 0.4, 0.6, 0.2, AMBER)
	k.box(x - 1.9, 0.6, z + 0.6, 1.3, 0.3, 2.8, PLUM, M.Fabric) -- the open case, with coins
	for i = 0, 3 do
		k.drum(x - 2.1 + (i % 2) * 0.5, 0.9, z + i * 0.45, 0.14, 0.08, GOLD, M.Metal)
	end
end

local function kiosk(k: any, x: number, z: number)
	Kit.solid(k.box(x, 0, z, 3.6, 7, 4.4, TEAL))
	k.box(x, 7, z, 5, 0.5, 6, CREAM)
	k.box(x, 7.5, z, 3, 0.7, 3.6, TEAL)
	k.box(x - 1.85, 3, z, 0.2, 2.6, 3.4, LIT, M.Neon)
	k.box(x - 2.3, 2.6, z, 1, 0.2, 4, WALNUT, M.Wood)
	for i = 0, 3 do
		k.box(x - 2.4, 2.8, z - 1.5 + i, 0.6, 0.12, 0.8, BLOOMS[i + 1])
	end
end

local function chess(k: any, x: number, z: number)
	k.drum(x, 0, z, 0.4, 2, STONE, M.Concrete)
	k.box(x, 2, z, 2.6, 0.25, 2.6, WHITE)
	for i = 0, 7 do
		k.box(x - 0.98 + (i % 4) * 0.65, 2.02, z - 0.33 + (i // 4) * 0.65, 0.33, 0.26, 0.33, INK)
	end
	for _, side in { -2.2, 2.2 } do
		k.drum(x, 0, z + side, 0.8, 1.2, STONE, M.Concrete)
	end
end

local function flowerCart(k: any, random: any, x: number, z: number)
	k.box(x, 1.6, z, 2.4, 0.8, 4.4, hex("#4B78B8"), M.Wood)
	for _, wz in { -1.4, 1.4 } do
		k.bar({ x - 1.4, 1.1, z + wz }, { x + 1.4, 1.1, z + wz }, 2.2, WALNUT, M.Wood)
	end
	for i = 0, 7 do
		k.ball(
			x - 0.7 + (i % 2) * 1.4,
			2.8,
			z - 1.7 + (i // 2) * 1.1,
			0.55,
			BLOOMS[random:NextInteger(1, #BLOOMS)]
		)
	end
end

-- A garden in a gap between two plots, behind the station. x runs from 0 to `width`; the way in is from the
-- plots on either side.
function Park.garden(at: CFrame, width: number, z0: number, z1: number, index: number, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Garden_" .. index
	local k = Kit.at(at, folder, "Garden")
	local random = Random.new(60 + index)
	local middle = width / 2
	Kit.solid(k.box(middle, -1, z1 / 2, width, 0.98, z1, LAWN, M.Grass)) -- also under the station
	path(k, middle, (z0 + z1) / 2, 4.6, z1 - z0 - 2)
	for i = 0, 3 do
		local z = z0 + 5 + i * 9
		local left = i % 2 == 0
		bed(k, random, if left then 2.4 else width - 2.4, z, 3, 7)
		bench(k, if left then width - 2.6 else 2.6, z, if left then 90 else -90)
	end
	for _, z in { z0 + 10, z0 + 28 } do
		lamp(k, 3.6, z)
		lamp(k, width - 3.6, z)
	end
	local corner = z0 + 43
	local kind = (index - 1) % 4
	k.drum(middle, 0, corner, 7, 0.12, PAVING, M.Pavement)
	if kind == 0 then
		busker(k, middle + 3, corner)
	elseif kind == 1 then
		kiosk(k, width - 2.8, corner)
	elseif kind == 2 then
		chess(k, 3.2, corner)
		chess(k, width - 3.2, corner)
	else
		flowerCart(k, random, width - 3, corner)
	end
	local last = z1 - 9
	-- Down to the statue, under trees.
	for i = 0, math.floor((last - corner - 24) / 9) do
		local z = corner + 14 + i * 9
		local left = i % 2 == 0
		tree(k, random, if left then 2.6 else width - 2.6, z, 0.8, folder)
		bed(k, random, if left then width - 2.4 else 2.4, z, 3, 6)
		if i % 2 == 1 then
			lamp(k, 3.6, z + 5)
			lamp(k, width - 3.6, z + 5)
		end
	end
	k.drum(middle, 0, last, 7.4, 0.12, PAVING, M.Pavement)
	STATUES[kind + 1](k, middle, last)
	bulbs(k, 1, corner - 9, 1, corner + 9, 9)
	bulbs(k, width - 1, corner - 9, width - 1, corner + 9, 9)
	for _, x in { 2.2, width - 2.2 } do
		Trees.bush(k.world(x, 0, z1 - 2.5), 1, random, folder)
		Trees.bush(k.world(x, 0, z1 - 14), 0.9, random, folder)
	end
	folder.Parent = parent
end

-- Parks on free plots -----------------------------------------------------------------
-- 260 wide and 88 deep. The sign stands at x 122..138, z 12, with an opening in the fence before it.

type Theme = (k: any, random: any, folder: Instance) -> ()

-- What every park has: the way in, one across, trees and beds around the edges.
local function common(k: any, random: any, folder: Instance, cross: number)
	path(k, 130, cross / 2 + 8, 8, cross - 16)
	path(k, 130, cross, 236, 5)
	for i = 0, 10 do
		local x = 10 + i * 24
		if math.abs(x - 130) > 30 then
			tree(
				k,
				random,
				x + random:NextNumber(-4, 4),
				82 - random:NextNumber(0, 5),
				random:NextNumber(1, 1.4),
				folder
			)
		end
	end
	for _, x in { 20, 78, 182, 240 } do
		bed(k, random, x, 7, 12, 3)
		lamp(k, x + 12, cross - 4)
	end
	for _, x in { 104, 156 } do
		tree(k, random, x, 9, 0.9, folder)
	end
end

local function openAirStage(k: any, random: any, folder: Instance)
	common(k, random, folder, 34)
	Kit.solid(k.box(130, 0, 70, 44, 2.4, 20, WALNUT, M.WoodPlanks))
	k.box(130, 2.4, 60.3, 44, 0.2, 0.6, AMBER)
	k.box(130, 2.4, 79, 40, 13, 0.6, PLUM, M.Fabric)
	k.disc(130, 9, 78, 3.4, 0.6, AMBER)
	k.disc(130, 9, 77.8, 1.1, 0.6, PLUM)
	for _, z in { 62, 72 } do
		for i = 0, 7 do
			local a, b = math.pi * i / 8, math.pi * (i + 1) / 8
			k.bar(
				{ 130 - 24 * math.cos(a), 2 + 18 * math.sin(a), z },
				{ 130 - 24 * math.cos(b), 2 + 18 * math.sin(b), z },
				1.6,
				CREAM
			)
		end
	end
	for _, x in { 104, 156 } do
		for i = 0, 2 do
			k.box(x, i * 4.4, 66, 5, 4.2, 5, CHARCOAL)
			k.disc(x, 2.2 + i * 4.4, 63.2, 1.6, 0.4, STEEL, M.Metal)
			k.disc(x, 2.2 + i * 4.4, 63, 0.7, 0.4, AMBER)
		end
	end
	k.bar({ 130, 2.6, 64 }, { 130, 7, 64 }, 0.2, STEEL, M.Metal)
	k.ball(130, 7.2, 64, 0.45, CHARCOAL)
	for row = 0, 2 do
		for i = -2, 2 do
			if i ~= 0 then
				Kit.solid(k.box(130 + i * 10, 0, 41 + row * 6, 8, 1.3, 1.5, OAK, M.Wood))
			end
		end
	end
	for _, x in { 40, 60, 206, 226 } do
		picnic(k, x, 50 + random:NextNumber(-3, 3))
	end
	stall(k, 74, 56, -1, TEAL, 2)
	stall(k, 186, 56, -1, TOMATO, 3)
	bulbs(k, 84, 40, 104, 58, 11)
	bulbs(k, 176, 40, 156, 58, 11)
	recordFountain(k, 24, 58)
	goldenNotes(k, 244, 62)
end

local function market(k: any, random: any, folder: Instance)
	common(k, random, folder, 45)
	path(k, 130, 45, 200, 14)
	local colors = { TOMATO, TEAL, AMBER, PLUM, hex("#4B78B8") }
	for i, x in { 44, 66, 88, 172, 194, 216 } do
		stall(k, x, 57, -1, colors[(i - 1) % 5 + 1], if i % 2 == 1 then 1 else i)
		stall(k, x, 33, 1, colors[(i + 1) % 5 + 1], if i % 2 == 0 then 1 else i)
	end
	k.drum(130, 0, 46, 13, 0.12, PAVING, M.Pavement)
	recordFountain(k, 130, 47)
	for _, x in { 33, 99, 161, 227 } do
		bulbs(k, x, 37, x, 53, 10)
	end
	for _, x in { 112, 148 } do
		bench(k, x, 56, 0)
		bed(k, random, x, 60, 6, 3)
	end
	guitarStatue(k, 130, 70)
end

local function courts(k: any, random: any, folder: Instance)
	common(k, random, folder, 24)
	-- Basketball
	k.box(66, 0, 54, 58, 0.12, 36, hex("#C96A45"))
	k.box(66, 0.02, 54, 0.4, 0.13, 36, WHITE)
	k.drum(66, 0.02, 54, 5, 0.13, WHITE)
	k.drum(66, 0.04, 54, 4.6, 0.13, hex("#C96A45"))
	for _, z in { 36.2, 71.8 } do
		k.box(66, 0.02, z, 58, 0.13, 0.4, WHITE)
	end
	for _, side in { -1, 1 } do
		local x = 66 + side * 28.8
		k.box(x, 0.02, 54, 0.4, 0.13, 36, WHITE)
		k.box(x - side * 5, 0.03, 54, 10, 0.12, 11, TEAL)
		k.box(x + side * 1.5, 0, 54, 0.8, 11, 0.8, CHARCOAL, M.Metal)
		k.box(x - side * 0.6, 9, 54, 0.3, 4, 6, WHITE)
		k.drum(x - side * 1.8, 9.8, 54, 1.1, 0.2, TOMATO, M.Metal)
	end
	k.ball(74, 0.9, 47, 0.8, hex("#D8824A"))
	for i = 0, 2 do
		Kit.solid(k.box(66, 0, 76 + i * 2, 40, 1.4 + i * 1.4, 2, if i == 1 then CREAM else STONE, M.Concrete))
	end
	-- Skate park
	k.box(196, 0, 54, 66, 0.12, 38, hex("#A9A6A0"), M.Concrete)
	for _, side in { -1, 1 } do
		local x = 196 + side * 29
		for i = 0, 4 do
			Kit.solid(k.box(x + side * i * 0.9, 0, 54, 2, 0.4 + i * i * 0.38, 26, hex("#8F8C87"), M.Concrete))
		end
		k.bar({ x + side * 4, 6.7, 41 }, { x + side * 4, 6.7, 67 }, 0.3, TOMATO, M.Metal)
	end
	k.box(196, 0, 54, 12, 1.4, 8, AMBER)
	k.box(187.8, 0, 54, 5, 0.3, 8, AMBER, nil, 0, 0, -16)
	k.box(204.2, 0, 54, 5, 0.3, 8, AMBER, nil, 0, 0, 16)
	k.bar({ 182, 1.9, 66 }, { 210, 1.9, 66 }, 0.3, STEEL, M.Metal)
	for _, x in { 184, 196, 208 } do
		k.box(x, 0, 66, 0.25, 1.9, 0.25, STEEL, M.Metal)
	end
	bench(k, 122, 48, 0)
	bench(k, 138, 48, 0)
	bed(k, random, 130, 58, 18, 4)
	guitarStatue(k, 130, 70)
end

local function pondGarden(k: any, random: any, folder: Instance)
	common(k, random, folder, 22)
	for _, p in { { 76, 54, 19 }, { 98, 57, 15 }, { 57, 58, 13 } } do
		k.drum(p[1], 0, p[2], p[3] + 1.4, 0.14, SAND, M.Sand)
	end
	for _, p in { { 76, 54, 19 }, { 98, 57, 15 }, { 57, 58, 13 } } do
		k.drum(p[1], 0.04, p[2], p[3], 0.16, WATER, M.Glass)
	end
	for i = 0, 8 do
		local a = math.pi * i / 8
		local z = 34 + i * 5
		k.box(86, 0.6 + 3 * math.sin(a), z, 6, 0.4, 5.2, OAK, M.WoodPlanks, math.deg(math.cos(a)) * -0.35)
		for _, x in { 83.2, 88.8 } do
			k.box(x, 0.6 + 3 * math.sin(a), z, 0.3, 2.6, 0.3, TOMATO, M.Wood)
		end
	end
	for i = 1, 7 do
		local x, z = 54 + i * 7, 48 + (i * 13) % 17
		if math.abs(x - 86) > 5 then
			k.drum(x, 0.16, z, 1.3, 0.1, HEDGE)
			k.ball(x + 0.3, 0.5, z, 0.4, BLOOMS[i % 5 + 1])
		end
	end
	for _, d in { { 68, 52 }, { 71, 54 }, { 72.6, 51 } } do -- rubber ducks
		k.ball(d[1], 0.7, d[2], 0.7, AMBER)
		k.ball(d[1] - 0.5, 1.5, d[2], 0.45, AMBER)
		k.box(d[1] - 1.05, 1.35, d[2], 0.4, 0.2, 0.3, TOMATO)
	end
	-- A pavilion to play in
	k.drum(190, 0, 54, 11, 1, STONE, M.Concrete)
	k.drum(190, 1, 54, 10, 0.2, OAK, M.WoodPlanks)
	for i = 0, 5 do
		local a = i * math.pi / 3
		k.drum(190 + 9 * math.cos(a), 1.2, 54 + 9 * math.sin(a), 0.4, 8.6, WHITE)
	end
	for i = 0, 4 do
		k.drum(190, 9.8 + i * 1.2, 54, 11.5 - i * 2.4, 1.2, if i % 2 == 0 then TEAL else CREAM)
	end
	k.ball(190, 16.4, 54, 0.9, GOLD, M.Metal)
	path(k, 190, 33, 5, 20)
	for _, x in { 172, 208 } do
		bench(k, x, 48, if x < 190 then -60 else 60)
	end
	for _, p in
		{
			{ 44, 40, 1.4 },
			{ 112, 72, 1.5 },
			{ 40, 72, 1.3 },
			{ 222, 66, 1.4 },
			{ 160, 68, 1.2 },
			{ 230, 42, 1.1 },
		}
	do
		tree(k, random, p[1], p[2], p[3], folder)
	end
	gramophone(k, 130, 58)
	path(k, 130, 38, 5, 30)
end

local function foodTrucks(k: any, random: any, folder: Instance)
	common(k, random, folder, 34)
	k.box(130, 0, 52, 150, 0.12, 34, hex("#C9B79A"), M.Pavement)
	truck(k, 74, 62, TEAL, 1)
	truck(k, 112, 64, AMBER, 2)
	truck(k, 150, 64, hex("#C4553B"), 4)
	truck(k, 188, 62, PLUM, 3)
	for i, p in { { 76, 47 }, { 94, 43 }, { 114, 48 }, { 148, 47 }, { 166, 43 }, { 184, 48 } } do
		parasol(k, p[1], p[2], if i % 2 == 0 then TOMATO else TEAL)
	end
	for _, line in { { 58, 38, 100, 55 }, { 202, 38, 160, 55 }, { 108, 38, 152, 38 } } do
		bulbs(k, line[1], line[2], line[3], line[4], 11)
	end
	recordFountain(k, 34, 54)
	goldenNotes(k, 228, 56)
	for _, x in { 20, 48, 214, 244 } do
		picnic(k, x, 44)
	end
end

local function playground(k: any, random: any, folder: Instance)
	common(k, random, folder, 24)
	-- A way of piano keys
	for i = 0, 20 do
		k.box(76 + i * 5.2, 0, 34, 5, 0.3, 11, WHITE)
		local step = i % 7
		if step ~= 2 and step ~= 6 and i < 20 then
			k.box(78.6 + i * 5.2, 0.1, 36.6, 2.8, 0.45, 6, INK)
		end
	end
	-- Trampolines that are drums
	for i, x in { 26, 42, 58 } do
		k.drum(x, 0, 56, 6 - i * 0.7, 2, if i % 2 == 0 then TEAL else TOMATO)
		k.drum(x, 1.8, 56, 6.3 - i * 0.7, 0.4, STEEL, M.Metal)
		k.drum(x, 2, 56, 5.4 - i * 0.7, 0.3, WHITE)
	end
	-- Slide
	k.box(96, 0, 62, 24, 0.3, 20, SAND, M.Sand)
	for _, x in { 89, 93 } do
		for _, z in { 66, 70 } do
			k.box(x, 0, z, 0.5, 12, 0.5, WALNUT, M.Wood)
		end
	end
	k.box(91, 7.4, 68, 5, 0.4, 5, OAK, M.WoodPlanks)
	k.box(91, 12, 68, 6.4, 0.5, 6.4, TOMATO)
	k.box(91, 12.5, 68, 4, 1.2, 4, TOMATO)
	k.bar({ 93, 7.6, 67 }, { 104, 0.6, 61 }, 2.2, AMBER)
	for i = 0, 5 do
		k.box(88.2, 1 + i * 1.2, 68, 0.3, 0.25, 3.4, OAK, M.Wood)
	end
	-- Xylophone to climb
	for i, color in { TOMATO, AMBER, hex("#E3C64B"), hex("#4F8A5B"), TEAL, hex("#4B78B8"), PLUM } do
		k.box(150 + i * 4.4, 0, 62, 3.4, 10 - i * 0.8, 1.2, color)
		k.disc(150 + i * 4.4, 9 - i * 0.8, 61.2, 0.4, 0.3, STEEL, M.Metal)
	end
	-- Swings
	for _, x in { 204, 228 } do
		for _, z in { -3, 3 } do
			k.bar({ x, 11, 58 }, { x, 0, 58 + z }, 0.5, TEAL, M.Metal)
		end
	end
	k.bar({ 204, 11, 58 }, { 228, 11, 58 }, 0.5, TEAL, M.Metal)
	for _, x in { 210, 216, 222 } do
		for _, side in { -1, 1 } do
			k.bar({ x + side, 11, 58 }, { x + side, 2.6, 58 }, 0.12, STEEL, M.Metal)
		end
		k.box(x, 2.4, 58, 2.4, 0.25, 1.2, WALNUT, M.Wood)
	end
	for _, x in { 128, 140 } do
		bench(k, x, 54, 0)
	end
	guitarStatue(k, 134, 70)
end

local THEMES: { Theme } = { openAirStage, market, courts, pondGarden, foodTrucks, playground }
Park.THEMES = #THEMES

-- Woods behind and beside a park, as far as the plot goes.
local function woods(k: any, random: any, width: number, side: number, folder: Instance)
	path(k, width / 2, 104, width - 2 * side, 4)
	for x = 10, width - 10, 20 do
		for _, z in { 96, 116, 131 } do
			if random:NextNumber() < 0.5 then
				local at = z + random:NextNumber(-3, 3)
				tree(k, random, x + random:NextNumber(-6, 6), at, random:NextNumber(1.1, 1.7), folder)
			end
		end
	end
	for _, edge in { side / 2, width - side / 2 } do
		for z = 18, 78, 30 do
			tree(k, random, edge + random:NextNumber(-7, 7), z, random:NextNumber(1, 1.5), folder)
		end
	end
	for x = side + 26, width - side - 26, 69 do
		bench(k, x, 107.5, 0)
		lamp(k, x + 8, 107)
	end
end

-- The park on free plot `index` (0-based), `width` wide. `at`: the plot's left front corner on the
-- ground, as seen from the street.
function Park.free(at: CFrame, width: number, index: number, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Park"
	local random = Random.new(80 + index)
	local side = (width - 260) / 2
	THEMES[index % #THEMES + 1](Kit.at(at * CFrame.new(-side, 0, 0), folder, "Park"), random, folder)
	woods(Kit.at(at, folder, "Park"), random, width, side, folder)
	folder.Parent = parent
end

-- The four corners of the town ------------------------------------------------------------

-- A car park with the bus of a band on tour. 44 wide, 80 deep.
local function tourBus(k: any, random: any, folder: Instance)
	k.box(22, 0, 34, 42, 0.12, 52, hex("#4A4850"), M.Asphalt)
	for i = 0, 6 do
		k.box(5 + i * 5.7, 0.02, 16, 0.3, 0.13, 12, WHITE)
	end
	Kit.solid(k.box(22, 1.4, 44, 34, 8.4, 8, TOMATO))
	k.box(22, 1.4, 44, 34.2, 1.4, 8.2, CHARCOAL)
	k.box(22, 5.6, 44, 34.3, 2.6, 8.3, hex("#7FA7B5"), M.Glass)
	k.box(22, 3.2, 44, 34.3, 0.9, 8.3, AMBER)
	k.disc(31, 5.4, 39.6, 2.6, 0.4, WHITE)
	k.disc(31, 5.4, 39.4, 1, 0.4, TOMATO)
	for _, x in { 10, 14, 33 } do
		for _, z in { 39.6, 47.7 } do
			k.disc(x, 1.7, z, 1.6, 0.7, INK)
		end
	end
	for i, x in { 8, 19.4, 30.8 } do -- vans
		local color = BLOOMS[i % 5 + 1]
		Kit.solid(k.box(x, 0.9, 16, 4.6, 4.2, 9, color))
		k.box(x, 3.1, 11.9, 4.2, 1.6, 1, hex("#7FA7B5"), M.Glass)
		for _, wx in { -2, 2 } do
			for _, wz in { 13, 19 } do
				k.bar({ x + wx - 0.4, 0.9, wz }, { x + wx + 0.4, 0.9, wz }, 1.8, INK)
			end
		end
	end
	for _, x in { 3, 41 } do
		lamp(k, x, 28)
	end
	for _, x in { 6, 20, 34 } do
		tree(k, random, x, 70, 1.2, folder)
	end
end

-- Where the crowd sleeps before a festival.
local function campsite(k: any, random: any, folder: Instance)
	path(k, 22, 18, 5, 34)
	k.drum(22, 0, 42, 7, 0.12, SAND, M.Sand)
	for i = 0, 7 do
		local a = i * math.pi / 4
		k.ball(22 + 2.2 * math.cos(a), 0.4, 42 + 2.2 * math.sin(a), 0.6, STONE, M.Slate)
	end
	k.bar({ 20.8, 0.5, 41 }, { 23.2, 0.9, 43 }, 0.6, WALNUT, M.Wood)
	k.bar({ 23.2, 0.5, 41 }, { 20.8, 0.9, 43 }, 0.6, WALNUT, M.Wood)
	k.ball(22, 1.5, 42, 0.9, AMBER, M.Neon)
	k.ball(22, 2.5, 42, 0.5, TOMATO, M.Neon)
	for _, side in { -1, 1 } do
		k.bar({ 22 + side * 5.4, 0.7, 40 }, { 22 + side * 5.4, 0.7, 44.4 }, 1.3, WALNUT, M.Wood)
	end
	for i, p in { { 7, 30 }, { 37, 30 }, { 6, 50 }, { 38, 50 }, { 22, 62 } } do
		local color = ({ TOMATO, TEAL, AMBER, PLUM, hex("#4B78B8") })[i]
		for _, side in { -1, 1 } do
			k.box(p[1] + side * 2, 2, p[2], 6.2, 0.2, 8, color, M.Fabric, 0, 0, side * 52)
		end
		k.box(p[1], 0.05, p[2], 7, 0.1, 7.6, CHARCOAL, M.Fabric)
	end
	for i, x in { 4, 40 } do
		k.box(x, 0, 14, 0.3, 11, 0.3, WALNUT, M.Wood)
		k.box(x + 1.7, 8.6, 14, 3.2, 2.2, 0.12, BLOOMS[i], M.Fabric)
	end
	bulbs(k, 8, 22, 36, 22, 9)
	for _, p in { { 4, 70 }, { 18, 74 }, { 32, 71 }, { 42, 64 } } do
		tree(k, random, p[1], p[2], random:NextNumber(1.1, 1.5), folder)
	end
end

-- The town's water comes out of a drum.
local function waterTower(k: any, random: any, folder: Instance)
	path(k, 22, 22, 5, 40)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k.bar({ 22 + sx * 9, 0, 46 + sz * 9 }, { 22 + sx * 6, 24, 46 + sz * 6 }, 1.2, STEEL, M.Metal)
		end
		k.bar({ 22 - sx * 8, 7, 38 }, { 22 + sx * 7, 18, 39.6 }, 0.5, STEEL, M.Metal)
	end
	k.drum(22, 24, 46, 11, 0.8, STEEL, M.Metal)
	k.drum(22, 24.8, 46, 10, 12, TEAL)
	k.drum(22, 24.8, 46, 10.5, 1.2, CREAM)
	k.drum(22, 35.6, 46, 10.5, 1.2, CREAM)
	k.drum(22, 36.8, 46, 7, 1.4, STEEL, M.Metal)
	k.drum(22, 38.2, 46, 3.4, 1.4, STEEL, M.Metal)
	k.drum(22, 0, 46, 1, 24, STEEL, M.Metal)
	for i = 0, 3 do
		bed(k, random, 6, 14 + i * 9, 4, 7)
		bed(k, random, 38, 14 + i * 9, 4, 7)
	end
	for _, p in { { 6, 66 }, { 20, 70 }, { 36, 66 } } do
		tree(k, random, p[1], p[2], random:NextNumber(1.1, 1.5), folder)
	end
end

-- Where the store gets its gear from.
local function loadingYard(k: any, random: any, folder: Instance)
	k.box(22, 0, 24, 42, 0.12, 36, hex("#8F8C87"), M.Concrete)
	for i, c in { { 12, 0, 34, TEAL }, { 12, 6, 34, AMBER }, { 32, 0, 35, hex("#C4553B") } } do
		Kit.solid(k.box(c[1], c[2], c[3], 18, 6, 7, c[4], M.CorrodedMetal))
		for r = 0, 5 do
			k.box(
				c[1] - 7.5 + r * 3,
				c[2] + 0.4,
				c[3],
				0.4,
				5.2,
				7.2,
				(c[4] :: Color3):Lerp(CHARCOAL, 0.2 + 0.02 * i)
			)
		end
	end
	for i = 0, 4 do
		local x = 8 + (i % 3) * 7
		k.box(x, if i > 2 then 2.6 else 0, 20, 4.4, 2.5, 3.4, if i % 2 == 0 then CHARCOAL else WALNUT)
		k.box(x, if i > 2 then 4.9 else 2.3, 20, 4.6, 0.3, 3.6, STEEL, M.Metal)
	end
	truck(k, 30, 14, WHITE, 1)
	for _, p in { { 6, 47 }, { 18, 50 }, { 32, 48 }, { 42, 50 } } do
		tree(k, random, p[1], p[2], random:NextNumber(1.1, 1.5), folder)
	end
end

local CORNERS: { [string]: Theme } =
	{ bus = tourBus, camp = campsite, tower = waterTower, yard = loadingYard }

function Park.corner(at: CFrame, kind: string, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Corner_" .. kind
	CORNERS[kind](Kit.at(at, folder, "Corner"), Random.new(#kind), folder)
	folder.Parent = parent
end

return Park
