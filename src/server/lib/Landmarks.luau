--!strict
-- The buildings on the horizon (D53). Every one is a parody of a famous building somewhere in the world, made of
-- music gear, and there is only one of each. Plain parts, only looks: no collisions, no taps, no writing.
--
-- A builder gets a kit (lib/Kit) whose pieces stand on the ground around the middle of the building: x to the right
-- as seen from the street, y up, z away from the street.
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any

local hex = Color3.fromHex
local M = Enum.Material

local CREAM, STONE, SAND = hex("#EFE3CB"), hex("#C2BBB0"), hex("#D8C09C")
local CHARCOAL, INK, STEEL = hex("#2B2A2E"), hex("#1B1A1D"), hex("#AEB4BE")
local GLASS, DEEP, LIT = hex("#7FA7B5"), hex("#3E6C82"), hex("#FFE3B0")
local GOLD, AMBER, BRONZE = hex("#D9A441"), hex("#F2A33A"), hex("#B98A3C")
local TOMATO, BRICK, TEAL = hex("#DE5A3E"), hex("#A55642"), hex("#2E8C86")
local WALNUT, OAK, IRON = hex("#6F4429"), hex("#B9844F"), hex("#8C6B52")
local WHITE, PLUM, GREEN = hex("#FAF6EF"), hex("#6B4A8A"), hex("#4F8A5B")

-- A tower of glass with pillars all round and a cap. One pillar runs through the whole building, so it shows in
-- front and at the back.
local function tower(
	k: Kit.Kit,
	x: number,
	y: number,
	w: number,
	h: number,
	d: number,
	wall: Color3,
	glass: Color3,
	front: number,
	side: number
)
	k.box(x, y, 0, w - 0.8, h, d - 0.8, glass, M.Glass)
	for i = 0, front do
		k.box(x - w / 2 + 0.7 + (w - 1.4) * i / front, y, 0, 1.4, h, d, wall)
	end
	for i = 1, side - 1 do
		k.box(x, y, -d / 2 + 0.7 + (d - 1.4) * i / side, w, h, 1.4, wall)
	end
	k.box(x, y + h, 0, w + 0.9, 1.2, d + 0.9, wall)
end

-- Bands of windows round a solid block.
local function floors(
	k: Kit.Kit,
	x: number,
	y: number,
	w: number,
	h: number,
	d: number,
	n: number,
	glass: Color3
)
	for i = 1, n do
		k.box(x, y + h * (i - 0.72) / n, 0, w + 0.3, h / n * 0.46, d + 0.3, glass, M.Glass)
	end
end

local function speaker(k: Kit.Kit, x: number, y: number, z: number, r: number)
	k.disc(x, y, z - 0.35, r, 0.5, STEEL, M.Metal)
	k.disc(x, y, z - 0.5, r * 0.84, 0.5, INK)
	k.disc(x, y, z - 0.7, r * 0.34, 0.5, AMBER)
end

type Builder = (k: Kit.Kit) -> ()

-- New York's tallest classic, with the neck of a guitar for a spire.
local function fretboard(k: Kit.Kit)
	tower(k, 0, 0, 32, 17, 24, CREAM, DEEP, 7, 5)
	tower(k, 0, 18, 23, 30, 18, CREAM, DEEP, 5, 4)
	tower(k, 0, 49, 15, 20, 13, CREAM, DEEP, 3, 3)
	k.box(0, 70, 0, 9, 5, 8, CREAM)
	k.box(0, 75, 0, 4.4, 27, 2, WALNUT, M.Wood)
	for i = 0, 6 do
		k.box(0, 77.5 + i * (4.6 - i * 0.22), -1.05, 4.6, 0.35, 0.3, STEEL, M.Metal)
	end
	k.box(0, 102, 0.4, 7, 10, 1.6, OAK, M.Wood, 8)
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			k.bar({ side * 3, 104 + i * 2.8, 0 }, { side * 5.4, 104 + i * 2.8, 0 }, 0.7, STEEL, M.Metal)
			k.ball(side * 5.8, 104 + i * 2.8, 0, 0.9, CREAM)
		end
	end
end

-- London's clock tower keeps time as a metronome.
local function metronome(k: Kit.Kit)
	k.box(0, 0, 0, 15, 4, 15, SAND)
	k.box(0, 4, 0, 11.5, 40, 11.5, SAND)
	for _, x in { -5.4, 5.4 } do
		k.box(x, 4, 0, 1.6, 41, 12.6, STONE)
	end
	k.box(0, 9, -5.9, 7.4, 31, 0.4, INK)
	k.bar({ 0, 10, -6.6 }, { 3.6, 38, -6.6 }, 0.6, GOLD, M.Metal)
	k.box(2.3, 26, -6.7, 2.8, 3.2, 1, TOMATO, nil, 0, 0, 7)
	k.box(0, 44, 0, 14.5, 13, 14.5, SAND)
	k.disc(0, 50.5, -7.7, 5.2, 15.4, GOLD, M.Metal)
	k.disc(0, 50.5, -7.9, 4.6, 15.8, WHITE)
	k.box(0, 50.2, -8.1, 0.5, 3.6, 0.3, INK)
	k.box(1.2, 50.2, -8.1, 2.9, 0.5, 0.3, INK)
	k.box(0, 57, 0, 16, 1.4, 16, STONE)
	for i = 0, 5 do
		k.box(0, 58.4 + i * 3, 0, 12.5 - i * 2.1, 3, 12.5 - i * 2.1, if i % 2 == 0 then DEEP else TEAL)
	end
	k.bar({ 0, 76, 0 }, { 0, 84, 0 }, 0.6, GOLD, M.Metal)
	k.ball(0, 84, 0, 1.1, GOLD, M.Metal)
