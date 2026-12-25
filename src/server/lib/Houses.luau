--!strict
-- What the town sees of a studio (D60, the page "Gedung Studio" in Figma): each is a giant piece of studio gear. A combo
-- amplifier, a metronome over a keyboard, a drum with the whole kit on it, a tape machine, and a mixing desk under a
-- microphone. The rooms inside are in lib/Shells.
--
-- Plain colours of the town (config/town), Glass only for windows, Neon only for a small pilot lamp: large bright faces
-- in Neon hurt the eyes in the sun (D61). What sticks out at the sides and at the back stays within 0.9 studs: two studios
-- stand 2 studs apart. No two colours lie in one plane, or they would flicker (tests/Houses).
--
-- Coordinates as in lib/Shells: x from the left wall as seen from the street, y from the ground, z from the front.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local town = require(Shared:WaitForChild("config"):WaitForChild("town") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any

local C: { [string]: Color3 } = {}
for name, value in town.colors do
	C[name] = Color3.fromHex(value)
end
C.oak, C.glass = Color3.fromHex("#B9844F"), Color3.fromHex("#A9D3DC")

local M = Enum.Material
local RIGHT, LEFT, UP, AWAY = Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, Vector3.zAxis -- as seen from the street
local DOOR_W, DOOR_H = Layout.DOOR_WIDTH, 9.4

-- w, d, t: width, depth and height of the walls; walls, front, roof: a kit (lib/Kit) for each folder; x0, x1: the two sides
-- of the door; name: of the studio.
export type House = {
	w: number,
	d: number,
	t: number,
	walls: any,
	front: any,
	roof: any,
	x0: number,
	x1: number,
	name: string,
}

local Houses = {}
Houses.DOOR_H = DOOR_H

-- Tools ------------------------------------------------------------------------------

-- A box from corner to corner.
local function span(
	k: any,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	color: Color3,
	material: Enum.Material?
): Part
	return k.box((x0 + x1) / 2, y0, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, color, material)
end

-- A kit's own x runs to the left.
local function flip(v: Vector3): Vector3
	return Vector3.new(-v.X, v.Y, v.Z)
end

-- A wedge around `middle`. Its right angle lies towards -`up` and +`corner`.
local function wedge(
	k: any,
	middle: Vector3,
	thick: number,
	rise: number,
	run: number,
	corner: Vector3,
	color: Color3
): BasePart
	local y, z = UP, flip(corner)
	return k.put(
		"Wedge",
		CFrame.fromMatrix(flip(middle), y:Cross(z), y, z),
		Vector3.new(thick, rise, run),
		color
	)
end

-- A flat side of the house to put things on: `u` to the right and `v` up, for somebody who looks at it, `n` out of it.
type Face = {
	-- u, v: middle; n: how far its back is from the wall; turn: against the clock, in degrees.
	box: (
		u: number,
		v: number,
		n: number,
		w: number,
		h: number,
		deep: number,
		color: Color3,
		material: Enum.Material?,
		turn: number?
	) -> Part,
	disc: (
		u: number,
		v: number,
		n: number,
		r: number,
		deep: number,
		color: Color3,
		material: Enum.Material?
	) -> Part,
	rod: (u0: number, v0: number, u1: number, v1: number, n: number, thick: number, color: Color3) -> Part,
	-- A right triangle in a box around u, v; its right angle lies at (cu, cv), each 1 or -1.
	tri: (
		u: number,
		v: number,
		n: number,
		run: number,
		rise: number,
		deep: number,
		cu: number,
		cv: number,
		color: Color3
	) -> Part,
}

local function face(k: any, origin: Vector3, u: Vector3, v: Vector3): Face
	local U, V = flip(u), flip(v)
	local N = U:Cross(V)
	local out = flip(N)
	local function at(a: number, b: number, n: number): Vector3
		return origin + u * a + v * b + out * n
	end
	return {
		box = function(a, b, n, w, h, deep, color, material, turn)
			local q = math.rad(turn or 0)
			local x, y = U * math.cos(q) + V * math.sin(q), V * math.cos(q) - U * math.sin(q)
			local cf = CFrame.fromMatrix(flip(at(a, b, n + deep / 2)), x, y, N)
			return k.put("Block", cf, Vector3.new(w, h, deep), color, material)
		end,
		disc = function(a, b, n, r, deep, color, material)
			local cf = CFrame.fromMatrix(flip(at(a, b, n + deep / 2)), N, U, V)
			return k.put("Cylinder", cf, Vector3.new(deep, 2 * r, 2 * r), color, material)
		end,
		rod = function(a0, b0, a1, b1, n, thick, color)
			local from, to = at(a0, b0, n), at(a1, b1, n)
			return k.bar({ from.X, from.Y, from.Z }, { to.X, to.Y, to.Z }, thick, color)
		end,
		tri = function(a, b, n, run, rise, deep, cu, cv, color)
			local y, z = V * -cv, U * cu
			local cf = CFrame.fromMatrix(flip(at(a, b, n + deep / 2)), y:Cross(z), y, z)
			return k.put("Wedge", cf, Vector3.new(deep, rise, run), color)
		end,
	}
end

local function frontOf(k: any): Face
	return face(k, Vector3.zero, RIGHT, UP)
end
-- An upright side that looks at the street, `z` behind the front.
local function upright(k: any, z: number): Face
	return face(k, Vector3.new(0, 0, z), RIGHT, UP)
end
local function backOf(k: any, m: House): Face
	return face(k, Vector3.new(m.w, 0, m.d), LEFT, UP)
end
-- The left side and the right one, both seen from outside.
local function flanks(k: any, m: House): { Face }
	return {
		face(k, Vector3.new(0, 0, m.d), -AWAY, UP),
		face(k, Vector3.new(m.w, 0, 0), AWAY, UP),
	}
end
-- A slope from y0, z0 at the front up to y1, z1.
local function slope(k: any, y0: number, z0: number, y1: number, z1: number): Face
	return face(k, Vector3.new(0, y0, z0), RIGHT, Vector3.new(0, y1 - y0, z1 - z0).Unit)
end

-- Writes on a board of a Face, one line for each entry: its text, how far over the middle of the board, how high its
-- capitals are and how wide it may get.
local LINE = 1.74 -- a line of Montserrat is this much higher than its capitals
type Line = { text: string, up: number, high: number, wide: number }
local function write(board: Part, tint: Color3, lines: { Line })
	local gui: SurfaceGui = Blocks.boardText(board, lines[1].text, tint)
	gui.Face = Enum.NormalId.Back -- a Face lays its boards with their back to the front
	local first = gui:FindFirstChildOfClass("TextLabel") :: TextLabel
	for i, line in lines do
		local label = if i == 1 then first else first:Clone()
		label.Text = line.text
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5 - line.up / board.Size.Y)
		label.Size = UDim2.fromScale(line.wide / board.Size.X, line.high * LINE / board.Size.Y)
		label.Parent = gui
	end
