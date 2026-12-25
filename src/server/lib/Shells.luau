--!strict
-- The studios themselves (D54). Each kind looks like a kind of place where records have really been made: a brick
-- garage, a low block building at the side of a road, a brick corner shop with a neon sign, a white town house with
-- sash windows, and a round tower over its rooms. Inside they are treated like real ones: foam, fabric panels, wood
-- slats that scatter the sound, bass traps in the corners, clouds under the ceiling.
--
-- A shell is four folders: "Walls", "Front" (what stands between the street and the room), "Roof" (everything over
-- the walls, the ceiling too) and "Inside". Front and Roof step aside on the screen of whoever wants to look in
-- (client/world/Roofs). Nothing on a wall comes further into the room than studio/Layout.WALL, where gear begins.
--
-- Coordinates: x from the left wall as seen from in front of the door, y from the ground, z from the front.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any

local boardText, boxIn, label = Blocks.boardText, Blocks.boxIn, Blocks.label
local hex = Color3.fromHex
local M = Enum.Material
local GROUND, FLOOR_TOP = Blocks.GROUND, Blocks.FLOOR_TOP
local FLOOR = FLOOR_TOP - GROUND -- the same from the ground up
local DOOR_W, DOOR_H = Layout.DOOR_WIDTH, 9.4
local SILL = 1.2 -- under the ceiling, the end of what hangs on the walls
local LINED = 0.35 -- how thick a wall is with its lining; the treatment on it has 0.25 more

local CREAM, WHITE, INK = hex("#F3E7D1"), hex("#FAF6EF"), hex("#1B1A1D")
local STEEL, GLASS = hex("#AEB4BE"), hex("#A9D3DC")
local WALNUT, OAK, GOLD, LIT = hex("#6F4429"), hex("#B9844F"), hex("#F2A33A"), hex("#FFE3B0")
local LAMP = hex("#FFF1DC") -- the light itself: warm, but whiter than the strip it comes from
local TOMATO, TEAL, RED = hex("#DE5A3E"), hex("#2E8C86"), hex("#E0453A")
local SLATE, STONE, IRON = hex("#4B4E59"), hex("#C9C2B4"), hex("#222125")

local Shells = {}

-- The sign over the door (PlotBuilder): underside and top from the plot's frame up, and how far in front.
Shells.SIGN = { low = GROUND + DOOR_H + 0.5, high = GROUND + DOOR_H + 2.3, front = -0.55, back = -0.25 }

type Face = "back" | "left" | "right"
type Make = {
	w: number,
	d: number,
	t: number, -- height of the walls
	walls: any, -- Kit, one for each folder
	front: any,
	roof: any,
	inside: any,
	x0: number, -- the two sides of the door
	x1: number,
}

local function solid(p: BasePart): BasePart
	return Kit.solid(p)
end

-- Walls ----------------------------------------------------------------------------

-- Back and sides: `outer` is what the town sees, `lining` what the room does.
local function sides(m: Make, outer: Color3, material: Enum.Material, lining: Color3, inner: Enum.Material)
	local k, w, d, T = m.walls, m.w, m.d, m.t
	solid(k.box(w / 2, 0, d - 0.1, w, T, 0.2, outer, material))
	k.box(w / 2, 0, d - 0.275, w - 0.4, T, 0.15, lining, inner)
	for _, side in { 0, 1 } do
		local x = side * w
		local into = 1 - 2 * side
		solid(k.box(x + into * 0.1, 0, d / 2, 0.2, T, d - 0.4, outer, material))
		k.box(x + into * 0.275, 0, d / 2, 0.15, T, d - 0.4, lining, inner)
	end
end

-- The front on one side of the door, from x `a` to `b`, with a window in it and a low one near the ceiling. `win`:
-- sill and top of the glass, and how much wall stays beside it; `bars`: upright (at least) and level bars of the window.
local function frontSide(
	m: Make,
	a: number,
	b: number,
	color: Color3,
	material: Enum.Material,
	frame: Color3,
	win: { number },
	bars: { number }
)
	local k, T = m.front, m.t
	local sill, top, beside = win[1], win[2], win[3]
	local middle, long = (a + b) / 2, b - a
	local gx0, gx1 = a + beside, b - beside
	local high0, high1 = T - 3.6, T - 1.3 -- the window near the ceiling
	local upright = math.max(bars[1], math.floor((gx1 - gx0) / 4.2 + 0.5) - 1)
	solid(k.box(middle, 0, 0.3, long, sill, 0.6, color, material))
	k.box(middle, top, 0.3, long, high0 - top, 0.6, color, material)
	k.box(middle, high1, 0.3, long, T - high1, 0.6, color, material)
	for _, x in { (a + gx0) / 2, (b + gx1) / 2 } do
		solid(k.box(x, sill, 0.3, beside, top - sill, 0.6, color, material))
		k.box(x, high0, 0.3, beside, high1 - high0, 0.6, color, material)
	end
	for i, span in { { sill, top }, { high0, high1 } } do
		local y0, y1 = span[1], span[2]
		local pane = k.box(middle, y0, 0.32, gx1 - gx0, y1 - y0, 0.1, GLASS, M.Glass)
		pane.Transparency = 0.72
		pane.CastShadow = false
		if i == 1 then
			solid(pane)
		end
		k.box(middle, y0 - 0.15, 0.1, gx1 - gx0 + 0.6, 0.25, 0.7, frame)
		k.box(middle, y1 - 0.05, 0.14, gx1 - gx0 + 0.3, 0.25, 0.35, frame)
		for j = 0, upright + 1 do
			local x = gx0 + (gx1 - gx0) * j / (upright + 1)
			k.box(x, y0, 0.18, 0.22, y1 - y0, 0.3, frame)
		end
	end
	for i = 1, bars[2] do
		k.box(middle, sill + (top - sill) * i / (bars[2] + 1) - 0.08, 0.2, gx1 - gx0, 0.16, 0.24, frame)
	end