end

-- The iron lady of Paris hums an A: her top is a tuning fork.
local function tuningFork(k: Kit.Kit)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k.bar({ sx * 14, 0, sz * 14 }, { sx * 7, 20, sz * 7 }, 2.6, IRON, M.Metal)
			k.bar({ sx * 7, 20, sz * 7 }, { sx * 2.6, 46, sz * 2.6 }, 2, IRON, M.Metal)
			k.box(sx * 14, 0, sz * 14, 5, 1.6, 5, STONE)
		end
		k.bar({ -11.5 * sx, 7, -11.5 }, { 6 * sx, 21, -7 }, 0.8, IRON, M.Metal)
		k.bar({ -7 * sx, 21, -7 }, { 4 * sx, 37, -4 }, 0.8, IRON, M.Metal)
	end
	-- The arch between the legs.
	for i = 0, 6 do
		local a, b = math.pi * i / 7, math.pi * (i + 1) / 7
		k.bar(
			{ -9.5 * math.cos(a), 7 + 9 * math.sin(a), -11 + 3 * math.sin(a) },
			{ -9.5 * math.cos(b), 7 + 9 * math.sin(b), -11 + 3 * math.sin(b) },
			0.9,
			IRON,
			M.Metal
		)
	end
	k.box(0, 20, 0, 18, 1.8, 18, IRON, M.Metal)
	k.box(0, 21.8, 0, 14, 2.4, 14, LIT, M.Neon)
	k.box(0, 24.2, 0, 16, 0.8, 16, IRON, M.Metal)
	k.box(0, 45, 0, 8, 1.6, 8, IRON, M.Metal)
	k.bar({ 0, 46, 0 }, { 0, 60, 0 }, 2.2, STEEL, M.Metal)
	for i = 0, 5 do
		local a, b = math.pi * i / 6, math.pi * (i + 1) / 6
		k.bar(
			{ -5 * math.cos(a), 65 - 5 * math.sin(a), 0 },
			{ -5 * math.cos(b), 65 - 5 * math.sin(b), 0 },
			2.4,
			STEEL,
			M.Metal
		)
	end
	for _, side in { -5, 5 } do
		k.bar({ side, 65, 0 }, { side, 92, 0 }, 2.4, STEEL, M.Metal)
	end
end

-- Pisa's famous mistake, stacked from snare drums.
local function leaningDrums(k: Kit.Kit)
	local lean = math.tan(math.rad(7))
	k.drum(0, 0, 0, 13, 1.6, STONE)
	for i = 0, 7 do
		local r = if i == 7 then 6.2 else 8.6
		local y = 1.6 + i * 7
		local x = y * lean
		local function layer(up: number, radius: number, h: number, color: Color3, material: Enum.Material?)
			local p = k.drum(x + up * lean, y + up, 0, radius, h, color, material)
			p.CFrame *= CFrame.Angles(0, math.rad(-7), 0)
		end
		layer(0, r, 6.6, if i % 2 == 0 then CREAM else TOMATO)
		layer(0, r + 0.6, 0.8, STEEL, M.Metal)
		layer(6, r + 0.6, 0.8, STEEL, M.Metal)
	end
	-- Two sticks somebody forgot on the top drum.
	k.bar({ 2, 59, -3 }, { 15, 61, 2 }, 0.8, OAK, M.Wood)
	k.bar({ 3, 59.4, 3 }, { 15, 60, -3 }, 0.8, OAK, M.Wood)
end

-- Sydney's harbour hall, its sails cut from cymbals.
local function cymbalHall(k: Kit.Kit)
	k.box(0, 0, -20, 66, 0.5, 16, hex("#4F8FB0"), M.Glass)
	k.box(0, 0, 0, 56, 3, 30, SAND)
	k.box(0, 3, 1, 50, 3, 25, SAND)
	for i, sail in
		{
			{ -18, 11, -6, 16 },
			{ -8, 14, 0, 20 },
			{ 3, 16.5, 5, 22 },
			{ 14, 12, -4, 17 },
			{ 21, 9, 3, 13 },
		}
	do
		local r = sail[2]
		local p = k.disc(sail[1], 5, sail[3], r, 0.9, if i % 2 == 0 then GOLD else BRONZE, M.Metal)
		p.CFrame *= CFrame.Angles(math.rad(0), math.rad(24), math.rad(24))
		local rim = k.disc(sail[1], 5, sail[3] - 0.25, r * 0.62, 0.9, WHITE)
		rim.CFrame *= CFrame.Angles(0, math.rad(24), math.rad(24))
		local bell = k.disc(sail[1], 5, sail[3] - 0.6, r * 0.24, 1.4, GOLD, M.Metal)
		bell.CFrame *= CFrame.Angles(0, math.rad(24), math.rad(24))
	end
	k.box(0, 6, -9, 40, 3.4, 4, GLASS, M.Glass)