end

-- "BAND ROOM 2" in two lines: "BAND", "ROOM 2".
local function twoLines(name: string): (string, string)
	local first, rest = string.match(name, "^(%S+)%s+(.+)$")
	return first or name, rest or ""
end

-- Walls ------------------------------------------------------------------------------

-- Back and sides: 0.2 studs for the town and 0.15 for the room, which `lining` is for. The sides begin at the street and the
-- front ends beside them, so that two colours never meet in one plane at the corner.
local function sides(m: House, outer: Color3, back: Color3, lining: Color3, inner: Enum.Material)
	local k, w, d, T = m.walls, m.w, m.d, m.t
	Kit.solid(k.box(w / 2, 0, d - 0.1, w, T, 0.2, back))
	k.box(w / 2, 0, d - 0.275, w - 0.4, T, 0.15, lining, inner)
	for _, side in { 0, 1 } do
		local x, into = side * w, 1 - 2 * side
		Kit.solid(k.box(x + into * 0.1, 0, (d - 0.2) / 2, 0.2, T, d - 0.2, outer))
		k.box(x + into * 0.275, 0, d / 2, 0.15, T, d - 0.4, lining, inner)
	end
end

type Hole = { x0: number, x1: number, y0: number, y1: number }

-- The front from x `a` to `b` with one opening, and the glass in it.
local function wall(m: House, a: number, b: number, hole: Hole, color: Color3)
	local k = m.front
	local x0, x1 = math.max(a, 0.2), math.min(b, m.w - 0.2)
	Kit.solid(span(k, x0, x1, 0, hole.y0, 0, 0.6, color))
	span(k, x0, x1, hole.y1, m.t, 0, 0.6, color)
	Kit.solid(span(k, x0, hole.x0, hole.y0, hole.y1, 0, 0.6, color))
	Kit.solid(span(k, hole.x1, x1, hole.y0, hole.y1, 0, 0.6, color))
	local pane = span(k, hole.x0, hole.x1, hole.y0, hole.y1, 0.27, 0.37, C.glass, M.Glass)
	Kit.solid(pane)
	pane.Transparency = 0.72
	pane.CastShadow = false
end

-- Round an opening, with `uprights` bars in it.
local function frame(m: House, hole: Hole, color: Color3, uprights: number)
	local f, out = frontOf(m.front), 0.18
	local middle, wide = (hole.x0 + hole.x1) / 2, hole.x1 - hole.x0
	f.box(middle, hole.y0, -0.3, wide + 0.6, 0.5, 0.3 + out + 0.2, color)
	f.box(middle, hole.y1, -0.3, wide + 0.6, 0.5, 0.3 + out, color)
	for i = 0, uprights + 1 do
		local x = hole.x0 + wide * i / (uprights + 1)
		f.box(x, (hole.y0 + hole.y1) / 2, -0.3, 0.36, hole.y1 - hole.y0, 0.3 + out, color)
	end
end

local function door(m: House, color: Color3, trim: Color3)
	local k = m.front
	span(k, m.x0, m.x1, DOOR_H, m.t, 0, 0.6, color)
	k.box(m.w / 2, DOOR_H - 0.2, 0.2, DOOR_W, 0.3, 0.6, trim)
	for _, x in { m.x0 + 0.15, m.x1 - 0.15 } do
		Kit.solid(k.box(x, 0, 0.22, 0.4, DOOR_H, 0.62, trim))
	end
end

-- The five kinds -----------------------------------------------------------------------

