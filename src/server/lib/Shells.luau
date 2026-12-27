--!strict
-- The studios themselves (D54): the rooms, inside houses from lib/Houses. Each room is treated like a real one: foam, fabric
-- panels, wood slats that scatter the sound, bass traps in the corners, clouds under the ceiling.
--
-- A shell is four folders: "Walls", "Front" (what stands between the street and the room), "Roof" (everything over
-- the walls, the ceiling too) and "Inside". Front and Roof step aside on the screen of whoever wants to look in
-- (client/world/Roofs). Nothing on a wall comes further into the room than studio/Layout.WALL, where gear begins.
-- What lies on the floor is in a fifth one, "Carpet" (lib/Carpets), which never steps aside.
--
-- Coordinates: x from the left wall as seen from in front of the door, y from the ground, z from the front.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local Carpets = require(script.Parent:WaitForChild("Carpets") :: ModuleScript) :: any
local Houses = require(script.Parent:WaitForChild("Houses") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any

local boardText, boxIn, label = Blocks.boardText, Blocks.boxIn, Blocks.label
local hex = Color3.fromHex
local M = Enum.Material
local GROUND, FLOOR_TOP = Blocks.GROUND, Blocks.FLOOR_TOP
local DOOR_W, DOOR_H = Layout.DOOR_WIDTH, Houses.DOOR_H
local SILL = 1.2 -- under the ceiling, the end of what hangs on the walls
local LINED = 0.35 -- how thick a wall is with its lining; the treatment on it has 0.25 more

local CREAM, INK, GLASS = hex("#F3E7D1"), hex("#1B1A1D"), hex("#A9D3DC")
local WALNUT, OAK, GOLD = hex("#6F4429"), hex("#B9844F"), hex("#F2A33A")
local LIT = hex("#D6B98A") -- glowing strips; lighter than this they glare (tests/RoomLight)
local LAMP = hex("#FFF1DC") -- the light itself: warm, but whiter than the strip it comes from
local RED, IRON = hex("#E0453A"), hex("#222125")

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
	name: string, -- as it is written on the house
}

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
-- (tests/RoomLight). Off here: their light goes through walls, so each screen switches on only those of the studio its
-- player is in (client/world/RoomLight). `more`: for a room whose lamps are far apart, or less for one with a light carpet.
local LIGHT = 1.1 -- of all lamps of a room together: they only fill the corners, the ambient light does the rest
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
			light.Enabled = false
			light.Parent = strip
		end
	end
end

-- The five rooms -------------------------------------------------------------------

local kinds: { [string]: (Make) -> () } = {}

-- Foam and blankets on bare concrete.
function kinds.garage_booth(m: Make)
	local w, d = m.w, m.d
	local rail = m.t - SILL -- where the treatment ends
	Houses.garage_booth(m, hex("#8E857C"), M.Concrete)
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

function kinds.practice_room(m: Make)
	local w, d = m.w, m.d
	local rail = m.t - SILL -- where the treatment ends
	Houses.practice_room(m, hex("#5E7F7B"), M.Fabric)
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

function kinds.band_room(m: Make)
	local w, d = m.w, m.d
	local rail = m.t - SILL -- where the treatment ends
	Houses.band_room(m, hex("#5A2F33"), M.Fabric)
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
	ceiling(m, hex("#3B3138"), hex("#A83F3A"), 3, 0.9)
end

function kinds.recording_studio(m: Make)
	local w, d = m.w, m.d
	local rail = m.t - SILL -- where the treatment ends
	Houses.recording_studio(m, hex("#CDB792"), M.Fabric)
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
	ceiling(m, hex("#E7DCC4"), hex("#7C8C6A"), 4, 0.9)
end

function kinds.pro_studio(m: Make)
	local w, d = m.w, m.d
	local rail = m.t - SILL -- where the treatment ends
	Houses.pro_studio(m, hex("#3A3540"), M.Fabric)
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
	ceiling(m, hex("#2F2B34"), hex("#6A6272"), 4, 1.05)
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
		-- Down through the carpet, which ends beside it.
		boxIn(sframe, "ControlWall", x0, GROUND, z0, x1, y1, z1, wall, folder)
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
end

-- What the studio earns (PlotBuilder writes it): at the top of the doorway, under the sign with the style. That is the only
-- place that no house has anything in, and one looks at it from the yard. Never smaller than can be read; from the side
-- it comes out of the wall (client/world/HouseSigns).
local INCOME = { y = GROUND + 8.45, z = -0.9, w = 4.6, h = 0.85, leastW = 84, leastH = 15 }
local function incomeSign(sframe: CFrame, w: number, floor: BasePart)
	local spot = Instance.new("Attachment")
	spot.Name = "IncomeSpot"
	spot.CFrame = floor.CFrame:ToObjectSpace(sframe * CFrame.new(w / 2, INCOME.y, INCOME.z))
	spot.Parent = floor
	local income = label(floor, "", 0, 1, 190)
	income.Name = "Income"
	income.Adornee = spot
	income.AlwaysOnTop = false -- not through the house
	income.Size = UDim2.new(INCOME.w, INCOME.leastW, INCOME.h, INCOME.leastH)
end

-- `sframe`: x from the right wall as seen from in front of the door, z from the front (PlotBuilder).
function Shells.build(sframe: CFrame, studio: any, folder: Instance)
	local place = plotConfig.studios[studio.typeId]
	local w, d = studio.size[1], studio.size[2]
	-- What people stand on and the client measures from (world/Room, the cables, the close-up). Nobody sees it: the carpet
	-- lies in its place, up to 0.1 below its top and a hair above it.
	local floor = boxIn(sframe, "StudioFloor", 0, GROUND, 0, w, FLOOR_TOP - 0.01, d, hex(place.floor), folder)
	floor.Material = Enum.Material[place.material]
	floor.Transparency = 1
	floor.CastShadow = false
	floor:SetAttribute("StudioId", studio.id)
	floor:SetAttribute("Ceiling", place.height) -- for client/world/Roofs
	incomeSign(sframe, w, floor)

	local at = sframe * CFrame.new(w, GROUND, 0)
	local function kit(name: string): any
		local part = Instance.new("Folder")
		part.Name = name
		part.Parent = folder
		return Kit.at(at, part, name)
	end
	local room = { w = w, d = d, control = studio.control }
	local under = Enum.Material[place.material]
	Carpets.lay(kit("Carpet"), studio.typeId, room, FLOOR_TOP - GROUND, hex(place.floor), under)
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
		name = string.upper(studio.displayName),
	})
	buildPartition(sframe, studio, folder)
end

return Shells