end

-- Kuala Lumpur's twins turned the volume up.
local function speakerTwins(k: Kit.Kit)
	for _, side in { -13, 13 } do
		k.box(side, 0, 0, 14, 3, 14, STONE)
		k.box(side, 3, 0, 12, 58, 12, CHARCOAL)
		for i = 0, 4 do
			speaker(k, side, 11 + i * 11, -6, 4.6)
		end
		k.box(side, 61, 0, 10, 5, 10, STEEL, M.Metal)
		k.box(side, 66, 0, 7.5, 5, 7.5, CHARCOAL)
		k.box(side, 71, 0, 5, 4, 5, STEEL, M.Metal)
		k.bar({ side, 75, 0 }, { side, 90, 0 }, 1, STEEL, M.Metal)
		k.ball(side, 84, 0, 1.6, AMBER, M.Neon)
	end
	k.box(0, 35, 0, 16, 4.4, 5, STEEL, M.Metal)
	k.box(0, 36.2, 0, 16, 2, 5.3, LIT, M.Neon)
	for _, side in { -1, 1 } do
		k.bar({ side * 0.6, 35, 0 }, { side * 7, 24, 0 }, 0.9, STEEL, M.Metal)
	end
end

-- Jakarta's monument holds a golden microphone where the flame should be.
local function microphone(k: Kit.Kit)
	k.box(0, 0, 0, 38, 2, 38, STONE)
	k.box(0, 2, 0, 28, 2, 28, WHITE)
	k.box(0, 4, 0, 11, 7, 11, WHITE)
	for i = 0, 3 do
		k.box(0, 11 + i * 1.6, 0, 12 + i * 4.4, 1.6, 12 + i * 4.4, WHITE)
	end
	for i = 0, 6 do
		local w = 6.4 - i * 0.5
		k.box(0, 17.4 + i * 7, 0, w, 7, w, if i % 2 == 0 then WHITE else CREAM)
	end
	k.box(0, 66.4, 0, 10, 2, 10, WHITE)
	k.drum(0, 68.4, 0, 3, 5, INK)
	k.drum(0, 73, 0, 4.6, 1.6, STEEL, M.Metal)
	k.ball(0, 79, 0, 6.2, GOLD, M.DiamondPlate)
	k.drum(0, 78.4, 0, 6.5, 1.2, AMBER, M.Metal)
	for _, share in { -0.6, 0.6 } do
		k.drum(0, 78.8 + 6.2 * share, 0, 5.3, 0.5, AMBER, M.Metal)
	end
end

-- Bandung's old office with a skewer on its roof. This skewer is a drumstick.
local function skewerHall(k: Kit.Kit)
	k.box(0, 0, 0, 62, 2, 24, STONE)
	k.box(0, 2, 0, 58, 12, 18, WHITE)
	for i = -5, 5 do
		if math.abs(i) > 1 then
			k.box(i * 5.1, 4, -9.1, 3, 6, 0.4, DEEP, M.Glass)
			k.disc(i * 5.1, 10, -9.3, 1.5, 0.4, DEEP, M.Glass)
		end
	end
	k.box(0, 2, -1, 17, 19, 21, WHITE)
	for _, x in { -5, 0, 5 } do
		k.box(x, 3, -11.6, 3.4, 8, 0.4, INK)
		k.disc(x, 11, -11.8, 1.7, 0.4, INK)
	end
	k.box(0, 15.4, -11.6, 13, 2.8, 0.4, TEAL)
	local roof = hex("#5B4636")
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			k.box(side * 18.6, 14 + i * 1.7, 0, 24 - i * 4, 1.7, 21 - i * 5, roof, M.Slate)
		end
	end
	for i = 0, 3 do
		k.box(0, 21 + i * 2.1, -1, 21 - i * 4.4, 2.1, 25 - i * 5.4, roof, M.Slate)
	end
	k.box(0, 29.4, -1, 6, 4, 6, WHITE)
	k.box(0, 33.4, -1, 8, 1.4, 8, roof, M.Slate)
	k.bar({ 0, 34, -1 }, { 0, 56, -1 }, 0.9, OAK, M.Wood)
	for i = 0, 5 do
		k.ball(0, 37.2 + i * 2.7, -1, 1.55, if i % 2 == 0 then TOMATO else WHITE)
	end
	k.ball(0, 56.6, -1, 1.5, OAK, M.Wood)
end

