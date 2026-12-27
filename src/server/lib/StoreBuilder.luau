--!strict
-- Builds the Music Store (D37) after the approved Figma design: a giant amp head with brick walls and a
-- glass roof, and a section with its own furniture for every kind of gear. Sizes are those of the design
-- (art/concept/_tools/gen.mjs on branch art-2d-concepts, storeShell and FURN).
--
-- Two frames are used below. Lot: x from the left as seen from the street, z away from it (config/store).
-- Furniture: its own middle, front towards +Z, turned by `turn` degrees.
-- For the client: signs carry the attributes SignText/SignIcon/SignAccent, back panels PanelIcon, and an
-- invisible block around every item StoreItem.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local StoreProps = require(Shared:WaitForChild("ui"):WaitForChild("StoreProps") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local store = require(Shared:WaitForChild("config"):WaitForChild("store") :: ModuleScript) :: any
local visuals = require(Shared:WaitForChild("config"):WaitForChild("deviceVisuals") :: ModuleScript) :: any
local AssetLibrary = require(script.Parent:WaitForChild("AssetLibrary") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any
local PlotBuilder = require(script.Parent:WaitForChild("PlotBuilder") :: ModuleScript) :: any
local Props = require(script.Parent:WaitForChild("Props") :: ModuleScript) :: any

local hex = Color3.fromHex
local CHARCOAL, GRAPHITE, SLATE = hex("#2B2A2E"), hex("#45434A"), hex("#6E6A74")
local SILVER, CREAM, SAND = hex("#BDB8B1"), hex("#F3E7D1"), hex("#D8C09C")
local OAK, WALNUT, AMBER = hex("#B9844F"), hex("#6F4429"), hex("#F2A33A")
local TEAL, BRICK = hex("#2E8C86"), hex("#A55642")
local C = Props.colors -- of the town, for the forecourt
local FOAM, CHALK, GLASS = hex("#3D3A5A"), hex("#FAF6EF"), hex("#BFE3EA")

local SMOOTH, WOOD, METAL = Enum.Material.SmoothPlastic, Enum.Material.WoodPlanks, Enum.Material.Metal

-- The design's own axes: X to the right, Y up, Z towards the street, origin at the front middle of the
-- lot's surface.
local DESIGN = CFrame.new(Store.FRONT, PlotBuilder.GROUND, 0) * CFrame.Angles(0, math.pi / 2, 0)
local HALF = store.size[1] / 2
local DOORWAY, DOOR_HIGH = store.doorway, 10 -- into the Instrument Hall
local CLERK = "CH_c05_Clara" -- of the imported figures; without them nobody stands at the till

local StoreBuilder = {}

local folder: Folder

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or SMOOTH
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

local function ghost(p: Part): Part
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

-- A box between two corners in lot coordinates.
local function lot(
	name: string,
	color: Color3,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	material: Enum.Material?
): Part
	local size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
	local at = DESIGN * CFrame.new((x0 + x1) / 2 - HALF, (y0 + y1) / 2, -(z0 + z1) / 2)
	return part(name, size, at, color, material)
end

-- A box between two corners in the frame of a piece of furniture.
local function box(
	f: CFrame,
	name: string,
	color: Color3,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	material: Enum.Material?
): Part
	local size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
	return part(name, size, f * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, material)
end

-- A round bar from `a` to `b` in a frame.
local function rod(f: CFrame, name: string, color: Color3, a: Vector3, b: Vector3, radius: number): Part
	local along = b - a
	local up = if math.abs(along.Unit.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local cf = f * CFrame.lookAlong((a + b) / 2, along, up) * CFrame.Angles(0, math.pi / 2, 0)
	local p = part(name, Vector3.new(along.Magnitude, radius * 2, radius * 2), cf, color)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- A square bar from `a` to `b` in a frame.
local function beam(f: CFrame, name: string, color: Color3, a: Vector3, b: Vector3, thick: number): Part
	return part(name, Vector3.new(thick, thick, (b - a).Magnitude), f * CFrame.lookAt((a + b) / 2, b), color)
end

local function furniture(x: number, z: number, turn: number, y: number?): CFrame
	return DESIGN * CFrame.new(x - HALF, y or 0.1, -z) * CFrame.Angles(0, math.rad(turn), 0)
end

-- Front yard -----------------------------------------------------------------------

local function buildYard()
	lot("StoreLot", C.linen, 0, -0.4, 0, 64, 0, store.size[2])
	-- The path to the door and the spot where the teleport arrives.
	ghost(lot("StorePath", C.cream, 26, 0, 0, 38, 0.1, 16))
	ghost(lot("TeleportPad", CHARCOAL, 28, 0.1, 2, 36, 0.25, 10))
	for _, b in { { 28.4, 2.4, 35.6, 3 }, { 28.4, 9, 35.6, 9.6 }, { 28.4, 3, 29, 9 }, { 35, 3, 35.6, 9 } } do
		ghost(lot("TeleportEdge", AMBER, b[1], 0.25, b[2], b[3], 0.32, b[4]))
	end
	for _, x in { 9, 47 } do
		lot("Planter", WALNUT, x, 0, 11.6, x + 8, 1.6, 14, WOOD)
		for _, dx in { 1.4, 4, 6.6 } do
			local at = DESIGN * CFrame.new(x + dx - HALF, 2.2, -12.8)
			local plant =
				ghost(part("Plant", Vector3.new(2.5, 2.5, 2.5), at, if dx == 4 then TEAL else C.fern))
			plant.Shape = Enum.PartType.Ball
		end
	end
	for _, x in { 16, 48 } do
		Props.stand(Kit.at(DESIGN * CFrame.new(x - HALF, 0, -3), folder, "Lamp"), 0, 0)
	end
end

-- Walls and roof -------------------------------------------------------------------

local function buildShell()
	lot("StoreFloor", OAK, 5, 0, 18, 59, 0.1, 59, WOOD)
	lot("Doorstep", WALNUT, 26, 0, 16, 38, 0.12, 18, WOOD)
	local brick = Enum.Material.Brick
	lot("StoreWall", BRICK, 4, 0, 18, 5, 16, 60, brick)
	lot("StoreWall", BRICK, 59, 0, 18, 60, 16, 60, brick)
	-- The back wall of the shop, with the way into the Instrument Hall.
	lot("StoreWall", BRICK, 5, 0, 59, DOORWAY[1], 16, 60, brick)
	lot("StoreWall", BRICK, DOORWAY[2], 0, 59, 59, 16, 60, brick)
	lot("StoreWall", BRICK, DOORWAY[1], DOOR_HIGH, 59, DOORWAY[2], 16, 60, brick)
	for _, x in DOORWAY do
		lot("DoorFrame", AMBER, x - 0.25, 0, 58.85, x + 0.25, DOOR_HIGH, 60.15)
	end
	lot(
		"DoorFrame",
		AMBER,
		DOORWAY[1] - 0.25,
		DOOR_HIGH - 0.25,
		58.85,
		DOORWAY[2] + 0.25,
		DOOR_HIGH + 0.25,
		60.15
	)
	ghost(
		lot("ZoneCarpet", BRICK, DOORWAY[1] + 0.6, 0.1, 46, DOORWAY[2] - 0.6, 0.14, 59, Enum.Material.Fabric)
	)
	lot("Plinth", CHARCOAL, 60, 0, 18, 60.35, 1.2, 60)
	lot("Plinth", CHARCOAL, 3.65, 0, 18, 4, 1.2, 60)
	-- A solid rim over the furniture; the middle is glass, so the camera has room and the store light.
	for _, b in { { 4, 20, 8, 60 }, { 56, 20, 60, 60 }, { 8, 56, 56, 60 }, { 4, 18, 60, 20 } } do
		lot("RoofRim", CHARCOAL, b[1], 16, b[2], b[3], 16.6, b[4])
	end
	for _, b in
		{ { 8, 20, 8.25, 56 }, { 55.75, 20, 56, 56 }, { 8.25, 55.75, 55.75, 56 }, { 8.25, 20, 55.75, 20.25 } }
	do
		ghost(lot("RoofLight", AMBER, b[1], 16.05, b[2], b[3], 16.5, b[4]))
	end
	local eaves, ridge, middle = 16.6, 19.6, 38
	for _, edge in { 20, 56 } do
		-- One pane per side, from the rim up to the ridge, with thin bars on it.
		local low = Vector3.new(0, eaves, -edge)
		local high = Vector3.new(0, ridge, -middle)
		local slope = CFrame.lookAt((low + high) / 2, high)
		local length = (high - low).Magnitude
		local pane = ghost(part("RoofGlass", Vector3.new(48, 0.15, length), DESIGN * slope, GLASS))
		pane.Transparency = 0.72
		pane.CanQuery = false
		for x = -20, 20, 4 do
			ghost(
				part(
					"RoofBar",
					Vector3.new(0.14, 0.2, length),
					DESIGN * slope * CFrame.new(x, 0.04, 0),
					CHARCOAL
				)
			)
		end
		ghost(part("RoofBar", Vector3.new(48, 0.2, 0.14), DESIGN * slope * CFrame.new(0, 0.04, 0), CHARCOAL))
		-- The triangles that close the roof at both ends: one wedge per side of the ridge.
		for _, x in { 8.15, 55.85 } do
			local wedge = Instance.new("WedgePart")
			wedge.Name = "RoofGable"
			wedge.Anchored = true
			wedge.Size = Vector3.new(0.3, ridge - eaves, math.abs(middle - edge))
			-- A wedge is high at its back (+Z): turn the back towards the ridge.
			local at = CFrame.new(x - HALF, (eaves + ridge) / 2, -(edge + middle) / 2)
			wedge.CFrame = DESIGN * at * CFrame.Angles(0, if edge < middle then math.pi else 0, 0)
			wedge.Color = CHARCOAL
			wedge.Material = SMOOTH
			wedge.CanCollide = false
			wedge.Parent = folder
		end
	end
	ghost(lot("RoofRidge", CHARCOAL, 8, 19.65, 37.75, 56, 20, 38.25))
end

-- The Instrument Hall behind the shop (D57): the same bricks, a dark ceiling with three strips of glass, and a low plinth
-- under every instrument. The instruments themselves are drawn by every screen (client/world/StoreHall).
local function buildHall()
	local h, brick = store.hall, Enum.Material.Brick
	local top = h.height
	lot("StoreFloor", WALNUT, h.x0 + 1, 0, h.z0 - 1, h.x1 - 1, 0.1, h.z1 - 1, WOOD)
	lot("StoreWall", BRICK, h.x0, 0, h.z0, h.x0 + 1, top, h.z1, brick)
	lot("StoreWall", BRICK, h.x1 - 1, 0, h.z0, h.x1, top, h.z1, brick)
	lot("StoreWall", BRICK, h.x0 + 1, 0, h.z1 - 1, h.x1 - 1, top, h.z1, brick)
	lot("Plinth", CHARCOAL, h.x1, 0, h.z0, h.x1 + 0.35, 1.2, h.z1)
	lot("Plinth", CHARCOAL, h.x0 - 0.35, 0, h.z0, h.x0, 1.2, h.z1)
	local x = h.x0
	for _, glass in { { 12, 20 }, { 28, 36 }, { 44, 52 } } do
		lot("RoofRim", CHARCOAL, x, top, h.z0, glass[1], top + 0.6, h.z1)
		local pane = ghost(lot("RoofGlass", GLASS, glass[1], top + 0.2, h.z0, glass[2], top + 0.4, h.z1))
		pane.Transparency = 0.6
		pane.CanQuery = false
		for z = h.z0 + 11, h.z1 - 6, 11 do
			ghost(lot("RoofBar", CHARCOAL, glass[1], top, z - 0.15, glass[2], top + 0.5, z + 0.15))
		end
		x = glass[2]
	end
	lot("RoofRim", CHARCOAL, x, top, h.z0, h.x1, top + 0.6, h.z1)
	-- The way along the right wall, past every row.
	ghost(lot("ZoneCarpet", BRICK, 54.4, 0.1, h.z0 - 1, 58, 0.14, h.z1 - 3, Enum.Material.Fabric))
	for _, section in store.sections do
		for _, zone in section.zones do
			if zone[2] > h.z0 then
				local x0, z0 = zone[1], zone[2]
				ghost(
					lot(
						"ZoneCarpet",
						GRAPHITE,
						x0,
						0.1,
						z0 + 1.6,
						x0 + zone[3],
						0.13,
						z0 + zone[4] - 0.4,
						Enum.Material.Fabric
					)
				)
			end
		end
	end
	for _, sign in store.signs do
		local at = sign.at
		for _, side in { -1, 1 } do
			local px = at[1] + side * (sign.width / 2 - 0.6) - HALF
			ghost(
				rod(
					DESIGN,
					"SignRod",
					CHARCOAL,
					Vector3.new(px, at[2] + 1, -at[3]),
					Vector3.new(px, top, -at[3]),
					0.07
				)
			)
		end
	end
end

-- Lamps under the rim and the ridge: under a glass roof the room would be as blue as the sky.
local function buildLights()
	for _, x in { 14, 32, 50 } do
		for _, z in { 27, 41, 53, 72, 90, 108, 120, 131 } do
			local at = DESIGN * CFrame.new(x - HALF, 13.5, -z)
			local spot = ghost(part("StoreLight", Vector3.new(0.2, 0.2, 0.2), at, CHALK))
			spot.Transparency = 1
			spot.CanQuery = false
			local light = Instance.new("PointLight")
			light.Color = hex("#FFE0B0")
			light.Brightness = 0.28
			light.Range = 26
			light.Shadows = false
			light.Parent = spot
		end
	end
end

-- Front ----------------------------------------------------------------------------

-- "Music Store" as strokes on a grid: width, then lines of x, y pairs (the design's own letters).
local LETTERS: { [string]: { width: number, strokes: { { number } } } } = {
	M = { width = 3, strokes = { { 0, 0, 0, 3, 1.5, 1.3, 3, 3, 3, 0 } } },
	u = { width = 1.7, strokes = { { 0, 2, 0, 0.5, 0.45, 0, 1.25, 0, 1.7, 0.5 }, { 1.7, 2, 1.7, 0 } } },
	s = {
		width = 1.6,
		strokes = {
			{ 1.6, 1.75, 1.2, 2, 0.4, 2, 0, 1.6, 0.35, 1.1, 1.25, 0.9, 1.6, 0.45, 1.2, 0, 0.4, 0, 0, 0.25 },
		},
	},
	i = { width = 0, strokes = { { 0, 0, 0, 2 }, { 0, 2.7, 0, 3.1 } } },
	c = {
		width = 1.6,
		strokes = { { 1.6, 1.6, 1.15, 2, 0.45, 2, 0, 1.5, 0, 0.5, 0.45, 0, 1.15, 0, 1.6, 0.4 } },
	},
	S = {
		width = 2.1,
		strokes = {
			{
				2.1,
				2.6,
				1.6,
				3,
				0.5,
				3,
				0,
				2.5,
				0,
				2,
				0.5,
				1.6,
				1.6,
				1.4,
				2.1,
				1,
				2.1,
				0.5,
				1.6,
				0,
				0.5,
				0,
				0,
				0.4,
			},
		},
	},
	t = { width = 1.1, strokes = { { 0.35, 2.8, 0.35, 0.4, 0.75, 0, 1.1, 0 }, { 0, 2, 1.1, 2 } } },
	o = {
		width = 1.7,
		strokes = { { 0.45, 0, 0, 0.5, 0, 1.5, 0.45, 2, 1.25, 2, 1.7, 1.5, 1.7, 0.5, 1.25, 0, 0.45, 0 } },
	},
	r = { width = 1.1, strokes = { { 0, 0, 0, 2 }, { 0, 1.3, 0.55, 2, 1.1, 2 } } },
	e = {
		width = 1.7,
		strokes = {
			{ 0, 1.05, 1.7, 1.05, 1.7, 1.5, 1.25, 2, 0.45, 2, 0, 1.5, 0, 0.5, 0.45, 0, 1.3, 0, 1.7, 0.3 },
		},
	},
}
local LETTER_GAP, WORD_GAP = 1.15, 1.3

-- Letters standing on the sign: a flat bar per stroke, a disc on every corner.
local function buildName(text: string, centre: number, y: number, z: number, scale: number, thick: number)
	local width = -LETTER_GAP
	for ch in string.gmatch(text, ".") do
		width += if ch == " " then WORD_GAP else LETTERS[ch].width + LETTER_GAP
	end
	local x = centre - width * scale / 2 - HALF
	local depth = 0.25
	for ch in string.gmatch(text, ".") do
		if ch == " " then
			x += WORD_GAP * scale
			continue
		end
		local letter = LETTERS[ch]
		for _, line in letter.strokes do
			local before: Vector3? = nil
			for i = 1, #line, 2 do
				local p = Vector3.new(x + line[i] * scale, y + line[i + 1] * scale, -z + depth / 2)
				local disc = ghost(
					rod(
						DESIGN,
						"Letter",
						CHARCOAL,
						p - Vector3.zAxis * depth / 2,
						p + Vector3.zAxis * depth / 2,
						thick / 2
					)
				)
				disc.CanQuery = false
				if before then
					local bar = ghost(
						part(
							"Letter",
							Vector3.new(depth, thick, (p - before).Magnitude),
							DESIGN
								* CFrame.lookAt((before + p) / 2, p, Vector3.zAxis)
								* CFrame.Angles(0, 0, math.pi / 2),
							CHARCOAL
						)
					)
					bar.CanQuery = false
				end
				before = p
			end
		end
		x += (letter.width + LETTER_GAP) * scale
	end
end

local function buildFront()
	for _, b in { { 4, 8 }, { 24, 26 }, { 38, 40 }, { 56, 60 } } do
		lot("FrontPillar", CHARCOAL, b[1], 0, 16, b[2], 12, 18)
	end
	for _, x in { 8, 40 } do
		lot("WindowBase", BRICK, x, 0, 16, x + 16, 2, 18, Enum.Material.Brick)
		lot("WindowLedge", AMBER, x - 0.3, 2, 15.6, x + 16.3, 2.4, 18)
		lot("WindowBar", CHARCOAL, x + 7.8, 2.4, 16.4, x + 8.2, 12, 16.8)
		-- Not Enum.Material.Glass: Roblox draws no writing behind that, and every sign in here is one (audit D1).
		local pane = lot("WindowGlass", GLASS, x, 2.4, 16.5, x + 16, 12, 16.6)
		pane.Transparency = 0.8
		pane.CastShadow = false
	end
	for _, x in { 25.65, 38 } do
		ghost(lot("DoorTrim", AMBER, x, 0, 15.85, x + 0.35, 12, 16))
	end
	lot("AmpHead", CHARCOAL, 4, 12, 16, 60, 20, 18)
	ghost(lot("AmpTrim", AMBER, 4, 12, 15.7, 60, 12.4, 16))
	ghost(lot("NameFrame", AMBER, 7.6, 13.4, 15.8, 56.4, 19, 16))
	ghost(lot("NamePanel", CREAM, 8, 13.8, 15.6, 56, 18.6, 15.8))
	for i, x in { 11.4, 15.4, 48.6 } do
		local at = Vector3.new(x - HALF, 16.2, -15.6)
		ghost(rod(DESIGN, "Knob", CHARCOAL, at, at + Vector3.zAxis * 0.9, 1.3))
		local tip = at + Vector3.new(if i == 3 then 0.6 else -0.55, 0.9, 0.95)
		ghost(beam(DESIGN, "KnobMark", CREAM, at + Vector3.zAxis * 0.95, tip, 0.24))
	end
	local lamp = Vector3.new(52.8 - HALF, 16.2, -15.6)
	ghost(rod(DESIGN, "SignLamp", AMBER, lamp, lamp + Vector3.zAxis * 0.6, 0.9)).Material = Enum.Material.Neon
	buildName("Music Store", 32, 14.8, 15.6, 0.95, 0.5)

	-- Steel corners and the carrying handle of the amp.
	for _, left in { true, false } do
		local a, b = if left then 3.7 else 57.6, if left then 6.4 else 60.3
		for _, y in { 0, 17.6 } do
			local top = if y == 0 then 2 else 20
			ghost(lot("Corner", SILVER, a, y, 15.4, b, top, 15.7, METAL))
			local side = if left then 3.7 else 60
			ghost(lot("Corner", SILVER, side, y, 15.7, side + 0.3, top, 18, METAL))
		end
		ghost(lot("Corner", SILVER, a, 20, 15.4, b, 20.3, 18, METAL))
	end
	for _, x in { 22, 40 } do
		ghost(lot("HandleFoot", SILVER, x, 20, 16.3, x + 2, 21, 17.7, METAL))
	end
	local bend = { { 23, 21 }, { 25.5, 22.6 }, { 38.5, 22.6 }, { 41, 21 } }
	for i = 2, #bend do
		local a, b = bend[i - 1], bend[i]
		ghost(
			beam(
				DESIGN,
				"Handle",
				WALNUT,
				Vector3.new(a[1] - HALF, a[2], -17),
				Vector3.new(b[1] - HALF, b[2], -17),
				0.9
			)
		)
	end
end

-- Furniture ------------------------------------------------------------------------

-- A framed panel behind a display; `icon` is drawn on it by the client.
local function backPanel(
	f: CFrame,
	width: number,
	y0: number,
	y1: number,
	color: Color3,
	frame: Color3,
	icon: string?
)
	box(f, "PanelFrame", frame, -width / 2, y0, -1.5, width / 2, y1, -1.2)
	local panel = box(f, "Panel", color, -width / 2 + 0.3, y0 + 0.3, -1.2, width / 2 - 0.3, y1 - 0.3, -1.08)
	panel:SetAttribute("PanelIcon", icon)
end

local function plinth(f: CFrame, w: number, h: number, d: number, z: number)
	box(f, "PlinthBase", CHARCOAL, -w / 2, 0, z - d / 2, w / 2, h - 0.15, z + d / 2)
	box(f, "PlinthTop", AMBER, -w / 2 - 0.05, h - 0.15, z - d / 2 - 0.05, w / 2 + 0.05, h, z + d / 2 + 0.05)
end

local function guitarBay(z: number)
	local f = furniture(6.5, z, 90)
	backPanel(f, 8, 0, 9, GRAPHITE, OAK, nil)
	for _, x in { -2.6, 2.6 } do
		box(f, "Hook", SILVER, x - 0.25, 6.5, -1.08, x + 0.25, 6.7, -0.55, METAL).CanCollide = false
	end
	plinth(f, 3.4, 1, 2.2, 0.35)
end

local function micCounter(z: number, icon: string, pole: boolean)
	local f = furniture(57.5, z, -90)
	backPanel(f, 5.6, 3.6, 7, TEAL, CHARCOAL, icon)
	box(f, "Counter", CHARCOAL, -2.7, 0, -1.4, 2.7, 2.7, 1.2)
	box(f, "CounterTop", OAK, -3, 2.7, -1.5, 3, 3, 1.5, WOOD)
	if pole then
		rod(f, "MicFoot", SILVER, Vector3.new(0, 3, 0.2), Vector3.new(0, 3.12, 0.2), 0.55)
		rod(f, "MicPole", SLATE, Vector3.new(0, 3.12, 0.2), Vector3.new(0, 3.72, 0.2), 0.09)
	end
end

local function mixerTable(x: number, icon: string)
	local f = furniture(x, 57.5, 0)
	backPanel(f, 7.6, 3.4, 7, FOAM, CHARCOAL, icon)
	box(f, "Table", CHARCOAL, -3.4, 0, -1.4, 3.4, 2.5, 1.2)
	box(f, "TableGrill", WALNUT, -3, 0.4, 1.2, 3, 2.1, 1.3)
	box(f, "TableTop", OAK, -3.9, 2.5, -1.5, 3.9, 2.8, 1.5, WOOD)
end

local function speakerRack(z: number)
	local f = furniture(57.5, z, -90)
	box(f, "RackSide", CHARCOAL, -3, 0, -1.4, -2.7, 6, 1.4)
	box(f, "RackSide", CHARCOAL, 2.7, 0, -1.4, 3, 6, 1.4)
	box(f, "RackBack", SAND, -2.7, 0.3, -1.4, 2.7, 5.75, -1.2)
	box(f, "RackShelf", OAK, -2.7, 0, -1.4, 2.7, 0.3, 1.4, WOOD)
	box(f, "RackShelf", OAK, -2.7, 2.7, -1.2, 2.7, 3, 1.4, WOOD)
	box(f, "RackShelf", OAK, -2.7, 5.75, -1.4, 2.7, 6, 1.4, WOOD)
end

local function buildFurniture()
	for _, section in store.sections do
		local z = section.zones[1]
		if section.id ~= "decor" and section.sign then
			local rug = lot(
				"ZoneCarpet",
				GRAPHITE,
				z[1],
				0.1,
				z[2],
				z[1] + z[3],
				0.13,
				z[2] + z[4],
				Enum.Material.Fabric
			)
			ghost(rug)
		end
	end
	for _, z in { 24, 32, 40 } do
		guitarBay(z)
	end
	micCounter(23, "mic", true)
	micCounter(29, "mic", false)
	for i, icon in { "mixer", "mixer", "amp", "mixer" } do
		mixerTable(12 + i * 8, icon)
	end
	-- The console has a table of its own in front.
	local desk = furniture(32, 51, 0)
	box(desk, "Table", CHARCOAL, -3.9, 0, -1.3, 3.9, 2.5, 1.3)
	box(desk, "TableGrill", WALNUT, -3.5, 0.4, 1.3, 3.5, 2.1, 1.4)
	box(desk, "TableTop", OAK, -4.4, 2.5, -1.6, 4.4, 2.8, 1.6, WOOD)
	speakerRack(35)
	speakerRack(41)

	local island = furniture(32, 36, 0)
	box(island, "Island", CHARCOAL, -5.7, 0, -1.7, 5.7, 2.3, 1.7)
	box(island, "IslandGrill", WALNUT, -5.3, 0.4, 1.7, 5.3, 1.9, 1.8)
	box(island, "IslandTop", OAK, -6, 2.3, -2, 6, 2.6, 2, WOOD)
	for _, x in { -4, 0, 4 } do
		box(island, "IslandPad", SLATE, x - 1.1, 2.6, 0, x + 1.1, 2.72, 1.7).CanCollide = false
	end
	box(island, "IslandPad", SLATE, -2.2, 2.6, -1.7, 2.2, 2.72, -0.1).CanCollide = false -- the big strip

	local decor = furniture(10.5, 51.5, 0)
	box(decor, "Stage", OAK, -5.5, 0, -7.5, 5.5, 0.3, 7.5, WOOD)
	ghost(box(decor, "StageEdge", AMBER, -5.5, 0.2, 7.5, 5.6, 0.31, 7.6))
	ghost(box(decor, "StageEdge", AMBER, 5.5, 0.2, -7.5, 5.6, 0.31, 7.5))
	local board = furniture(8, 58.85, 0, 1.9)
	box(board, "PosterBoard", CHARCOAL, -2.3, 0, -0.15, 2.3, 4.8, 0.05)
	box(board, "PosterBoard", CREAM, -2, 0.3, 0.05, 2, 4.5, 0.12)

	local till = furniture(store.cashier.x, store.cashier.z, 180)
	box(till, "Checkout", CHARCOAL, -3.7, 0, -1.2, 3.7, 3, 1.2)
	box(till, "CheckoutGrill", AMBER, -3.3, 0.4, 1.2, 3.3, 2.6, 1.3)
	box(till, "CheckoutGrill", WALNUT, -3.1, 0.6, 1.3, 3.1, 2.4, 1.4)
	box(till, "CheckoutTop", OAK, -4, 3, -1.5, 4, 3.3, 1.5, WOOD)
	box(till, "Till", GRAPHITE, 1.2, 3.3, -0.7, 3.2, 4.1, 0.7)
	box(till, "TillScreen", CREAM, 1.4, 4.1, -0.3, 3, 5, -0.1)
	-- Who serves, a mat to stand on, and what the prompt hangs on (client/world/StoreWorld).
	AssetLibrary.clone(CLERK, till * CFrame.new(0, 0, -2.6) * CFrame.Angles(0, math.pi, 0), 1, folder)
	ghost(box(till, "CashierMat", AMBER, -3.6, 0, 1.9, 3.6, 0.05, 5.1))
	ghost(box(till, "CashierMat", CHARCOAL, -3.3, 0.02, 2.2, 3.3, 0.08, 4.8))
	local spot = ghost(box(till, "Cashier", CHALK, -0.5, 3.3, 0.6, 0.5, 4.3, 1.6))
	spot.Transparency = 1
	spot.CanQuery = false
	spot:SetAttribute("Cashier", true)

	plinth(furniture(44, 20.5, 180), 8, 1.6, 3, 0)
end

-- Signs: a dark frame with a cream face and a coloured block for the icon. The client writes on them.
local function sign(
	at: { number },
	turn: number,
	w: number,
	text: string,
	icon: string,
	accent: string,
	dark: boolean
)
	local f = furniture(at[1], at[3], turn, at[2])
	local h = 1.9
	local left = -w / 2
	box(f, "SignFrame", CHARCOAL, left - 0.15, -h / 2 - 0.15, -0.15, w / 2 + 0.15, h / 2 + 0.15, 0)
	local face = box(f, "SignFace", CREAM, left + 2.1, -h / 2, 0, w / 2, h / 2, 0.2)
	face:SetAttribute("SignText", text)
	local block = box(f, "SignBlock", hex(accent), left, -h / 2, 0, left + 2.1, h / 2, 0.2)
	block:SetAttribute("SignIcon", icon)
	block:SetAttribute("SignDark", dark)
end

-- So high that it does not fill the screen of somebody who stands next to it (audit D7).
local CASHIER_Y = 13.2
local function buildSigns()
	for _, section in store.sections do
		if section.sign then
			sign(
				section.sign,
				section.signTurn,
				section.signWidth,
				section.name,
				section.icon,
				section.accent,
				section.id == "speakers"
			)
		end
	end
	-- Over the counter, to be read from the door and from inside.
	local c = store.cashier
	for _, turn in { 0, 180 } do
		sign({ c.x, CASHIER_Y, c.z }, turn, 9.4, "Cashier", "cash", "#F2A33A", true)
	end
	for _, dx in { -3.6, 3.6 } do
		local x = c.x + dx - HALF
		local low = Vector3.new(x, CASHIER_Y + 1, -c.z)
		ghost(rod(DESIGN, "SignRod", CHARCOAL, low, Vector3.new(x, 16.4, -c.z), 0.08))
	end
	local middle = (DOORWAY[1] + DOORWAY[2]) / 2
	sign({ middle, DOOR_HIGH + 1.6, 58.7 }, 0, 10, "Instrument Hall", "guitar", "#F2A33A", true)
	for _, one in store.signs do
		sign(one.at, 0, one.width, one.name, one.icon, one.accent, one.accent == "#E9C24A")
	end
end

-- Goods ----------------------------------------------------------------------------
local ON_WALL = 0.82 -- size of the guitars on the wall next to the one in front

-- An item with its base centre at `at` (furniture axes: front towards +Z). Returns nil if its model is
-- not imported.
local function goods(item: any, at: CFrame, scale: number): Model?
	local forward = at * CFrame.Angles(0, math.pi, 0) -- models face -Z
	if item.prop then
		local prop = StoreProps.build(item.prop)
		prop:PivotTo(forward)
		prop.Parent = folder
		local plug = item.ref and UiModels.plugOf(item.ref)
		if plug then
			AssetLibrary.clone(plug, forward, 1.4, folder)
		end
		return prop
	end
	return AssetLibrary.clone(UiModels.device(item.ref, 2), forward, scale, folder)
end

local function buildGoods()
	for _, section in store.sections do
		for _, item in section.items do
			local at = item.at
			local f = furniture(at[1], at[3], item.turn, at[2])
			if at[3] > store.hall.z0 then
				local v = visuals[item.ref]
				local w, d = v.size[1] * item.scale + 0.7, v.size[3] * item.scale + 0.7
				plinth(furniture(at[1], at[3], 0), w, at[2] - 0.1, d, 0)
			end
			if not UiModels.isMade(item.ref) then
				goods(item, f, item.scale)
			end
			-- What a tap or click on the item hits.
			local hit = box(f, "StoreItem", CHALK, -1.7, -0.2, -1.2, 1.7, 3.4, 1.3)
			hit.Transparency = 1
			ghost(hit)
			hit:SetAttribute("StoreItem", item.id)
			if section.id == "guitars" and at[3] < store.hall.z0 then
				-- Two more on the wall behind it.
				for _, x in { -2.6, 2.6 } do
					goods(item, furniture(6.5, at[3], 90) * CFrame.new(x, 3.2, -0.72), item.scale * ON_WALL)
				end
			elseif item.id == "speaker_small" then
				for _, x in { -1.35, 1.35 } do
					goods(item, furniture(57.5, at[3], -90) * CFrame.new(x, 0.3, 0.1), 1.4)
				end
			end
		end
	end
	-- In the window: what the first client needs, and what comes later.
	local window = { { 42, "guitar_acoustic", 1.4 }, { 45.8, "amp_basic", 1.25 } }
	for _, w in window do
		goods({ ref = w[2] }, furniture(w[1] :: number, 20.4, 0, 1.7), w[3] :: number)
	end
end

-- Where players arrive with the teleport: on the pad, looking at the door. `spread` tells several players
-- apart.
function StoreBuilder.arrival(spread: number): CFrame
	local x = store.arrive[1] + (spread % 3 - 1) * 2.4
	local z = store.arrive[2] - math.floor(spread / 3) % 2 * 2.4
	local from = DESIGN * Vector3.new(x - HALF, 3.6, -z)
	return CFrame.lookAt(from, DESIGN * Vector3.new(store.door[1] - HALF, 3.6, -store.door[2]))
end

function StoreBuilder.build(parent: Instance)
	folder = Instance.new("Folder")
	folder.Name = "MusicStore"
	buildYard()
	buildShell()
	buildHall()
	buildFront()
	buildFurniture()
	buildSigns()
	buildGoods()
	buildLights()
	folder.Parent = parent
end

return StoreBuilder