-- A combo amplifier: its windows are loudspeakers, the panel with the knobs leans back, and it has a handle on top.
function Houses.garage_booth(m: House, lining: Color3, inner: Enum.Material)
	local w, d, T = m.w, m.d, m.t
	sides(m, C.tomato, C.tomato, lining, inner)
	local f = frontOf(m.front)
	local a, y = 4.8, 6.6 -- from the middle of a loudspeaker to its edge; how high it sits
	local leg = a - a * math.tan(math.pi / 8)
	for _, side in { { 0, m.x0, 7.2 }, { m.x1, w, w - 7.2 } } do
		local x = side[3]
		wall(m, side[1], side[2], { x0 = x - a, x1 = x + a, y0 = y - a, y1 = y + a }, C.linen)
		for _, cu in { -1, 1 } do
			for _, cv in { -1, 1 } do
				f.tri(x + cu * (a - leg / 2), y + cv * (a - leg / 2), -0.6, leg, leg, 0.6, cu, cv, C.linen)
			end
		end
		for i = 0, 7 do -- the basket
			local q = math.rad(45 * i)
			f.box(x + math.sin(q) * a, y + math.cos(q) * a, -0.3, 4.35, 0.8, 0.75, C.charcoal, nil, -45 * i)
		end
		for _, turn in { 0, 90 } do
			f.box(x, y, -0.28, 2 * a, 0.3, 0.3, C.charcoal, nil, turn)
		end
		f.disc(x, y, -0.25, 1.9, 0.5, C.charcoal)
		f.disc(x, y, 0.1, 1.15, 0.35, C.aluminium)
	end
	door(m, C.linen, C.charcoal)
	-- The door of the garage, rolled up.
	m.front.bar({ m.x0 + 0.2, DOOR_H - 0.5, 1.4 }, { m.x1 - 0.2, DOOR_H - 0.5, 1.4 }, 1.5, C.aluminium)
	m.front.box(w / 2, DOOR_H - 1.5, 0.8, DOOR_W - 0.5, 0.35, 0.2, C.aluminium)
	-- The cabinet round the cloth, with its piping.
	for _, u in { 0.6, w - 0.6 } do
		f.box(u, T / 2, 0, 1.2, T, 0.7, C.tomato)
	end
	for _, u in { 1.32, w - 1.32 } do
		f.box(u, 6.9, 0, 0.24, 11, 0.4, C.chalk)
	end
	for _, ends in { { 1.2, m.x0 }, { m.x1, w - 1.2 } } do
		f.box((ends[1] + ends[2]) / 2, 0.5, 0, ends[2] - ends[1], 1, 0.5, C.charcoal)
	end
	local board = f.box(w / 2, 13.6, 0, w - 2.4, 2.6, 0.55, C.charcoal)
	f.box(w / 2, 12.2, 0, w - 2.4, 0.24, 0.62, C.chalk)
	write(board, C.cream, { { text = m.name, up = 0, high = 1.55, wide = 24 } })

	-- The head.
	local k = m.roof
	local y0, rise, run = T + 0.3, 6.2, 5.2
	local top = y0 + rise
	span(k, 0, w, y0, top, run, d, C.tomato)
	wedge(k, Vector3.new(w / 2, y0 + rise / 2, run / 2), w - 2.4, rise, run, AWAY, C.charcoal)
	for _, x in { 0.6, w - 0.6 } do
		local at = Vector3.new(x, y0 + rise / 2 + 0.25, run / 2 - 0.35)
		wedge(k, at, 1.2, rise + 0.5, run + 0.5, AWAY, C.tomato)
	end
	local p, middle = slope(k, y0, 0, top, run), math.sqrt(rise ^ 2 + run ^ 2) / 2
	p.box(w / 2, middle, 0, w - 5, middle * 1.44, 0.18, C.cream)
	for i, turn in { -40, 25, 60, -10, 35, -65 } do
		local u, q = 1.8 + i * 4.2, math.rad(turn)
		p.disc(u, middle, 0.18, 1.35, 0.9, C.charcoal)
		local mark = { u - math.sin(q) * 0.72, middle + math.cos(q) * 0.72 }
		p.box(mark[1], mark[2], 1.08, 0.28, 1.1, 0.12, C.chalk, nil, turn)
	end
	p.disc(31, middle, 0.18, 0.95, 0.5, C.aluminium)
	p.disc(31, middle, 0.68, 0.66, 0.35, C.amber, M.Neon)
	for _, x in { 9, w - 9 } do -- the handle
		k.box(x, top, 15, 1.6, 2.2, 3, C.aluminium)
	end
	k.box(w / 2, top + 1.7, 15, 18, 0.9, 2.2, C.charcoal)
	for _, x in { 0.7, w - 0.7 } do -- the corners
		for _, z in { d - 0.7, run + 0.5 } do
			k.box(x, top - 1.5, z, 1.9, 1.9, 1.9, C.aluminium)
		end
	end
	-- Slots at the back, a grip on either side.
	local b = backOf(m.walls, m)
	b.box(w / 2, 8.2, 0, w - 5, 9.6, 0.3, C.charcoal)
	for i = 0, 3 do
		b.box(w / 2, 5.4 + i * 1.9, 0.3, w - 9, 0.6, 0.15, C.graphite)
	end
	for _, g in flanks(m.walls, m) do
		g.box(d / 2, 10.4, 0, 7.4, 3, 0.3, C.charcoal)
		g.box(d / 2, 10.4, 0.3, 5.4, 0.8, 0.45, C.aluminium)
		g.box(d / 2, 0.5, 0, d - 0.4, 1, 0.3, C.charcoal)
	end
end