-- Seattle's flying saucer plays at 33 turns a minute.
local function recordNeedle(k: Kit.Kit)
	for i = 0, 2 do
		local a = math.rad(90 + i * 120)
		local c, s = math.cos(a), math.sin(a)
		k.bar({ 13 * c, 0, 13 * s }, { 3 * c, 38, 3 * s }, 2, WHITE)
		k.bar({ 3 * c, 38, 3 * s }, { 8 * c, 60, 8 * s }, 1.6, WHITE)
	end
	k.drum(0, 0, 0, 2, 60, CREAM)
	k.drum(0, 22, 0, 7, 1.4, WHITE)
	k.drum(0, 56, 0, 9, 1.6, WHITE)
	k.drum(0, 57.6, 0, 12.5, 2.6, LIT, M.Neon)
	k.drum(0, 60.2, 0, 18, 1.4, INK)
	k.drum(0, 61.6, 0, 14, 0.2, hex("#34323A"))
	k.drum(0, 61.7, 0, 10.5, 0.2, INK)
	k.drum(0, 61.8, 0, 6, 0.4, TOMATO)
	k.bar({ 0, 62, 0 }, { 0, 82, 0 }, 0.9, STEEL, M.Metal)
	-- The arm lies on the record.
	k.drum(15, 61.6, 6, 2, 3, STEEL, M.Metal)
	k.bar({ 15, 64, 6 }, { 8, 63, -8 }, 0.8, STEEL, M.Metal)
	k.box(7.6, 62, -9, 1.6, 1.2, 2.6, AMBER)
end

-- Rome's arena, still warm from the drum solo.
local function drumArena(k: Kit.Kit)
	local r, n = 24, 18
	k.drum(0, 0, 0, r + 1.5, 1.4, STONE)
	k.drum(0, 1.4, 0, r - 3, 17, hex("#5A4A3F"))
	for tier = 0, 1 do
		for i = 0, n - 1 do
			local a = 2 * math.pi * i / n
			local x, z = (r - 1.4) * math.cos(a), (r - 1.4) * math.sin(a)
			k.box(x, 1.4 + tier * 9.4, z, 2.4, 7.4, 3.6, SAND, nil, 0, math.deg(a), 0)
		end
		k.drum(0, 8.8 + tier * 9.4, 0, r, 2, SAND)
	end
	-- The wall that is left standing.
	for i = 0, 8 do
		local a = math.rad(5 + i * 20)
		local x, z = (r - 1.6) * math.cos(a), (r - 1.6) * math.sin(a)
		k.box(x, 20.2, z, 2.6, 8 - math.abs(i - 4) * 0.8, 8.6, SAND, nil, 0, math.deg(a), 0)
	end
	k.drum(0, 20.2, 0, r - 3.4, 1.4, STEEL, M.Metal)
	k.drum(0, 21, 0, r - 4.4, 1, WHITE)
	k.bar({ -20, 23, -13 }, { 10, 26, 8 }, 1.7, OAK, M.Wood)
	k.bar({ 19, 23, -14 }, { -9, 26, 9 }, 1.7, OAK, M.Wood)
	k.ball(10.6, 26.1, 8.4, 1.5, OAK, M.Wood)
	k.ball(-9.6, 26.1, 9.4, 1.5, OAK, M.Wood)
end

-- London's splinter of glass is the tip of a giant plectrum.
local function plectrum(k: Kit.Kit)
	k.box(0, 0, 0, 34, 6, 28, STONE)
	floors(k, 0, 0, 34, 6, 28, 1, GLASS)
	local w, d, h = 13, 10, 88
	for i = 0, 3 do
		local turn = CFrame.new(0, 6 + h / 2, 0) * CFrame.Angles(0, i * math.pi / 2, 0)
		local a, b = if i % 2 == 0 then w else d, if i % 2 == 0 then d else w
		k.wedge(
			turn * CFrame.new(-a / 2, 0, b / 2),
			a,
			h,
			b,
			if i % 2 == 0 then GLASS else DEEP,
			M.Glass,
			true
		)
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k.bar({ sx * w, 6, sz * d }, { sx * 0.4, 6 + h + 4, sz * 0.4 }, 0.7, WHITE)
		end
	end
	for i = 1, 5 do
		local share = 1 - i / 6.4
		k.box(0, 6 + h * i / 6.4, 0, 2 * w * share + 0.3, 0.7, 2 * d * share + 0.3, WHITE)
	end
	k.ball(0, 98.6, 0, 1, AMBER, M.Neon)
end

-- Singapore's three towers carry a grand piano instead of a pool.
local function pianoDeck(k: Kit.Kit)
	for _, x in { -23, 0, 23 } do
		k.box(x - 2.6, 0, 0, 5, 48, 15, STONE, nil, 0, 0, 3)
		k.box(x + 2.6, 0, 0, 5, 48, 15, WHITE, nil, 0, 0, -3)
		for i = 0, 5 do
			k.box(x, 4 + i * 7.6, 0, 11.4 - i * 0.5, 3, 15.4, GLASS, M.Glass)
		end
	end
	k.box(0, 48, 1, 74, 3, 18, INK)
	k.box(0, 51, -2.5, 72, 1.2, 12, WHITE)
	for i = 0, 26 do
		k.box(-35 + i * 2.7, 51.05, -2.6, 0.25, 1.25, 12.1, INK)
	end
	for i = 0, 25 do
		local step = i % 7
		if step ~= 2 and step ~= 6 then
			k.box(-33.6 + i * 2.7 + 1.3, 52.2, -0.2, 1.5, 1, 7.4, INK)
		end
	end
	k.box(0, 51, 7, 74, 6, 5, INK)
	for _, x in { -26, -9, 12, 28 } do
		k.ball(x, 59, 7, 2.6, GREEN, M.LeafyGrass)
	end
end