end

local function overDoor(m: Make, color: Color3, material: Enum.Material, frame: Color3)
	local k = m.front
	k.box(m.w / 2, DOOR_H, 0.3, DOOR_W, m.t - DOOR_H, 0.6, color, material)
	k.box(m.w / 2, DOOR_H - 0.2, 0.2, DOOR_W, 0.3, 0.6, frame)
	for _, x in { m.x0 + 0.15, m.x1 - 0.15 } do
		solid(k.box(x, 0, 0.22, 0.4, DOOR_H, 0.62, frame))
	end
end

-- The treatment --------------------------------------------------------------------

-- A piece on a wall: `u` along the wall (x at the back, z at the sides).
local function onWall(
	m: Make,
	face: Face,
	u: number,
	y: number,
	long: number,
	high: number,
	deep: number,
	color: Color3,
	material: Enum.Material?,
	tilt: number?
): Part
	local k = m.inside
	if face == "back" then
		return k.box(u, y, m.d - LINED - deep / 2, long, high, deep, color, material, tilt)
	end
	local x = if face == "left" then LINED + deep / 2 else m.w - LINED - deep / 2
	return k.box(x, y, u, deep, high, long, color, material, 0, 0, tilt)
end

-- Foam with wedges.
local function foam(m: Make, face: Face, u: number, y: number, long: number, high: number, color: Color3)
	onWall(m, face, u, y, long, high, 0.1, color:Lerp(INK, 0.25), M.Fabric)
	local n = math.floor(high / 1.05 + 0.5)
	for i = 1, n do
		local at = y + (i - 0.5) * high / n - 0.14
		local ridge = onWall(m, face, u, at, long - 0.1, 0.28, 0.2, color, M.Fabric, 45)
		ridge.CastShadow = false
	end
end

-- A panel, or two over each other where the wall is high.
local function panel(m: Make, face: Face, u: number, y: number, long: number, high: number, color: Color3)
	if high < 8.5 then
		onWall(m, face, u, y, long, high, 0.2, color, M.Fabric)
		return
	end
	local low = math.floor(high * 0.62 * 10 + 0.5) / 10
	onWall(m, face, u, y, long, low, 0.2, color, M.Fabric)
	onWall(m, face, u, y + low + 0.35, long, high - low - 0.35, 0.2, color:Lerp(INK, 0.18), M.Fabric)
end