-- A metronome over a row of piano keys, sampler pads on both sides.
function Houses.practice_room(m: House, lining: Color3, inner: Enum.Material)
	local w, d, T = m.w, m.d, m.t
	sides(m, C.teal, C.teal, lining, inner)
	local f = frontOf(m.front)
	for _, ends in { { 0, m.x0 }, { m.x1, w } } do
		local a, b = ends[1], ends[2]
		local hole = { x0 = a + 1.7, x1 = b - 1.7, y0 = 2.2, y1 = 9.2 }
		wall(m, a, b, hole, C.teal)
		frame(m, hole, C.cream, 3)
		f.box((a + b) / 2, 0.75, 0, b - a, 1.5, 0.35, C.charcoal)
	end
	door(m, C.teal, C.cream)

	-- The keys: an awning over the whole front.
	local k = m.roof
	local p, long = slope(k, 12.9, -2.9, 15.4, 0.3), math.sqrt(2.5 ^ 2 + 3.2 ^ 2)
	local keys = 15
	local each = w / keys
	p.box(w / 2, long / 2, -0.5, w + 0.4, long, 0.5, C.charcoal)
	for i = 0, keys - 1 do
		p.box((i + 0.5) * each, long / 2 - 0.1, 0, each - 0.2, long + 0.2, 0.4, C.chalk)
	end
	for i = 1, keys - 1 do
		if i % 7 ~= 3 and i % 7 ~= 0 then
			p.box(i * each, long * 0.66, 0.4, each * 0.56, long * 0.68, 0.4, C.charcoal)
		end
	end
	span(k, 0.6, w - 0.6, T + 0.3, T + 0.6, 0.6, d - 0.6, C.graphite)
	for _, b in
		{
			{ -0.3, w + 0.3, -0.3, 0.7 },
			{ -0.3, w + 0.3, d - 0.7, d + 0.3 },
			{ -0.3, 0.7, 0.7, d - 0.7 },
			{ w - 0.7, w + 0.3, 0.7, d - 0.7 },
		}
	do
		span(k, b[1], b[2], T, T + 2, b[3], b[4], C.cream)
	end
	local board = frontOf(k).box(w / 2, T + 1.55, 0.3, 23, 3.1, 0.5, C.charcoal)
	write(board, C.cream, { { text = m.name, up = 0, high = 1.6, wide = 21.4 } })

	-- The metronome.
	local cx, z0, z1 = w / 2, 6.5, 16.5
	local zc, deep = (z0 + z1) / 2, z1 - z0
	local y = T + 3.2
	span(k, cx - 9.4, cx + 9.4, y - 2.6, y, z0 - 0.8, z1 + 0.8, C.charcoal)
	local high, low, tip = 20, 15.6, 6
	local run = (low - tip) / 2
	span(k, cx - tip / 2, cx + tip / 2, y, y + high, z0, z1, C.walnut)
	local s = upright(k, z0)
	local faceHigh, faceTip = 16.4, 4.6
	local faceRun = (12.4 - faceTip) / 2
	s.box(cx, y + 1.4 + faceHigh / 2, 0, faceTip, faceHigh, 0.3, C.cream)
	for _, i in { -1, 1 } do
		local at = Vector3.new(cx + i * (tip + run) / 2, y + high / 2, zc)
		wedge(k, at, deep, high, run, RIGHT * -i, C.walnut)
		s.tri(
			cx + i * (faceTip + faceRun) / 2,
			y + 1.4 + faceHigh / 2,
			0,
			faceRun,
			faceHigh,
			0.3,
			-i,
			-1,
			C.cream
		)
	end
	s.box(cx, y + 9.8, 0.3, 0.9, 14, 0.12, C.charcoal)
	for i = 0, 5 do
		local wide = if i % 2 == 0 then 3.1 else 1.7
		for _, side in { -1, 1 } do
			local u = cx + side * (0.9 + wide * 0.28)
			s.box(u, y + 5.4 + i * 2, 0.3, wide * 0.5, 0.34, 0.1, C.charcoal)
		end
	end
	-- Its arm, with the weight.
	local q, py = math.rad(17), y + 2.6
	s.rod(cx, py, cx + math.sin(q) * 18.6, py + math.cos(q) * 18.6, 0.95, 0.5, C.aluminium)
	s.box(cx + math.sin(q) * 11.4, py + math.cos(q) * 11.4, 0.6, 3.4, 2.6, 0.9, C.amber, nil, -17)
	s.disc(cx, py, 0.3, 1.15, 1, C.tomato)
	span(k, cx - tip / 2 - 0.5, cx + tip / 2 + 0.5, y + high, y + high + 1.3, z0 - 0.5, z1 + 0.5, C.charcoal)
	k.box(cx, y + 2, z1 + 0.1, 8, 10, 0.3, C.charcoal)
	k.bar({ cx + 6, y + 5, zc }, { cx + 9.4, y + 5, zc }, 0.9, C.aluminium) -- the key that winds it up
	k.box(cx + 9.6, y + 3.4, zc, 0.7, 3.2, 1.5, C.amber)
	-- A practice pad and its sticks, for who looks down.
	k.drum(w - 10, T + 0.6, d - 9.5, 5, 0.9, C.charcoal)
	k.drum(w - 10, T + 1.5, d - 9.5, 4.2, 0.25, C.linen)
	k.bar({ w - 14.5, T + 2.1, d - 12 }, { w - 5.6, T + 2.1, d - 8.4 }, 0.55, C.oak)
	k.bar({ w - 14, T + 2.1, d - 7.4 }, { w - 5.4, T + 2.1, d - 10.4 }, 0.55, C.oak)

	-- Pads on both sides, a scale of bars at the back.
	local pads = { C.cream, C.amber, C.cream, C.tomato, C.mustard, C.cream, C.tomato, C.cream }
	for _, g in flanks(m.walls, m) do
		g.box(d / 2, 7.6, 0, 23.4, 12, 0.25, C.charcoal)
		for i, color in pads do
			local column, row = (i - 1) % 4, (i - 1) // 4
			g.box(d / 2 + (column - 1.5) * 5.6, 4.8 + row * 5.6, 0.25, 4.7, 4.7, 0.4, color)
		end
	end
	local b = backOf(m.walls, m)
	for i, h in { 3, 5, 8, 11, 9, 12, 7, 4 } do
		local color = if h > 10 then C.amber else C.cream
		b.box(w / 2 + (i - 4.5) * 4.6, 1.6 + h / 2, 0, 3.2, h, 0.3, color)
	end