-- New York's flat corner house, amplified.
local function flatAmp(k: Kit.Kit)
	local function slice(y: number, h: number, grow: number, color: Color3, material: Enum.Material?)
		for _, side in { -1, 1 } do
			-- A wedge on its side: the sharp edge points at the street.
			local w, d = 11 + grow, 34 + grow
			local cf = CFrame.new(side * w / 2, y + h / 2, 0) * CFrame.Angles(0, 0, -side * math.pi / 2)
			k.wedge(cf, h, w, d, color, material)
		end
	end
	slice(0, 46, 0, BRICK, M.Brick)
	for i = 0, 6 do
		slice(3 + i * 6.2, 2.8, 0.4, GLASS, M.Glass)
	end
	slice(46, 1.6, 2.4, CREAM)
	slice(47.6, 9, -1, CHARCOAL)
	slice(56.6, 1, 0.6, STEEL, M.Metal)
	for i = 0, 3 do
		k.drum(0, 57.6, -5 + i * 6, 1.5, 1.6, STEEL, M.Metal)
		k.box(0, 59.2, -5.6 + i * 6, 0.3, 0.2, 1.4, INK)
	end
	k.box(0, 57.6, 14.5, 8, 3, 1, WALNUT)
end

-- Dubai's needle is an equaliser with the treble all the way up.
local function equaliser(k: Kit.Kit)
	local columns = {
		{ 0, 96, 0 },
		{ -7, 70, 1 },
		{ 7, 78, 1 },
		{ -13.5, 46, 0 },
		{ 13.5, 56, 0 },
		{ -19.5, 26, 2 },
		{ 19.5, 34, 2 },
	}
	k.box(0, 0, 1, 50, 3, 22, STONE)
	for _, c in columns do
		local x, h, z = c[1], c[2], c[3]
		k.box(x, 3, z, 5.8, h, 9, hex("#8FA0AE"), M.Metal)
		k.box(x, 3, z, 3.4, h - 2, 9.6, DEEP, M.Glass)
		local lights = math.floor(h / 9)
		for i = 1, lights do
			local tint = if i > 8 then TOMATO elseif i > 5 then AMBER else hex("#62C48A")
			k.box(x, 3 + h - (lights - i) * 3.2 - 4, z - 4.9, 4.2, 1.7, 0.5, tint, M.Neon)
		end
		k.box(x, 3 + h, z, 4, 2, 6, STEEL, M.Metal)
	end
	k.bar({ 0, 100, 0 }, { 0, 116, 0 }, 0.9, STEEL, M.Metal)
end

-- Shanghai's pearls are mirror balls.
local function mirrorBalls(k: Kit.Kit)
	for i = 0, 2 do
		local a = math.rad(-90 + i * 120)
		local c, s = math.cos(a), math.sin(a)
		k.bar({ 15 * c, 0, 15 * s }, { 3.4 * c, 26, 3.4 * s }, 2.2, WHITE)
		k.drum(3.4 * c, 0, 3.4 * s, 1.5, 62, CREAM)
	end
	k.drum(0, 0, 0, 13, 2, STONE)
	for _, b in { { 23, 9.4, hex("#B0568A") }, { 52, 6.6, hex("#7C62B8") }, { 67, 2.8, hex("#B0568A") } } do
		local y, r = b[1], b[2]
		k.ball(0, y, 0, r, b[3], M.DiamondPlate)
		k.drum(0, y - 0.5, 0, r + 0.25, 1, STEEL, M.Metal)
		for _, share in { -0.55, 0.55 } do
			local ring = r * math.sqrt(1 - share * share)
			k.drum(0, y + r * share - 0.3, 0, ring + 0.25, 0.6, STEEL, M.Metal)
		end
	end
	for i = 0, 4 do
		k.ball(
			3.2 * math.cos(i * 1.26),
			33 + i * 3,
			3.2 * math.sin(i * 1.26),
			1.4,
			hex("#7C62B8"),
			M.DiamondPlate
		)
	end
	k.bar({ 0, 69, 0 }, { 0, 90, 0 }, 0.9, STEEL, M.Metal)
end

-- Yucatan's stepped pyramid, built by a road crew out of amps. The stairs are keys.
local function ampPyramid(k: Kit.Kit)
	for i = 0, 4 do
		local w, y = 48 - i * 9, i * 7
		k.box(0, y, 0, w, 7, w * 0.8, CHARCOAL)
		k.box(0, y + 6.2, 0, w + 0.5, 0.9, w * 0.8 + 0.5, STEEL, M.Metal)
		local front = -w * 0.4
		k.box(0, y + 0.9, front - 0.15, w - 1.6, 4.8, 0.3, hex("#6E5A45"), M.Fabric)
		local cones = math.max(0, math.floor((w - 12) / 9))
		for c = 1, cones do
			local side = if c % 2 == 0 then 1 else -1
			local x = side * (7 + 4.4 * math.floor((c - 1) / 2) * 2)
			if math.abs(x) + 2.4 < w / 2 then
				speaker(k, x, y + 3.3, front - 0.1, 2.1)
			end
		end
	end
	for i = 0, 13 do
		local z = -19.6 - 3.4 + i * 1.43
		k.box(0, i * 2.5, z, 6.4, 2.5, 2.6, if i % 3 == 1 then INK else WHITE)
	end
	k.box(0, 35, 0, 10, 6, 8, WALNUT)
	k.box(0, 35, -4.1, 3, 4.4, 0.3, INK)
	k.box(0, 41, 0, 12, 1.4, 10, STEEL, M.Metal)