-- Wood slats of different depths, which scatter the sound.
local DEPTHS = { 0.24, 0.1, 0.19, 0.06, 0.22, 0.13, 0.24, 0.08 }
local function slats(m: Make, face: Face, u: number, y: number, long: number, high: number, color: Color3)
	onWall(m, face, u, y, long, high, 0.04, color:Lerp(INK, 0.55), M.Wood)
	local n = math.floor(long / 0.75 + 0.5)
	for i = 1, n do
		local at = u - long / 2 + (i - 0.5) * long / n
		local bar = onWall(m, face, at, y, long / n * 0.62, high, DEPTHS[i % #DEPTHS + 1], color, M.Wood)
		bar.CastShadow = false
	end
end

-- Pieces next to each other on a wall, from `a` to `b` along it, each about `each` wide. `draw` gets its number, its
-- middle and its width.
local function along(
	a: number,
	b: number,
	each: number,
	gap: number,
	draw: (i: number, u: number, long: number) -> ()
)
	local n = math.max(1, math.floor((b - a + gap) / (each + gap) + 0.5))
	local long = (b - a - (n - 1) * gap) / n
	for i = 1, n do
		draw(i, a + (i - 1) * (long + gap) + long / 2, long)
	end
end

-- Bass traps: high up in the two corners at the back, clear of the gear.
local function traps(m: Make, color: Color3)
	local y = 4
	local high = m.t - SILL - y
	for _, side in { -1, 1 } do
		local x = m.w / 2 + side * (m.w / 2 - 1)
		m.inside.box(x, y, m.d - 1, 1.9, high, 0.7, color, M.Fabric, 0, side * 45)
	end
end

-- A light over the opening to the room; red means that they are recording.
local function recordingLight(m: Make, z: number, opening: number)
	m.inside.box(m.w / 2, 5.85, z, opening + 0.6, 0.3, 0.3, IRON, M.Metal)
	m.inside.box(m.w / 2, 6.15, z, 2.6, 0.8, 0.3, IRON)
	m.inside.box(m.w / 2, 6.3, z - 0.17, 2.2, 0.5, 0.05, RED, M.Neon)
end

-- The ceiling, with clouds that keep the sound from bouncing, and lamps down both sides, so that every corner has light
-- (tests/Map). `more`: for rooms whose walls are dark.
local LIGHT = 4.2 -- of all lamps of a room together
local function ceiling(m: Make, color: Color3, cloud: Color3, rows: number, more: number?)
	local k, w, d, T = m.roof, m.w, m.d, m.t
	k.box(w / 2, T, d / 2, w, 0.3, d, color)
	for i = 1, rows do
		local z = d * (i - 0.5) / rows
		k.box(w / 2, T - 0.9, z, w * 0.55, 0.35, d / rows * 0.55, cloud, M.Fabric)
		for _, side in { -1, 1 } do
			local strip = k.box(w / 2 + side * w * 0.36, T - 0.12, z, 0.5, 0.12, d / rows * 0.6, LIT, M.Neon)
			local light = Instance.new("PointLight")
			light.Color = LAMP
			light.Range = math.clamp(w, 42, 60) -- 60 is the most there is
			light.Brightness = LIGHT / (2 * rows) * (more or 1)
			light.Shadows = false
			light.Parent = strip
		end
	end
end

-- The five kinds -------------------------------------------------------------------

local kinds: { [string]: (Make) -> () } = {}

-- A brick garage at the end of a driveway: gable roof, the door rolled up, foam and blankets on the walls.
function kinds.garage_booth(m: Make)
	local w, d, T = m.w, m.d, m.t
	local rail = T - SILL -- where the treatment ends
	local brick, trim = hex("#A55642"), WHITE
	sides(m, brick, M.Brick, hex("#8E857C"), M.Concrete)
	frontSide(m, 0, m.x0, brick, M.Brick, trim, { 3, 8.6, 1.9 }, { 1, 1 })
	frontSide(m, m.x1, w, brick, M.Brick, trim, { 3, 8.6, 1.9 }, { 1, 1 })
	overDoor(m, brick, M.Brick, trim)
	-- The door, rolled up over the opening.
	m.front.bar({ m.x0 + 0.2, DOOR_H - 0.5, 1.4 }, { m.x1 - 0.2, DOOR_H - 0.5, 1.4 }, 1.5, STEEL, M.Metal)
	m.front.box(w / 2, DOOR_H - 1.5, 0.8, DOOR_W - 0.5, 0.35, 0.2, STEEL, M.Metal)
	-- Gable roof, the ridge from front to back.
	local k = m.roof
	local rise, over = 8, 1.2
	local half = w / 2 + over
	local slope = math.deg(math.atan(rise / (w / 2)))
	local tilted = math.sqrt((w / 2) ^ 2 + rise ^ 2) * (half / (w / 2))
	for _, side in { -1, 1 } do
		local x = w / 2 + side * half / 2
		local y = T + rise - rise * (half / 2) / (w / 2)
		k.box(x, y + 0.1, d / 2, tilted, 0.5, d + 2 * over, SLATE, M.Slate, 0, 0, side * slope)
		for _, z in { -over + 0.1, d + over - 0.1 } do
			k.box(x, y - 0.25, z, tilted, 0.55, 0.25, trim, nil, 0, 0, side * slope)
		end
		-- The brick triangle under it, front and back.
		for _, z in { 0.3, d - 0.3 } do
			local turn = CFrame.Angles(0, side * math.pi / 2, 0)
			k.wedge(
				CFrame.new(-(w / 2 + side * w / 4), T + rise / 2, z) * turn,
				0.6,
				rise,
				w / 2,
				brick,
				M.Brick
			)
		end
	end
	k.bar({ w / 2, T + rise + 0.35, -over }, { w / 2, T + rise + 0.35, d + over }, 0.6, SLATE, M.Slate)
	k.disc(w / 2, T + 2.9, -0.12, 1.25, 0.3, trim)
	k.disc(w / 2, T + 2.9, -0.2, 0.95, 0.3, INK)
	k.disc(w / 2, T + 2.9, -0.26, 0.35, 0.3, GOLD)
	k.box(w * 0.78, T + 1.5, d * 0.7, 2, 6.5, 2, brick, M.Brick)
	k.box(w * 0.78, T + 8, d * 0.7, 2.4, 0.4, 2.4, STONE, M.Concrete)
	-- Beside the door, and round the corner.
	for _, x in { m.x0 - 0.9, m.x1 + 0.9 } do
		m.front.box(x, 8, -0.3, 0.6, 0.8, 0.6, IRON)
		m.front.box(x, 7.5, -0.3, 0.45, 0.5, 0.45, LIT, M.Neon)
	end
	m.walls.bar({ w + 0.2, 0, 1 }, { w + 0.2, T, 1 }, 0.35, STEEL, M.Metal)
	m.walls.box(-0.7, 2.4, d * 0.6, 1.4, 2.2, 2.8, hex("#D9D6CF"), M.Metal)
	m.walls.disc(-0.7, 3.5, d * 0.6 - 1.45, 0.85, 0.1, SLATE)
	-- Foam where the band looks, blankets at the sides.
	along(3.4, w - 3.4, 6.4, 0.7, function(i, u, long)
		foam(m, "back", u, 4.2, long, rail - 4.2, if i % 2 == 0 then hex("#8E3F33") else hex("#4C4A55"))
	end)
	for _, face in { "left", "right" } do
		local blanket = if face == "left" then hex("#4E6A7A") else hex("#6C5A78")
		along(4, d - 4, 6.6, 1, function(i, u, long)
			if i % 2 == 1 then
				panel(m, face :: Face, u, 1.4, long, rail - 1.4, blanket)
			else
				foam(m, face :: Face, u, 4.2, long, rail - 5.6, hex("#4C4A55"))
			end
		end)
	end
	traps(m, hex("#3B3A42"))
	ceiling(m, hex("#C9B79A"), hex("#4C4A55"), 2)
end

-- A low block building at the side of a road, painted, with a tin canopy over its shop front.
function kinds.practice_room(m: Make)
	local w, d, T = m.w, m.d, m.t
	local rail = T - SILL -- where the treatment ends
	local wall, trim = hex("#EADFC8"), TEAL
	sides(m, wall, M.Brick, hex("#5E7F7B"), M.Fabric)
	frontSide(m, 0, m.x0, wall, M.Brick, trim, { 2.4, 8.7, 1.2 }, { 2, 0 })
	frontSide(m, m.x1, w, wall, M.Brick, trim, { 2.4, 8.7, 1.2 }, { 2, 0 })
	overDoor(m, wall, M.Brick, trim)
	-- A painted band round the foot of the house.
	for _, side in { 0, 1 } do
		m.walls.box(side * w, 0, d / 2, 0.16, 1.6, d + 0.1, trim)
	end
	m.walls.box(w / 2, 0, d, w + 0.1, 1.6, 0.16, trim)
	for _, x in { m.x0 / 2, (m.x1 + w) / 2 } do
		m.front.box(x, 0, -0.02, m.x0, 1.6, 0.14, trim)
	end
	local k = m.roof
	-- The canopy, on rods.
	k.box(w / 2, DOOR_H - 0.05, -1.3, w + 1, 0.3, 3.2, WHITE, M.Metal)
	k.box(w / 2, DOOR_H - 0.2, -2.95, w + 1, 0.6, 0.2, trim)
	for _, x in { 3, w / 2 - 4.6, w / 2 + 4.6, w - 3 } do
		k.bar({ x, DOOR_H + 3.2, 0 }, { x, DOOR_H + 0.2, -2.6 }, 0.14, STEEL, M.Metal)
	end
	-- Flat roof behind a low edge.
	k.box(w / 2, T + 0.3, d / 2, w, 0.3, d, SLATE, M.Asphalt)
	for _, z in { 0.2, d - 0.2 } do
		k.box(w / 2, T, z, w + 0.4, 1.4, 0.6, wall, M.Brick)
		k.box(w / 2, T + 1.4, z, w + 0.8, 0.3, 1, trim)
	end
	for _, x in { 0.2, w - 0.2 } do
		k.box(x, T, d / 2, 0.6, 1.4, d, wall, M.Brick)
		k.box(x, T + 1.4, d / 2, 1, 0.3, d, trim)
	end
	-- What stands on such roofs: the fan of the air conditioning, a pipe, the sign.
	k.box(w * 0.74, T + 0.6, d * 0.62, 4.4, 2.6, 3.6, hex("#B9BCC2"), M.Metal)
	k.drum(w * 0.74, T + 3.2, d * 0.62, 1.3, 0.25, IRON, M.Metal)
	k.bar({ w * 0.3, T + 0.6, d * 0.75 }, { w * 0.3, T + 3, d * 0.75 }, 0.6, STEEL, M.Metal)
	for _, x in { w / 2 - 3.6, w / 2 + 3.6 } do
		k.box(x, T + 1, 1.4, 0.3, 3.2, 0.3, IRON, M.Metal)
	end
	local sign = k.box(w / 2, T + 2.3, 1.1, 11, 2.6, 0.35, trim)
	boardText(sign, "REHEARSAL", CREAM)
	k.disc(w / 2 - 7.4, T + 3.6, 0.95, 1.5, 0.3, INK)
	k.disc(w / 2 - 7.4, T + 3.6, 0.88, 0.55, 0.3, GOLD)
	m.walls.box(w + 0.3, 5, d * 0.35, 0.5, 2, 1.4, hex("#B9BCC2"), M.Metal)
	-- Fabric panels, big and small, and slats in the middle.
	slats(m, "back", w / 2, 2.6, 9, rail - 2.6, OAK)
	for _, side in { -1, 1 } do
		along(5.4, w / 2 - 3, 4, 0.7, function(i, u, long)
			local color = if i % 2 == 0 then CREAM else hex("#D8763F")
			panel(m, "back", w / 2 + side * u, 2.6, long, rail - 2.6, color)
		end)
	end
	for _, face in { "left", "right" } do
		along(3, d - 3.4, 4, 0.9, function(i, u, long)
			local color = if i % 2 == 0 then hex("#D8763F") else CREAM
			panel(m, face :: Face, u, 2.6 + (i % 2) * 0.9, long, rail - 3.6, color)
		end)
	end
	traps(m, hex("#3F5A57"))
	ceiling(m, CREAM, hex("#3F5A57"), 3)
end

-- A brick corner house with big shop windows and a neon sign down its edge; people live over it.
function kinds.band_room(m: Make)
	local w, d, T = m.w, m.d, m.t
	local rail = T - SILL -- where the treatment ends
	local brick, trim = hex("#8F3F34"), hex("#23423C")
	sides(m, brick, M.Brick, hex("#5A2F33"), M.Fabric)
	frontSide(m, 0, m.x0, brick, M.Brick, trim, { 1.8, 8.7, 0.9 }, { 2, 0 })
	frontSide(m, m.x1, w, brick, M.Brick, trim, { 1.8, 8.7, 0.9 }, { 2, 0 })
	overDoor(m, brick, M.Brick, trim)
	local k = m.roof
	-- Awnings over the two windows.
	for _, x in { m.x0 / 2, (m.x1 + w) / 2 } do
		along(x - m.x0 / 2 + 0.6, x + m.x0 / 2 - 0.6, 2.9, 0, function(i, at, long)
			k.box(at, DOOR_H - 0.1, -1.1, long, 0.2, 2.9, if i % 2 == 1 then TOMATO else WHITE, M.Fabric, -26)
		end)
	end
	-- The floor above: brick, windows with stone over them, a cornice.
	local up = 8.6
	k.box(w / 2, T + 0.3, 0.3, w, up, 0.6, brick, M.Brick)
	k.box(w / 2, T + 0.3, d - 0.3, w, up, 0.6, brick, M.Brick)
	for _, x in { 0.3, w - 0.3 } do
		k.box(x, T + 0.3, d / 2, 0.6, up, d - 1.2, brick, M.Brick)
	end
	k.box(w / 2, T + 0.1, -0.05, w + 0.4, 0.6, 0.4, STONE, M.Concrete)
	local windows = math.floor(w / 9 + 0.5)
	for i = 1, windows do
		local x = w * (i - 0.5) / windows
		k.box(
			x,
			T + 2.2,
			-0.06,
			3.2,
			4.4,
			0.2,
			if i == 2 then LIT else hex("#7FA7B5"),
			if i == 2 then M.Neon else M.Glass
		)
		k.box(x, T + 2.2, -0.14, 0.2, 4.4, 0.16, WHITE)
		k.box(x, T + 4.4, -0.14, 3.2, 0.2, 0.16, WHITE)
		k.box(x, T + 6.6, -0.12, 4, 0.6, 0.4, STONE, M.Concrete)
		k.box(x, T + 1.8, -0.16, 3.8, 0.35, 0.5, STONE, M.Concrete)
	end
	k.box(w / 2, T + up, d / 2, w - 0.6, 0.3, d - 0.6, SLATE, M.Asphalt)
	k.box(w / 2, T + up + 0.3, 0.1, w + 1, 0.9, 1.2, STONE, M.Concrete)
	for _, x in { 0.1, w - 0.1 } do
		k.box(x, T + up + 0.3, d / 2, 1.2, 0.5, d, STONE, M.Concrete)
	end
	-- The neon sign.
	local mast = k.box(1.2, T - 1.6, -1.9, 0.7, 13.6, 2.8, IRON, M.Metal)
	mast.Name = "NeonSign"
	for _, y in { T - 0.4, T + 10 } do
		k.box(1.2, y, -0.4, 0.4, 0.4, 1.2, STEEL, M.Metal)
	end
	for i, letter in { "B", "A", "N", "D" } do
		local plate = k.box(1.2, T + 11.4 - i * 3, -1.9, 0.8, 2.6, 2.3, IRON)
		for _, side in { Enum.NormalId.Left, Enum.NormalId.Right } do
			boardText(plate, letter, GOLD).Face = side
		end
	end
	for _, z in { -3.35, -0.45 } do
		k.box(1.2, T - 1.6, z, 0.8, 13.6, 0.12, TOMATO, M.Neon)
	end
	-- A guitar over the door.
	k.disc(w / 2, T + 0.6, -1.5, 1.5, 0.5, hex("#C4553B"))
	k.disc(w / 2, T + 2.3, -1.5, 1.1, 0.5, hex("#C4553B"))
	k.disc(w / 2, T + 1.5, -1.6, 0.45, 0.4, INK)
	k.box(w / 2, T + 3, -1.4, 0.5, 4.4, 0.35, WALNUT, M.Wood)
	k.box(w / 2, T + 7.4, -1.4, 0.9, 1.2, 0.35, INK)
	-- Slats behind the drums, dark red fabric round the room.
	slats(m, "back", w / 2, 1.6, 14, rail - 1.6, WALNUT)
	for _, side in { -1, 1 } do
		along(7.6, w / 2 - 3, 4.8, 0.6, function(_, u, long)
			panel(m, "back", w / 2 + side * u, 2.4, long, rail - 2.4, hex("#A83F3A"))
		end)
	end
	for _, face in { "left", "right" } do
		along(3, d - 3.4, 5.2, 0.7, function(i, u, long)
			if i % 2 == 1 then
				panel(m, face :: Face, u, 2.4, long, rail - 2.4, hex("#A83F3A"))
			else
				foam(m, face :: Face, u, 3.4, long, rail - 4.8, hex("#3B3138"))
			end
		end)
	end
	traps(m, hex("#2F2529"))
	ceiling(m, hex("#3B3138"), hex("#A83F3A"), 3, 1.25)
end

-- A white town house: steps, pillars, sash windows in rows, a slate roof with chimneys behind the cornice.
function kinds.recording_studio(m: Make)
	local w, d, T = m.w, m.d, m.t
	local rail = T - SILL -- where the treatment ends
	local wall, trim = hex("#F1EEE6"), WHITE
	sides(m, wall, M.Concrete, hex("#CDB792"), M.Fabric)
	frontSide(m, 0, m.x0, wall, M.Concrete, trim, { 2.6, 9, 3.1 }, { 3, 1 })
	frontSide(m, m.x1, w, wall, M.Concrete, trim, { 2.6, 9, 3.1 }, { 3, 1 })
	overDoor(m, wall, M.Concrete, IRON)
	-- Railings along the street, and the steps to the door.
	for _, span in { { 0.4, m.x0 - 1.4 }, { m.x1 + 1.4, w - 0.4 } } do
		m.front.box((span[1] + span[2]) / 2, 2.7, -1.5, span[2] - span[1], 0.18, 0.18, IRON, M.Metal)
		m.front.box((span[1] + span[2]) / 2, 0.5, -1.5, span[2] - span[1], 0.18, 0.18, IRON, M.Metal)
		for i = 0, 7 do
			local x = span[1] + (span[2] - span[1]) * i / 7
			m.front.box(x, 0, -1.5, 0.2, 3.1, 0.2, IRON, M.Metal)
		end
	end
	m.front.box(w / 2, 0, -1, DOOR_W + 3, 0.22, 2, STONE, M.Concrete)
	local k = m.roof
	-- The porch.
	for _, x in { m.x0 - 0.7, m.x1 + 0.7 } do
		local pillar = m.front.drum(x, 0.2, -1.2, 0.55, DOOR_H + 2.2, trim, M.Marble)
		solid(pillar)
		m.front.box(x, 0, -1.2, 1.4, 0.5, 1.4, trim, M.Marble)
	end
	k.box(w / 2, DOOR_H + 2.4, -1, DOOR_W + 4, 0.7, 2.8, trim)
	k.box(w / 2, DOOR_H + 3.1, -1, DOOR_W + 4.6, 0.3, 3.2, trim)
	-- The first floor.
	local up = 9.4
	k.box(w / 2, T + 0.3, 0.3, w, up, 0.6, wall, M.Concrete)
	k.box(w / 2, T + 0.3, d - 0.3, w, up, 0.6, wall, M.Concrete)
	for _, x in { 0.3, w - 0.3 } do
		k.box(x, T + 0.3, d / 2, 0.6, up, d - 1.2, wall, M.Concrete)
	end
	k.box(w / 2, T, -0.02, w + 0.3, 0.6, 0.3, trim)
	local windows = math.floor(w / 8.6 + 0.5)
	for i = 1, windows do
		local x = w * (i - 0.5) / windows
		k.box(x, T + 2, -0.03, 3.4, 5.4, 0.14, WHITE)
		local lit = i % 3 == 2
		k.box(
			x,
			T + 2.2,
			-0.06,
			3,
			5,
			0.2,
			if lit then LIT else hex("#6F8A99"),
			if lit then M.Neon else M.Glass
		)
		for _, dx in { -0.5, 0.5 } do
			k.box(x + dx, T + 2.2, -0.12, 0.12, 5, 0.18, WHITE)
		end
		k.box(x, T + 4.6, -0.12, 3, 0.2, 0.2, WHITE)
		k.box(x, T + 7.5, -0.1, 4, 0.4, 0.5, trim)
	end
	-- Cornice and roof.
	k.box(w / 2, T + up, d / 2, w + 1.4, 0.8, d + 1.4, trim)
	k.box(w / 2, T + up + 0.8, d / 2, w + 0.4, 0.4, d + 0.4, trim)
	local rise = 4.6
	for _, side in { -1, 1 } do
		local turn = CFrame.Angles(0, if side == -1 then math.pi else 0, 0)
		local z = d / 2 + side * (d / 4 - 0.4)
		k.wedge(
			CFrame.new(-w / 2, T + up + 1.2 + rise / 2, z) * turn,
			w - 1.4,
			rise,
			d / 2 - 0.8,
			SLATE,
			M.Slate
		)
	end
	for _, x in { 3.4, w - 3.4 } do
		k.box(x, T + up + 1, d / 2, 2.2, 7.4, 4.6, hex("#B9A48A"), M.Brick)
		for _, z in { -1.2, 1.2 } do
			k.drum(x, T + up + 8.4, d / 2 + z, 0.5, 1.3, hex("#A55642"))
		end
	end
	-- Lamps at the door.
	for _, x in { m.x0 - 2.2, m.x1 + 2.2 } do
		m.front.box(x, 6.8, -0.3, 0.7, 1.1, 0.6, LIT, M.Neon)
		m.front.box(x, 7.9, -0.3, 0.9, 0.25, 0.8, IRON)
	end
	-- Slats all along the back, fabric between wood at the sides.
	slats(m, "back", w / 2, 1.6, 20, rail - 1.6, OAK)
	for _, side in { -1, 1 } do
		along(10.8, w / 2 - 3, 5, 0.7, function(_, u, long)
			panel(m, "back", w / 2 + side * u, 2, long, rail - 2, hex("#7C8C6A"))
		end)
	end
	local control = 17
	for _, face in { "left", "right" } do
		slats(m, face :: Face, d - 7, 1.6, 8, rail - 1.6, OAK)
		along(control + 2, d - 12, 4, 0.6, function(i, u, long)
			panel(m, face :: Face, u, 2, long, rail - 2, if i % 2 == 0 then hex("#7C8C6A") else CREAM)
		end)
		panel(m, face :: Face, control / 2 + 0.6, 2, control - 5, rail - 2, hex("#5B4A3C"))
	end
	traps(m, hex("#54604A"))
	recordingLight(m, 17.25, 16)
	ceiling(m, hex("#E7DCC4"), hex("#7C8C6A"), 4)
end

-- Rooms under a round tower with a sunshade over every floor and a light on its mast.
function kinds.pro_studio(m: Make)
	local w, d, T = m.w, m.d, m.t
	local rail = T - SILL -- where the treatment ends
	local wall, trim = hex("#ECE7DC"), hex("#2B2A2E")
	sides(m, wall, M.Concrete, hex("#3A3540"), M.Fabric)
	frontSide(m, 0, m.x0, hex("#3A3540"), M.Slate, GOLD, { 1.2, 9.4, 1.4 }, { 4, 0 })
	frontSide(m, m.x1, w, hex("#3A3540"), M.Slate, GOLD, { 1.2, 9.4, 1.4 }, { 4, 0 })
	overDoor(m, hex("#3A3540"), M.Slate, GOLD)
	-- Fins round the ground floor.
	for i = 0, 6 do
		for _, side in { 0, 1 } do
			m.walls.box(side * w - 0.3 + 0.6 * side, 0, 3 + i * (d - 6) / 6, 0.7, T, 0.5, wall, M.Concrete)
		end
	end
	local k = m.roof
	k.box(w / 2, T + 0.3, d / 2 - 0.6, w + 2.4, 0.9, d + 3.6, wall, M.Concrete)
	k.box(w / 2, T + 0.1, -2.45, w + 2.4, 0.25, 0.2, GOLD, M.Neon)
	k.box(w / 2, T + 1.2, d / 2, w - 2, 0.3, d - 2, SLATE, M.Asphalt)
	-- The tower.
	local cx, cz, r = w / 2, d / 2 + 1, 19
	k.drum(cx, T + 1.4, cz, r - 2.2, 2, trim)
	local floors, each = 5, 4.4
	for i = 0, floors - 1 do
		local y = T + 3.2 + i * each
		k.drum(cx, y, cz, r - 1, each, hex("#5D7F92"), M.Glass)
		k.drum(cx, y, cz, r, 0.8, wall, M.Concrete)
		k.drum(cx, y + 0.8, cz, r - 0.8, 1, wall, M.Concrete)
	end
	local top = T + 3.2 + floors * each
	for i = 0, 15 do -- fins from floor to floor
		local a = i * math.pi / 8
		k.box(
			cx + (r - 0.6) * math.sin(a),
			T + 3.2,
			cz - (r - 0.6) * math.cos(a),
			0.45,
			floors * each,
			1.3,
			wall,
			M.Concrete,
			0,
			math.deg(a)
		)
	end
	k.drum(cx, top, cz, r + 0.5, 1, wall, M.Concrete)
	k.drum(cx, top + 1, cz, r - 4, 2.4, trim)
	k.drum(cx, top + 3.4, cz, r - 3.4, 0.5, wall, M.Concrete)
	k.bar({ cx, top + 3.8, cz }, { cx, top + 14, cz }, 0.9, STEEL, M.Metal)
	k.bar({ cx, top + 14, cz }, { cx, top + 20, cz }, 0.45, STEEL, M.Metal)
	k.ball(cx, top + 20.4, cz, 0.8, RED, M.Neon)
	-- Slats with light behind them, dark panels with gold between.
	slats(m, "back", w / 2, 1.4, 24, rail - 1.4, WALNUT)
	for _, side in { -1, 1 } do
		onWall(m, "back", w / 2 + side * 12.5, 1.4, 0.25, rail - 1.4, 0.12, LIT, M.Neon)
		along(13.4, w / 2 - 3, 5, 0.7, function(i, u, long)
			local color = if i % 2 == 0 then GOLD else hex("#57505F")
			panel(m, "back", w / 2 + side * u, 1.8, long, rail - 1.8, color)
		end)
	end
	local control = 18
	for _, face in { "left", "right" } do
		slats(m, face :: Face, d - 8, 1.4, 10, rail - 1.4, WALNUT)
		onWall(m, face :: Face, d - 13.4, 1.4, 0.25, rail - 1.4, 0.12, LIT, M.Neon)
		along(control + 2, d - 14.2, 4.4, 0.6, function(i, u, long)
			local color = if i % 2 == 0 then GOLD else hex("#57505F")
			panel(m, face :: Face, u, 1.8, long, rail - 1.8, color)
		end)
		panel(m, face :: Face, control / 2 + 0.6, 1.8, control - 5, rail - 1.8, hex("#57505F"))
	end
	traps(m, hex("#28242C"))
	recordingLight(m, 18.25, 18)
	ceiling(m, hex("#2F2B34"), hex("#6A6272"), 4, 1.35)
end

-- The partition of a control room (D44): low walls with glass over them, open in the middle. The camera
-- looks in from the street side, so it stays low and clear.
local PARTITION_LOW, PARTITION_TOP = 2.2, 6.5
local function buildPartition(sframe: CFrame, studio: any, folder: Instance)
	if not studio.walls then
		return
	end
	local place = plotConfig.studios[studio.typeId]
	local w = studio.size[1]
	local wall, trim = hex(place.wall), hex(place.trim)
	for i, box in studio.walls do
		local x0, x1, z0, z1 = w - box[3], w - box[1], box[2], box[4]
		local y0, y1, y2 = FLOOR_TOP, GROUND + PARTITION_LOW, GROUND + PARTITION_TOP
		boxIn(sframe, "ControlWall", x0, y0, z0, x1, y1, z1, wall, folder)
		boxIn(sframe, "ControlSill", x0, y1, z0 - 0.1, x1, y1 + 0.2, z1 + 0.1, trim, folder)
		local glass = boxIn(sframe, "ControlGlass", x0, y1 + 0.2, z0 + 0.15, x1, y2, z1 - 0.15, GLASS, folder)
		glass.Transparency = 0.75
		glass.CanQuery = false
		glass.CastShadow = false
		for _, x in { x0, x1 - 0.3 } do
			boxIn(sframe, "ControlPost", x, y1, z0, x + 0.3, y2, z1, trim, folder)
		end
		if i == 1 then
			local middle = (x0 + x1) / 2
			local sign = boxIn(
				sframe,
				"ControlSign",
				middle - 3,
				y0 + 0.4,
				z0 - 0.08,
				middle + 3,
				y1 - 0.3,
				z0,
				trim,
				folder
			)
			boardText(sign, "CONTROL ROOM", CREAM)
		end
	end
	local floor = boxIn(
		sframe,
		"ControlFloor",
		0.6,
		FLOOR_TOP - 0.01,
		0.6,
		w - 0.6,
		FLOOR_TOP + 0.02,
		studio.control,
		trim,
		folder
	)
	floor.CanCollide = false
	floor.CanQuery = false
	floor.Transparency = 0.45
end

-- `sframe`: x from the right wall as seen from in front of the door, z from the front (PlotBuilder).
function Shells.build(sframe: CFrame, studio: any, folder: Instance)
	local place = plotConfig.studios[studio.typeId]
	local w, d = studio.size[1], studio.size[2]
	local floor = boxIn(sframe, "StudioFloor", 0, GROUND, 0, w, FLOOR_TOP - 0.01, d, hex(place.floor), folder)
	floor.Material = Enum.Material[place.material]
	floor:SetAttribute("StudioId", studio.id)
	floor:SetAttribute("Ceiling", place.height) -- for client/world/Roofs
	label(floor, studio.displayName, place.height + 7, 2.2, 190)
	local income = label(floor, "", place.height + 4.4, 2.6, 190) -- what it earns (PlotBuilder)
	income.Name = "Income"

	local at = sframe * CFrame.new(w, GROUND, 0)
	local function kit(name: string): any
		local part = Instance.new("Folder")
		part.Name = name
		part.Parent = folder
		return Kit.at(at, part, name)
	end
	kinds[studio.typeId]({
		w = w,
		d = d,
		t = place.height,
		walls = kit("Walls"),
		front = kit("Front"),
		roof = kit("Roof"),
		inside = kit("Inside"),
		x0 = (w - DOOR_W) / 2,
		x1 = (w + DOOR_W) / 2,
	})
	buildPartition(sframe, studio, folder)
	-- A mat inside the door.
	local mat = boxIn(
		sframe,
		"DoorMat",
		w / 2 - 2.6,
		GROUND + FLOOR,
		1,
		w / 2 + 2.6,
		GROUND + FLOOR + 0.03,
		3,
		hex(place.trim),
		folder
	)
	mat.Material = M.Fabric
	mat.CanCollide = false
	mat.CanQuery = false
end

return Shells