end

-- The shell of a drum, with hoops and lugs, and the whole kit on its roof.
function Houses.band_room(m: House, lining: Color3, inner: Enum.Material)
	local w, d, T = m.w, m.d, m.t
	sides(m, C.mustard, C.mustard, lining, inner)
	local f = frontOf(m.front)
	for _, ends in { { 0, m.x0 }, { m.x1, w } } do
		local a, b = ends[1], ends[2]
		local hole = { x0 = a + 2.5, x1 = b - 2.5, y0 = 2.3, y1 = 9.2 }
		wall(m, a, b, hole, C.mustard)
		frame(m, hole, C.charcoal, 3)
		for i = -1, 1 do -- air holes with a light behind them
			local u = (a + b) / 2 + i * 5.6
			f.disc(u, 13, 0, 1.75, 0.35, C.charcoal)
			f.disc(u, 13, 0.2, 1.25, 0.25, C.lamp)
		end
	end
	door(m, C.mustard, C.charcoal)
	for _, side in { -1, 1 } do -- crossed sticks over the door
		f.rod(w / 2 - side * 4, 12.1, w / 2 + side * 3.6, 15.9, 0.5 + 0.25 * side, 0.62, C.oak)
		f.disc(w / 2 + side * 3.75, 15.98, 0.15 + 0.25 * side, 0.58, 0.7, C.chalk)
	end
	-- Hoops and lugs.
	local function lug(g: Face, u: number)
		g.rod(u, 1.6, u, T - 1.4, 0.42, 0.4, C.aluminium)
		g.box(u, 9.2, 0, 1.2, 2.8, 0.7, C.aluminium)
	end
	for _, ends in { { -0.5, m.x0 }, { m.x1, w + 0.5 } } do
		f.box((ends[1] + ends[2]) / 2, 0.8, 0, ends[2] - ends[1], 1.6, 0.5, C.chalk)
	end
	for _, u in { 1.2, m.x0 - 1.2, m.x1 + 1.2, w - 1.2 } do
		lug(f, u)
	end
	local flank = flanks(m.walls, m)
	for _, side in { { flank[1], d, 4 }, { flank[2], d, 4 }, { backOf(m.walls, m), w, 5 } } :: { any } do
		local g, long, n = side[1], side[2], side[3]
		g.box(long / 2, 0.8, 0, long, 1.6, 0.5, C.chalk)
		for i = 0, n - 1 do
			lug(g, long * (i + 0.5) / n)
		end
	end
	local k = m.roof
	span(k, -0.7, w + 0.7, T - 1.4, T + 1, -0.7, 0.5, C.chalk)
	span(k, -0.7, w + 0.7, T - 1.4, T + 1, d - 0.3, d + 0.7, C.chalk)
	span(k, -0.7, 0.3, T - 1.4, T + 1, 0.5, d - 0.3, C.chalk)
	span(k, w - 0.3, w + 0.7, T - 1.4, T + 1, 0.5, d - 0.3, C.chalk)
	span(k, 0.3, w - 0.3, T + 0.3, T + 0.6, 0.7, d - 0.3, C.graphite)
	local y = T + 1.6
	span(k, 4, w - 4, y - 1, y, 3, 32, C.charcoal)

	-- The kick drum, with the name.
	local r, cx, cy = 7.4, w / 2, y + 7.9
	local s = upright(k, 5)
	s.disc(cx, cy, -11, r, 11, C.walnut)
	s.disc(cx, cy, -0.4, r + 0.5, 1.2, C.chalk)
	s.disc(cx, cy, -11.8, r + 0.5, 1.2, C.chalk)
	s.disc(cx, cy, 0.8, r - 0.4, 0.15, C.cream)
	s.disc(cx, cy, 0.95, 5.9, 0.08, C.walnut)
	s.disc(cx, cy, 1.03, 5.45, 0.08, C.cream)
	local sheet = s.box(cx, cy, 1.08, 8, 6.4, 0.05, C.cream) -- only to write on
	sheet.Transparency = 1
	local first, second = twoLines(m.name)
	write(sheet, C.charcoal, {
		{ text = first, up = 1.35, high = 2.5, wide = 7.4 },
		{ text = second, up = -1.35, high = 2.5, wide = 7.4 },
	})
	for _, i in { -1, 1 } do
		k.bar({ cx + i * 5.6, cy - 4, 7 }, { cx + i * 9, y, 4.4 }, 0.6, C.aluminium)
		-- Rack toms, leaning to the drummer.
		local tom, lean = Vector3.new(cx + i * 4.6, cy + r + 1.6, 10.6), Vector3.new(i * 0.06, 0.94, 0.34)
		local function along(q: number): { number }
			local at = tom + lean * q
			return { at.X, at.Y, at.Z }
		end
		k.bar(along(0), along(4.6), 8, C.walnut)
		for _, q in { 0.2, 4.4 } do
			k.bar(along(q - 0.4), along(q + 0.4), 8.6, C.chalk)
		end
		k.bar({ cx + i * 1.2, cy + r - 1, 11.4 }, { cx + i * 3, tom.Y + 1.4, 11.6 }, 0.7, C.aluminium)
		-- Floor toms.
		local fx, fz = cx + i * 14.6, 15.5
		k.drum(fx, y + 2.2, fz, 5.3, 7.4, C.walnut)
		for _, q in { 2.1, 8.9 } do
			k.drum(fx, y + q, fz, 5.7, 0.8, C.chalk)
		end
		for leg = 0, 2 do
			local g = math.rad(120 * leg + 30)
			k.drum(fx + 5.5 * math.cos(g), y, fz + 5.5 * math.sin(g), 0.32, 6, C.aluminium)
		end
		-- Cymbals on their stands.
		local top = Vector3.new(cx + i * 17.2, y + 19.6 + i, 25.5)
		k.drum(top.X, y, top.Z, 0.4, top.Y - y, C.aluminium)
		for leg = 0, 2 do
			local g = math.rad(120 * leg + 90)
			local foot = { top.X + 3.6 * math.cos(g), y + 0.2, top.Z + 3.6 * math.sin(g) }
			k.bar({ top.X, y + 4, top.Z }, foot, 0.45, C.aluminium)
		end
		local out = Vector3.new(-i * 0.2, 1, -0.2).Unit
		local rim, bell = top + out * 0.4, top + out * 1.1
		k.bar({ top.X, top.Y, top.Z }, { rim.X, rim.Y, rim.Z }, 12.6, C.amber)
		k.bar({ rim.X, rim.Y, rim.Z }, { bell.X, bell.Y, bell.Z }, 3, C.mustard)
	end
	k.drum(cx, y, 26.5, 0.7, 3.6, C.aluminium) -- the stool
	k.drum(cx, y + 3.6, 26.5, 2.7, 1.3, C.charcoal)
