--!strict
-- What the streets of the town are furnished with (D58, "Kit jalan" on the page "Gaya Peta" in Figma): piano keys for a
-- crossing, level meters for road marks, lamps that are microphones on a boom, fences of faders. Only blocks, cylinders
-- and balls, and only looks: nobody bumps into any of it. All with a kit of lib/Kit: x to the right as seen from the
-- street, z away from it, y up from the ground.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local town = require(Shared:WaitForChild("config"):WaitForChild("town") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any

local C: { [string]: Color3 } = {}
for name, value in town.colors do
	C[name] = Color3.fromHex(value)
end
local NEON = Enum.Material.Neon

local Props = {}
Props.colors = C

-- On the lane ------------------------------------------------------------------------

-- One octave from kerb to kerb, `across` wide along z.
function Props.crossing(k: any, x: number, z: number, across: number)
	local long, pitch = town.crossing, across / 8
	k.box(x, 0, z, long + 0.7, 0.03, across, C.charcoal)
	for i = 0, 7 do
		k.box(x, 0.03, z - across / 2 + (i + 0.5) * pitch, long, 0.04, pitch - 0.12, C.chalk)
	end
	for _, after in { 1, 2, 4, 5, 6 } do
		k.box(
			x + long * 0.19,
			0.07,
			z - across / 2 + after * pitch,
			long * 0.62,
			0.04,
			pitch * 0.56,
			C.charcoal
		)
	end
end

-- Five bars of a level meter, louder along x (`way` 1) or against it (-1).
function Props.mark(k: any, x: number, z: number, way: number)
	for i = 1, 5 do
		k.box(x + way * (i - 3) * 1.35, 0, z, 0.75, 0.04, 0.3 + i * 0.4, if i == 5 then C.amber else C.chalk)
	end
end

-- On the sidewalk --------------------------------------------------------------------

-- A record, the pads of a sampler, or a speaker, 3.4 studs wide.
Props.TILES = 3
function Props.tile(k: any, x: number, z: number, kind: number)
	if kind == 1 then
		k.drum(x, 0, z, 1.7, 0.04, C.charcoal)
		k.drum(x, 0.03, z, 1.16, 0.04, C.graphite)
		k.drum(x, 0.06, z, 0.7, 0.04, C.amber)
		k.drum(x, 0.09, z, 0.16, 0.04, C.chalk)
	elseif kind == 2 then
		k.box(x, 0, z, 3.4, 0.04, 3.4, C.charcoal)
		for i, color in { C.chalk, C.teal, C.amber, C.tomato } do
			local dx, dz = (i - 1) % 2 * 2 - 1, (i - 1) // 2 * 2 - 1
			k.box(x + dx * 0.78, 0.04, z + dz * 0.78, 1.36, 0.05, 1.36, color)
		end
	else
		k.box(x, 0, z, 3.4, 0.04, 3.4, C.graphite)
		k.drum(x, 0.03, z, 1.45, 0.04, C.chalk)
		k.drum(x, 0.06, z, 1.2, 0.04, C.charcoal)
		k.drum(x, 0.09, z, 0.5, 0.04, C.aluminium)
	end
end

-- A street lamp: a microphone hangs from a boom, over whatever lies `way` (1 or -1) along z.
function Props.lamp(k: any, x: number, z: number, way: number)
	k.drum(x, 0, z, 0.95, 0.3, C.charcoal)
	k.drum(x, 0.3, z, 0.19, 8.9, C.charcoal)
	k.drum(x, 9, z, 0.44, 0.95, C.amber)
	k.bar({ x, 8.75, z - way * 1.9 }, { x, 10.75, z + way * 3.7 }, 0.24, C.cream)
	k.drum(x, 8.1, z - way * 1.9, 0.37, 1.2, C.charcoal)
	local out = z + way * 3.7
	k.drum(x, 9.5, out, 0.38, 1.4, C.charcoal)
	k.drum(x, 9.25, out, 0.68, 0.28, C.cream)
	k.ball(x, 8.6, out, 0.82, C.lamp, NEON)
	k.drum(x, 8.52, out, 0.845, 0.13, C.charcoal)
end

-- The same on a straight stand, for paths and yards.
function Props.stand(k: any, x: number, z: number)
	k.drum(x, 0, z, 0.8, 0.25, C.charcoal)
	k.drum(x, 0.25, z, 0.17, 7.6, C.charcoal)
	k.drum(x, 5.4, z, 0.34, 0.7, C.amber)
	k.drum(x, 7.7, z, 0.36, 1.3, C.charcoal)
	k.ball(x, 9.6, z, 0.75, C.lamp, NEON)
	k.drum(x, 9.5, z, 0.775, 0.13, C.charcoal)
end

-- A flight case with a cushion on it. `turn`: 0 along the street; `plain`: without its rails and castors, for where
-- many of them stand. Returns the case.
function Props.bench(k: any, x: number, z: number, turn: number, plain: boolean?): Part
	local a = math.rad(turn)
	local cos, sin = math.cos(a), math.sin(a)
	-- `bx` along the bench, `bz` across it.
	local function box(
		bx: number,
		y: number,
		bz: number,
		w: number,
		h: number,
		d: number,
		color: Color3
	): Part
		return k.box(x + bx * cos + bz * sin, y, z - bx * sin + bz * cos, w, h, d, color, nil, 0, turn)
	end
	local case = box(0, 0.4, 0, 4.9, 1.45, 2, C.charcoal)
	box(0, 1.85, 0, 4.8, 0.4, 2.1, C.amber)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			box(sx * 2.5, 0.3, sz * 1.05, 0.4, 1.75, 0.4, C.aluminium)
		end
	end
	if plain then
		return case
	end
	for _, s in { -1, 1 } do
		box(s * 1.7, 0, 0, 0.5, 0.4, 1.7, C.graphite)
		box(0, 1.35, s * 1.02, 4.7, 0.14, 0.14, C.aluminium)
	end
	return case
end

-- A tom full of shrubs and flowers, standing at height `y`; 3.5 studs high at scale 1.
function Props.pot(k: any, x: number, y: number, z: number, s: number, color: Color3)
	k.drum(x, y + 0.2 * s, z, 1.35 * s, 1.9 * s, color)
	k.drum(x, y, z, 1.5 * s, 0.3 * s, C.cream)
	k.drum(x, y + 1.9 * s, z, 1.5 * s, 0.3 * s, C.cream)
	k.drum(x, y + 2.12 * s, z, 1.3 * s, 0.1 * s, C.walnut)
	for i = 0, 5 do
		local a = i * math.pi / 3 + 0.3
		k.box(
			x + 1.38 * s * math.sin(a),
			y + 0.65 * s,
			z + 1.38 * s * math.cos(a),
			0.2 * s,
			0.9 * s,
			0.16 * s,
			C.charcoal,
			nil,
			0,
			math.deg(a)
		)
	end
	for _, b in
		{
			{ 0, 2.65, 0.1, 0.85, C.fern },
			{ -0.6, 2.4, -0.45, 0.58, C.fern },
			{ 0.68, 2.5, -0.2, 0.62, C.sage },
			{ -0.55, 2.55, 0.6, 0.55, C.moss },
			{ 0.2, 3.35, -0.3, 0.17, C.amber },
			{ 0.85, 3, 0.2, 0.17, C.chalk },
			{ -0.7, 2.95, -0.75, 0.17, C.tomato },
		}
	do
		k.ball(x + b[1] * s, y + b[2] * s, z + b[3] * s, b[4] * s, b[5])
	end
end

-- Around the plots -------------------------------------------------------------------

-- A hedge from x0 to x1, clipped like the bars of an equaliser, one part for each. `s`: how high.
local BARS = { 0.45, 0.8, 0.55, 0.75, 1, 0.85, 0.5, 0.65 }
function Props.hedge(k: any, x0: number, x1: number, z: number, width: number, s: number)
	local n = math.max(1, math.round((x1 - x0) / width))
	local w = (x1 - x0) / n
	for i = 0, n - 1 do
		local high = BARS[i % #BARS + 1] * s * 4.6
		local bar = k.box(
			x0 + (i + 0.5) * w,
			-0.1,
			z,
			w - 0.12,
			high,
			1.9 * math.max(1, s),
			if i % 2 == 0 then C.fern else C.teal
		)
		bar.CastShadow = false
	end
end

-- The fence of a free plot from x0 to x1: faders on a rail, their caps set like a wave.
local CAPS = { "tomato", "amber", "cream", "teal" }
function Props.faders(k: any, x0: number, x1: number, z: number)
	k.box((x0 + x1) / 2, 0, z, x1 - x0, 0.35, 0.5, C.charcoal)
	local n = math.round((x1 - x0) / town.fader)
	for i = 0, n do
		local x = math.clamp(x0 + (x1 - x0) * i / n, x0 + 0.8, x1 - 0.8)
		local cap = C[CAPS[i // 5 % #CAPS + 1]]
		local y = 1.05 + 0.5 * math.sin(i * math.pi / 5 - 0.6)
		k.box(x, 0.35, z, 0.36, 2.35, 0.36, C.graphite)
		k.box(x, y, z, 1.5, 0.66, 1.05, cap)
		k.box(x, y + 0.27, z, 1.54, 0.12, 1.09, if cap == C.cream then C.graphite else C.chalk)
	end
end

-- Grass mown like the grooves of a record, `r` studs from its middle to its edge.
function Props.record(k: any, x: number, z: number, r: number, label: Color3)
	for i, share in { 1, 0.88, 0.76, 0.64, 0.52, 0.4, 0.29 } do
		k.drum(x, 0, z, r * share, 0.035 * i, if i % 2 == 1 then C.moss else C.sage)
	end
	k.drum(x, 0, z, r * 0.17, 0.3, label)
	k.drum(x, 0.3, z, r * 0.035, 0.45, C.chalk)
end

-- A strip of tape on a dark plate, with something written on it. Returns the tape.
function Props.board(k: any, x: number, z: number, text: string): Part
	k.box(x, 0, z + 0.45, 0.8, 5.4, 0.5, C.graphite)
	k.box(x, 4.6, z, 15, 5, 0.5, C.charcoal)
	local tape = k.box(x, 5.4, z - 0.32, 13.2, 3.4, 0.14, C.cream, nil, 0, 0, 1.5)
	Blocks.boardText(tape, text)
	return tape
end

-- A hill of five steps, like records on a pile. `r` studs wide at the bottom, `top` high.
local STEPS = { 1, 0.83, 0.66, 0.49, 0.32 }
local GREENS = { C.fern, C.moss, C.sage, C.moss, C.sage }
function Props.hill(k: any, x: number, z: number, r: number, top: number)
	local high = top / #STEPS
	for i, share in STEPS do
		k.drum(x, (i - 1) * high - 0.2, z, r * share, high + 0.2, GREENS[i])
	end
end

-- How high such a hill is `d` studs from its middle.
function Props.hillHeight(d: number, r: number, top: number): number
	local height = 0
	for i, share in STEPS do
		if d < r * share then
			height = top * i / #STEPS
		end
	end
	return height
end

return Props