end

-- New York's steel crown opens into a trumpet.
local function trumpetCrown(k: Kit.Kit)
	tower(k, 0, 0, 24, 14, 20, STONE, DEEP, 5, 4)
	tower(k, 0, 15, 17, 34, 15, hex("#D5D1CB"), DEEP, 4, 3)
	for i = 0, 5 do
		local r = 8.4 - i * 1.25
		local y = 51 + i * 3.9
		k.disc(0, y, -r * 0.82, r, r * 1.64, if i % 2 == 0 then STEEL else hex("#D3D8E0"), M.Metal)
		for _, a in { -38, 0, 38 } do
			local x = r * 0.7 * math.sin(math.rad(a))
			local up = r * 0.7 * math.cos(math.rad(a))
			k.box(x, y + up - 0.8, -r * 0.82 - 0.1, 1, 1.6, 0.4, LIT, M.Neon, 0, 0, a)
		end
	end
	k.bar({ 0, 74, 0 }, { 0, 92, 0 }, 1, GOLD, M.Metal)
	for i = 0, 4 do
		k.drum(0, 92 + i * 1.1, 0, 0.8 + i * i * 0.24, 1.1, GOLD, M.Metal)
	end
	for _, z in { -1.5, 0, 1.5 } do
		k.bar({ 0.9, 80, z }, { 2.6, 80, z }, 0.7, GOLD, M.Metal)
	end
end

-- Taipei's bamboo tower rings: eight cowbells on top of each other.
local function cowbells(k: Kit.Kit)
	k.box(0, 0, 0, 26, 12, 26, hex("#6F9C92"))
	floors(k, 0, 0, 26, 12, 26, 3, DEEP)
	k.box(0, 12, 0, 16, 5, 16, hex("#6F9C92"))
	for i = 0, 6 do
		local y = 17 + i * 8
		k.box(0, y, 0, 12.6, 2.6, 12.6, hex("#5F9186"))
		k.box(0, y + 2.6, 0, 13.8, 2.4, 13.8, hex("#6F9C92"))
		k.box(0, y + 5, 0, 15, 2.2, 15, hex("#7FAEA3"))
		k.box(0, y + 7.2, 0, 16, 0.8, 16, GOLD, M.Metal)
		k.disc(0, y + 4, -7.3, 1.7, 14.6, GOLD, M.Metal)
	end
	k.box(0, 73, 0, 8, 6, 8, hex("#6F9C92"))
	k.box(0, 79, 0, 5, 4, 5, hex("#5F9186"))
	k.bar({ 0, 83, 0 }, { 0, 98, 0 }, 1.3, GOLD, M.Metal)
end

-- The arch of Paris listens to its own music.
local function headphoneArch(k: Kit.Kit)
	local n, r = 14, 21
	for i = 0, n - 1 do
		local a, b = math.pi * i / n, math.pi * (i + 1) / n
		local function at(angle: number, radius: number): { number }
			return { -radius * math.cos(angle), 24 + radius * 1.05 * math.sin(angle), 0 }
		end
		k.bar(at(a, r), at(b, r), 4.4, CHARCOAL)
		if i > 2 and i < n - 3 then
			k.bar(at(a, r - 2.6), at(b, r - 2.6), 3.4, TOMATO, M.Fabric)
		end
	end
	for _, side in { -1, 1 } do
		k.box(side * 21, 0, 0, 15, 4, 20, SAND)
		k.box(side * 21, 4, 0, 12.6, 3, 17, STONE)
		k.box(side * 22, 7, 0, 3, 18, 5, STEEL, M.Metal)
		local x = side * 20
		k.bar({ x + side * 4.6, 16, 0 }, { x + side * 0.4, 16, 0 }, 17, CHARCOAL)
		k.bar({ x + side * 5.2, 16, 0 }, { x + side * 4.6, 16, 0 }, 11, AMBER, M.Metal)
		k.bar({ x + side * 0.4, 16, 0 }, { x - side * 3.2, 16, 0 }, 15, TOMATO, M.Fabric)
	end
	-- The cable runs off to the park.
	local last = { -21, 7.6, -7 }
	for i = 1, 7 do
		local next_ = { -21 + i * 3.4, if i == 7 then 0.4 else 0.6, -9 - 2.4 * math.sin(i * 1.3) }
		k.bar(last, next_, 0.9, INK)
		last = next_
	end
end

-- New York's spiral museum: records, the big ones on top.
local function recordMuseum(k: Kit.Kit)
	k.box(-17, 0, 4, 20, 19, 20, CREAM)
	k.box(-17, 3, -6.1, 14, 11, 0.4, DEEP, M.Glass)
	k.box(3, 0, 0, 34, 3.4, 26, CREAM)
	for i = 0, 5 do
		local r, y = 11 + i * 1.35, 3.4 + i * 5
		k.drum(9, y, 0, r - 1.6, 1.6, DEEP, M.Glass)
		k.drum(9, y + 1.6, 0, r, 3.4, CREAM)
	end
	k.drum(9, 33.4, 0, 16.6, 0.8, INK)
	k.drum(9, 34.2, 0, 12, 0.2, hex("#34323A"))
	k.drum(9, 34.3, 0, 5.6, 0.4, AMBER)
	k.ball(9, 34, 0, 2.4, GLASS, M.Glass)
	-- One more, on its edge, on the roof next door.
	k.disc(-17, 26.4, 3, 7.4, 1.2, INK)
	k.disc(-17, 26.4, 2.8, 2.6, 1.6, TEAL)