end

-- A tape machine: two reels over two level meters, and the keys over the door.
function Houses.recording_studio(m: House, lining: Color3, inner: Enum.Material)
	local w, d, T = m.w, m.d, m.t
	sides(m, C.walnut, C.cream, lining, inner)
	local f = frontOf(m.front)
	for i, ends in { { 0, m.x0 }, { m.x1, w } } do
		local a, b = ends[1], ends[2]
		local x0 = a + (if i == 1 then 3.4 else 2.4)
		local x1 = b - (if i == 1 then 2.4 else 3.4)
		local hole = { x0 = x0, x1 = x1, y0 = 2.4, y1 = 9.4 }
		wall(m, a, b, hole, C.cream)
		frame(m, hole, C.walnut, 3)
		f.box((a + b) / 2, 0.75, 0, b - a, 1.5, 0.35, C.charcoal)
		-- A level meter with a needle.
		local u, v = (x0 + x1) / 2, 14.9
		f.box(u, v, 0, 13.4, 6.8, 0.4, C.charcoal)
		f.box(u, v, 0.4, 12.2, 5.6, 0.12, C.lamp)
		for j = 0, 6 do
			local turn = -48 + 16 * j
			local q = math.rad(turn)
			local color = if j > 4 then C.tomato else C.charcoal
			local at = { u + math.sin(q) * 5.9, v - 3.2 + math.cos(q) * 5 }
			f.box(at[1], at[2], 0.52, 0.34, 0.95, 0.08, color, nil, -turn * 0.85)
		end
		local q = math.rad(if i == 1 then 22 else 8)
		f.rod(u, v - 2.6, u + math.sin(q) * 4.7, v - 2.6 + math.cos(q) * 4.7, 0.72, 0.26, C.charcoal)
		f.disc(u, v - 2.55, 0.52, 0.8, 0.3, C.charcoal)
	end
	door(m, C.cream, C.walnut)
	-- Back, forward, play, stop, record.
	f.box(w / 2, 14.9, 0, 15.4, 3.8, 0.5, C.charcoal)
	for i = 0, 4 do
		local u = w / 2 + (i - 2) * 2.86
		f.box(u, 14.9, 0.5, 2.4, 2.8, 1.1, if i == 4 then C.tomato else C.chalk)
		if i == 4 then
			f.disc(u, 14.9, 1.6, 0.65, 0.08, C.chalk)
		elseif i == 2 then
			f.tri(u - 0.1, 15.2, 1.6, 1.2, 0.62, 0.08, -1, -1, C.charcoal)
			f.tri(u - 0.1, 14.6, 1.6, 1.2, 0.62, 0.08, -1, 1, C.charcoal)
		elseif i == 3 then
			f.box(u, 14.9, 1.6, 1, 1, 0.08, C.charcoal)
		else -- an arrow against a line
			local q = if i == 1 then 1 else -1
			f.tri(u - q * 0.15, 15.2, 1.6, 0.95, 0.62, 0.08, -q, -1, C.charcoal)
			f.tri(u - q * 0.15, 14.6, 1.6, 0.95, 0.62, 0.08, -q, 1, C.charcoal)
			f.box(u + q * 0.52, 14.9, 1.6, 0.28, 1.24, 0.08, C.charcoal)
		end
	end

	-- The deck, upright at the front, falling away to the back between two cheeks of wood.
	local k = m.roof
	local y, high, thick, tail = T + 0.3, 19, 6, 4.4
	local fall = high - tail
	span(k, 1.4, w - 1.4, y, y + high, 0, thick, C.cream)
	span(k, 1.4, w - 1.4, y, y + tail, thick, d, C.cream)
	wedge(
		k,
		Vector3.new(w / 2, y + tail + fall / 2, (thick + d) / 2),
		w - 2.8,
		fall,
		d - thick,
		-AWAY,
		C.cream
	)
	local foot = T + 0.02 -- a little over the ceiling, which the room sees beside them
	for _, x in { 0.575, w - 0.575 } do
		span(k, x - 0.825, x + 0.825, foot, y + high + 0.8, -0.7, thick, C.walnut)
		-- Beyond the edge of the ceiling at the back, or the two would flicker.
		span(k, x - 0.825, x + 0.825, foot, y + tail + 0.8, thick, d + 0.02, C.walnut)
		wedge(
			k,
			Vector3.new(x, y + tail + 0.8 + fall / 2, (thick + d) / 2),
			1.65,
			fall,
			d - thick,
			-AWAY,
			C.walnut
		)
	end
	local g = frontOf(k)
	g.box(w / 2, y + high / 2, 0, w - 5, high - 1.8, 0.3, C.charcoal)
	local v = y + 10.2
	for i, u in { 14.6, w - 14.6 } do
		g.disc(u, v, 0.3, if i == 1 then 6.3 else 5, 1, C.walnut) -- the tape on it
		g.disc(u, v, 1.3, 7.5, 0.3, C.aluminium)
		for j = 0, 2 do
			local q = math.rad(120 * j + (if i == 1 then 10 else 48))
			g.disc(u + math.sin(q) * 4.35, v + math.cos(q) * 4.35, 1.5, 1.95, 0.14, C.charcoal)
		end
		g.disc(u, v, 1.55, 1.75, 0.35, C.amber)
		g.disc(u, v, 1.9, 0.6, 0.2, C.charcoal)
	end
	-- The tape goes past the heads.
	local low = y + 3.4
	for _, u in { 23.4, w - 23.4 } do
		g.disc(u, low, 0.3, 1, 1.2, C.aluminium)
	end
	g.box(w / 2, low + 0.5, 0.3, 9.6, 3.2, 1.5, C.aluminium)
	g.box(w / 2, low + 1.2, 1.8, 7.6, 0.8, 0.1, C.tomato)
	g.rod(13.2, v - 7, 23.4, low - 0.9, 0.8, 0.32, C.walnut)
	g.rod(w - 13.2, v - 5.6, w - 23.4, low - 0.9, 0.8, 0.32, C.walnut)
	g.rod(23.4, low - 0.95, w - 23.4, low - 0.95, 0.8, 0.32, C.walnut)
	local board = g.box(w / 2, y + 14.4, 0.3, 14.6, 5.2, 0.35, C.cream)
	local first, second = twoLines(m.name)
	write(board, C.charcoal, {
		{ text = first, up = 1.2, high = 1.75, wide = 12.8 },
		{ text = second, up = -1.1, high = 1.75, wide = 12.8 },
	})
	-- Slots in the slope, for who looks down.
	local up = Vector3.new(0, fall, thick - d)
	local p = face(k, Vector3.new(w, y + tail, d), LEFT, up.Unit)
	for i = 0, 4 do
		p.box(w / 2, up.Magnitude * 0.24 + i * 4.6, 0, w - 22, 1.5, 0.16, C.charcoal)
	end

	local b = backOf(m.walls, m)
	b.box(w / 2, 0.75, 0, w, 1.5, 0.3, C.charcoal)
	b.box(w / 2, 10.5, 0, w - 14, 9, 0.25, C.charcoal)
	for i = 0, 3 do
		b.box(w / 2, 7.5 + 2 * i, 0.25, w - 19, 0.8, 0.15, C.graphite)
	end
	for _, side in flanks(m.walls, m) do
		side.box(d / 2, 0.75, 0, d - 0.4, 1.5, 0.3, C.charcoal)
		side.box(d / 2, 11.4, 0, 12, 3.6, 0.25, C.charcoal)
		side.box(d / 2, 11.4, 0.25, 9.4, 1, 0.5, C.aluminium)
	end