end

-- A Dutch mill that turns on four guitar necks.
local function guitarMill(k: Kit.Kit)
	k.box(0, 0, 0, 26, 2, 26, GREEN, M.Grass)
	for i = 0, 5 do
		k.drum(0, 2 + i * 5.4, 0, 10 - i * 0.95, 5.4, if i == 3 then CREAM else BRICK, M.Brick)
	end
	k.drum(0, 17.6, 0, 11.5, 0.9, OAK, M.Wood)
	k.box(0, 2, -9.6, 4, 7, 1.4, WALNUT, M.Wood)
	for _, x in { -3.4, 3.4 } do
		k.box(x, 23, -6.8, 1.8, 2.6, 0.8, LIT, M.Neon)
	end
	k.box(0, 34.4, 0, 11, 3.4, 13, WALNUT, M.Wood)
	k.box(0, 37.8, 0, 7, 2.4, 13, WALNUT, M.Wood)
	k.bar({ 0, 36, -5 }, { 0, 36, -10.4 }, 2, STEEL, M.Metal)
	for i = 0, 3 do
		local a = math.rad(22 + i * 90)
		local c, s = math.cos(a), math.sin(a)
		local turn = 90 - math.deg(a)
		local function along(
			from: number,
			length: number,
			w: number,
			d: number,
			z: number,
			color: Color3,
			m: Enum.Material?
		)
			local middle = from + length / 2
			k.box(middle * c, 36 + middle * s - length / 2, z, w, length, d, color, m, 0, 0, turn)
		end
		along(1, 24, 2.2, 0.8, -9.6, WALNUT, M.Wood)
		along(25, 5.4, 3.6, 0.8, -9.6, OAK, M.Wood)
		for f = 0, 4 do
			along(5 + f * 4.4, 0.4, 2.4, 0.4, -10.1, STEEL, M.Metal)
		end
	end
	k.disc(0, 36, -11, 2, 0.8, GOLD, M.Metal)
end

-- Amsterdam's crooked canal houses, tuned from low to high.
local function xylophoneRow(k: Kit.Kit)
	local colors = { TOMATO, AMBER, hex("#E3C64B"), GREEN, TEAL, hex("#4B78B8"), PLUM }
	for i, color in colors do
		local x, h = -27 + (i - 1) * 9, 40 - i * 3
		k.box(x, 0, 0, 8.6, h, 16, color)
		k.box(x, h, 0, 6.4, 2.4, 16, color)
		k.box(x, h + 2.4, 0, 4, 2.4, 16, color)
		k.box(x, h + 4.8, 0, 2, 1.4, 16.2, WHITE)
		for row = 0, math.floor((h - 12) / 6.4) do
			for _, side in { -2, 2 } do
				k.box(
					x + side,
					8.4 + row * 6.4,
					-8.1,
					2.2,
					3.8,
					0.4,
					if (row + i) % 3 == 0 then LIT else DEEP,
					M.Glass
				)
			end
		end
		k.box(x, 0, -8.1, 2.6, 5.6, 0.4, WALNUT, M.Wood)
		k.disc(x, h + 1.4, -8.2, 0.9, 0.5, STEEL, M.Metal)
	end
	k.box(0, 0, -15, 66, 0.4, 9, hex("#4F8FB0"), M.Glass)
	-- The mallets rest on the roofs.
	k.bar({ -30, 51, -3 }, { -6, 41, -5 }, 1, OAK, M.Wood)
	k.ball(-5, 40.6, -5, 2.4, TOMATO)
	k.bar({ 33, 36, 2 }, { 12, 38, -3 }, 1, OAK, M.Wood)
	k.ball(11, 38, -3, 2.4, TOMATO)
end