end

-- A mixing desk with nine channels, level lights along the front, rack units at the sides, and a microphone that can be
-- seen from everywhere.
function Houses.pro_studio(m: House, lining: Color3, inner: Enum.Material)
	local w, d, T = m.w, m.d, m.t
	sides(m, C.charcoal, C.charcoal, lining, inner)
	local f = frontOf(m.front)
	for _, i in { -1, 1 } do
		local a, b = if i < 0 then 0 else m.x1, if i < 0 then m.x0 else w
		local hole = { x0 = a + 2.4, x1 = b - 2.4, y0 = 1.6, y1 = 9.5 }
		wall(m, a, b, hole, C.charcoal)
		frame(m, hole, C.amber, 4)
		-- Level lights, louder away from the door.
		local start = if i < 0 then m.x0 - 1.8 else m.x1 + 1.8
		f.box((a + b) / 2, 15.4, 0, b - a - 1.6, 5.4, 0.3, C.graphite)
		for j = 0, 9 do
			local color = if j < 6 then C.lamp elseif j < 8 then C.amber else C.tomato
			f.box(start + i * (j + 0.5) * 2.88, 15.4, 0.3, 2.1, 3.8, 0.3, color)
		end
	end
	door(m, C.charcoal, C.amber)
	f.box(w / 2, 15.4, 0, 10, 5.4, 0.45, C.cream)
	f.disc(w / 2, 15.4, 0.45, 2.1, 0.3, C.charcoal)
	f.disc(w / 2, 15.4, 0.7, 1.45, 0.25, C.tomato, M.Neon)

	-- The desk.
	local k = m.roof
	local y, rise, run, front = T + 1, 11, 13.5, -1.4
	local top = y + rise
	span(k, 0, w, T, y, front, 0, C.cream)
	span(k, 1.5, w - 1.5, y - 0.7, top, front + run, d - 1.5, C.charcoal)
	wedge(k, Vector3.new(w / 2, y + rise / 2, front + run / 2), w - 3, rise, run, AWAY, C.graphite)
	for _, x in { 0.75, w - 0.75 } do
		span(k, x - 0.75, x + 0.75, y - 0.7, top + 0.9, front + run, d - 1, C.cream)
		local at = Vector3.new(x, y + rise / 2 + 0.45, front + run / 2 - 0.35)
		wedge(k, at, 1.5, rise + 0.9, run + 0.7, AWAY, C.cream)
	end
	local p = slope(k, y, front, top, front + run)
	local caps = { C.cream, C.cream, C.amber, C.cream, C.tomato, C.cream, C.amber, C.cream, C.cream }
	local turns = { -50, 30, 65, -15, 0, 40, -60, 20, -30 }
	for i, high in { 4.6, 7.2, 5.4, 8.6, 6.4, 8, 5, 6.8, 4 } do
		local u, q = w / 2 + (i - 5) * 7.4, math.rad(turns[i])
		p.box(u, 6.2, 0, 0.9, 8.6, 0.14, C.charcoal)
		p.box(u, high, 0.14, 4, 2.1, 1.3, caps[i])
		p.disc(u, 13.6, 0, 1.75, 1.1, if i % 3 == 2 then C.cream else C.teal)
		local mark = { u - math.sin(q) * 0.95, 13.6 + math.cos(q) * 0.95 }
		p.box(mark[1], mark[2], 1.1, 0.34, 1.4, 0.1, C.charcoal, nil, turns[i])
	end
	-- The bridge with the name.
	local bridge = front + run + 0.4
	span(k, 12, w - 12, top, top + 5, bridge, bridge + 4, C.charcoal)
	local board = upright(k, bridge).box(w / 2, top + 2.5, 0, 44, 3.6, 0.25, C.cream)
	write(board, C.charcoal, { { text = m.name, up = 0, high = 2.5, wide = 30 } })

	-- The microphone: two half rounds with a block between them, ribs in front and behind.
	local cx, cz, deep, r = w / 2, 33, 11, 9
	k.drum(cx, top, cz, 9.5, 1.4, C.graphite)
	k.drum(cx, top + 1.4, cz, 7.2, 1.2, C.amber)
	k.drum(cx, top + 2.6, cz, 2.2, 6, C.aluminium)
	k.box(cx, top + 6.4, cz, 7, 3.4, 7, C.charcoal)
	local low = top + 8 + r
	local high = low + 13
	local mid = (low + high) / 2
	local s = upright(k, cz - deep / 2)
	for _, v in { low, high } do
		s.disc(cx, v, -deep, r, deep, C.aluminium)
	end
	span(k, cx - r, cx + r, low, high, cz - deep / 2, cz + deep / 2, C.aluminium)
	for _, g in { s, face(k, Vector3.new(2 * cx, 0, cz + deep / 2), LEFT, UP) } do
		g.disc(cx, high, 0, r - 1.1, 0.22, C.charcoal)
		g.disc(cx, low, 0, r - 1.1, 0.22, C.charcoal)
		g.box(cx, mid, 0, 2 * r - 2.2, high - low, 0.22, C.charcoal)
		for i = -2, 2 do
			local u = i * 2.9
			local half = math.sqrt((r - 0.6) ^ 2 - (math.abs(u) + 0.7) ^ 2)
			g.box(cx + u, mid, 0.22, 1.4, high - low + 2 * half, 0.7, C.chalk)
		end
		g.box(cx, mid, 0, 2 * r + 1.4, 4.2, 1.5, C.amber)
	end
	span(k, cx - r - 0.7, cx + r + 0.7, mid - 2.1, mid + 2.1, cz - deep / 2, cz + deep / 2, C.amber)
	s.disc(cx, mid, 1.5, 1.5, 0.4, C.charcoal)
	s.disc(cx, mid, 1.9, 1, 0.25, C.tomato, M.Neon)

	-- Two rack units on either side, slots at the back.
	local knobs = { C.cream, C.amber, C.teal }
	for _, g in flanks(m.walls, m) do
		for i = 0, 1 do
			local v = 6.4 + i * 8.6
			g.box(d / 2, v, 0, d - 8, 7.4, 0.35, C.graphite)
			for _, q in { -1, 1 } do
				g.box(d / 2 + q * (d / 2 - 6), v, 0.35, 0.9, 5.4, 0.5, C.aluminium)
			end
			for q = 0, 1 do
				g.disc(d / 2 - 11.4 + q * 6.4, v, 0.35, 2.3, 0.55, knobs[(i + q) % 3 + 1])
			end
			g.box(d / 2 + 7.2, v, 0.35, 14, 1.8, 0.15, if i == 1 then C.lamp else C.amber)
		end
	end
	local b = backOf(m.walls, m)
	for i = 0, 2 do
		b.box(w / 2, 5 + i * 5.8, 0, w - 8, 4.8, 0.35, C.graphite)
		b.box(w / 2, 5 + i * 5.8, 0.35, w - 20, 1, 0.12, C.charcoal)
	end
end

return Houses