-- A house of the Minang, its horns blown like horns.
local function hornHouse(k: Kit.Kit)
	for i = -4, 4 do
		for _, z in { -6, 6 } do
			k.box(i * 5.6, 0, z, 1.2, 6, 1.2, WALNUT, M.Wood)
		end
	end
	k.box(0, 6, 0, 52, 1.2, 18, WALNUT, M.Wood)
	k.box(0, 7.2, 0, 50, 10, 16, hex("#8A3B2A"), M.Wood)
	k.box(0, 8.4, -8.1, 50.4, 1.4, 0.4, GOLD, M.Metal)
	k.box(0, 14.8, -8.1, 50.4, 1.4, 0.4, GOLD, M.Metal)
	for i = -4, 4 do
		if i ~= 0 then
			k.box(i * 5.4, 10.2, -8.1, 2.8, 4, 0.4, INK)
		end
	end
	for i = 0, 5 do
		k.box(0, i * 1.2, -14 + i * 1.1, 6, 1.2, 1.4, if i % 2 == 0 then WHITE else INK)
	end
	k.box(0, 7.2, -9.4, 7, 8, 3, hex("#8A3B2A"), M.Wood)
	k.box(0, 7.4, -11, 3.4, 5.6, 0.3, INK)
	local roof = hex("#4A4038")
	k.box(0, 17, 0, 34, 5, 14, roof, M.Slate)
	k.box(0, 21, 0, 18, 7, 10, roof, M.Slate)
	-- Each half of the roof sags in the middle and climbs to a horn.
	for _, layer in { { 27, 17.2, 19, 15 }, { 18, 23, 13, 11 }, { 9.5, 28, 8, 8 } } do
		local reach, y, d, rise = layer[1], layer[2], layer[3], layer[4]
		for _, side in { -1, 1 } do
			local last = { 0, y }
			for i = 1, 4 do
				local share = i / 4
				local x, up = side * reach * share, y + rise * share ^ 2.4
				local dx, dy = x - last[1], up - last[2]
				local length = math.sqrt(dx * dx + dy * dy)
				local turn = -math.deg(math.atan2(dy, math.abs(dx))) * side
				k.box(
					(x + last[1]) / 2,
					(up + last[2]) / 2,
					0,
					length + 0.6,
					4.6 - share * 1.8,
					d * (1.05 - share * 0.55),
					roof,
					M.Slate,
					0,
					0,
					turn
				)
				last = { x, up }
			end
			local x, up = last[1], last[2]
			k.bar({ x, up + 1.4, 0 }, { x + side * 2.6, up + 8, 0 }, 1.1, GOLD, M.Metal)
			for i = 0, 2 do
				k.drum(x + side * (2.6 + i * 0.3), up + 7.6 + i * 0.8, 0, 0.8 + i * 0.6, 0.8, GOLD, M.Metal)
			end
		end
	end
end

-- London's pickle: shake it and it rattles.
local function shaker(k: Kit.Kit)
	local radii = { 9.4, 10.6, 11.4, 11.9, 12, 11.8, 11.2, 10.2, 8.8, 7, 4.8, 2.4 }
	k.drum(0, 0, 0, 13, 1.6, STONE)
	for i, r in radii do
		local y = 1.6 + (i - 1) * 5.6
		k.drum(0, y, 0, r, 5.6, if i % 2 == 0 then DEEP else GLASS, M.Glass)
		k.drum(0, y + 5, 0, r + 0.25, 0.7, WHITE)
	end
	-- Two stripes wind up around it.
	for start = 0, 1 do
		for i = 1, #radii - 1 do
			local a = start * math.pi + i * 0.62
			local b = a + 0.62
			local y = 1.6 + (i - 1) * 5.6
			local ra, rb = radii[i] + 0.4, radii[i + 1] + 0.4
			k.bar(
				{ ra * math.cos(a), y, ra * math.sin(a) },
				{ rb * math.cos(b), y + 5.6, rb * math.sin(b) },
				1.5,
				AMBER
			)
		end
	end
	k.ball(0, 69, 0, 2.2, AMBER)
end

-- In the order they stand, from the store's end of the town to the other: the first half behind the north row of
-- plots, the second behind the south row. Tall ones stand apart, so every one has its own piece of sky.
local ORDER: { { name: string, build: Builder } } = {
	{ name = "leaning_drums", build = leaningDrums },
	{ name = "xylophone_row", build = xylophoneRow },
	{ name = "tuning_fork", build = tuningFork },
	{ name = "cymbal_hall", build = cymbalHall },
	{ name = "fretboard", build = fretboard },
	{ name = "amp_pyramid", build = ampPyramid },
	{ name = "microphone", build = microphone },
	{ name = "skewer_hall", build = skewerHall },
	{ name = "equaliser", build = equaliser },
	{ name = "drum_arena", build = drumArena },
	{ name = "mirror_balls", build = mirrorBalls },
	{ name = "guitar_mill", build = guitarMill },

	{ name = "headphone_arch", build = headphoneArch },
	{ name = "metronome", build = metronome },
	{ name = "record_museum", build = recordMuseum },
	{ name = "speaker_twins", build = speakerTwins },
	{ name = "horn_house", build = hornHouse },
	{ name = "record_needle", build = recordNeedle },
	{ name = "piano_deck", build = pianoDeck },
	{ name = "trumpet_crown", build = trumpetCrown },
	{ name = "flat_amp", build = flatAmp },
	{ name = "plectrum", build = plectrum },
	{ name = "shaker", build = shaker },
	{ name = "cowbells", build = cowbells },
}

local Landmarks = {}

Landmarks.COUNT = #ORDER

-- `x0` and `x1`: where the rows begin and end; `z`: how far their middles are from the street.
function Landmarks.build(x0: number, x1: number, z: number, parent: Instance)
	local row = #ORDER / 2
	for i, landmark in ORDER do
		local folder = Instance.new("Folder")
		folder.Name = "Landmark_" .. landmark.name
		local side = if i <= row then 1 else -1
		local x = x0 + (x1 - x0) * ((i - 1) % row) / (row - 1)
		local at = CFrame.new(x, 0, side * z)
		if side < 0 then
			at *= CFrame.Angles(0, math.pi, 0)
		end
		landmark.build(Kit.at(at, folder, "Landmark"))
		folder.Parent = parent
	end
end

return Landmarks
