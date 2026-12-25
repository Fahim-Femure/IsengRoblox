--!strict
-- The town around the plots (D36): grass and hills, trees, a street with sidewalks and lamps, landmarks in
-- the distance (Landmarks), and the stations clients come out of. Built once per server from plain parts and
-- terrain, so it needs no imported models. Only looks: nothing here is in anybody's way.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local storeConfig = require(Shared:WaitForChild("config"):WaitForChild("store") :: ModuleScript) :: any

local EncoreHall = require(script.Parent:WaitForChild("EncoreHall") :: ModuleScript) :: any
local Fence = require(script.Parent:WaitForChild("Fence") :: ModuleScript) :: any
local Landmarks = require(script.Parent:WaitForChild("Landmarks") :: ModuleScript) :: any
local Park = require(script.Parent:WaitForChild("Park") :: ModuleScript) :: any
local PlotBuilder = require(script.Parent:WaitForChild("PlotBuilder") :: ModuleScript) :: any
local Trees = require(script.Parent:WaitForChild("Trees") :: ModuleScript) :: any

local hex = Color3.fromHex
local ROOF, LIT = hex("#45434A"), hex("#FFE3B0")
local CHARCOAL, CHALK, STONE = hex("#2B2A2E"), hex("#FAF6EF"), hex("#B9B3AA")
local LAWN = hex("#6F9A4F")
local ASPHALT, TEAL = hex("#4A4850"), hex("#2E8C86")

local W, DEPTH, GAP = plotConfig.size[1], plotConfig.size[2], plotConfig.plotGap
local HALF_ROW = (3 * W + 2 * GAP) / 2 -- the plots reach from -HALF_ROW to HALF_ROW
local STREET_HALF, SIDEWALK = plotConfig.street.half, plotConfig.street.sidewalk
local PARK = plotConfig.street.park -- half as wide as the park in the middle of the boulevard
local CURB = STREET_HALF - SIDEWALK -- where the lanes end, seen from the middle
-- The street runs from the Music Store's lot (D37) to the far end of the town.
local STREET_START = Store.FRONT
local END_LAND = 64 -- open ground past the last plots
local STREET_END = HALF_ROW + END_LAND
local BACK = STREET_HALF + DEPTH -- where the plots end, away from the street
local GROUND = PlotBuilder.GROUND
local EDGE = BACK + 9 -- where the town ends, on both sides of the street
local WEST = Store.FRONT - storeConfig.size[2] - 18 -- behind the Music Store
-- Beside the middle of a plot, in studs. No trees close to it: the player's camera is there, and the Encore Stage stands
-- around 50 (config/plot).
local STREET_TREES = { 92, 108 }
local STREET_LAMPS = { 26, 75, 124 }

local Scenery = {}

local random = Random.new(36) -- the same town on every server
local folder: Folder

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

-- Decoration: no collisions, no taps.
local function deco(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = part(name, size, cf, color, material)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

-- Land around the Music Store and the station behind it that stays clear of plants.
local KEEP = { x0 = Store.FRONT - storeConfig.size[2] - 9, x1 = Store.FRONT + 9, z0 = -54, z1 = 40 }

local function kept(x: number, z: number): boolean
	return x > KEEP.x0 and x < KEEP.x1 and z > KEEP.z0 and z < KEEP.z1
end

local function round(x: number, y: number, z: number, scale: number)
	Trees.round(Vector3.new(x, y, z), scale, random, folder)
end

local function anyTree(x: number, y: number, z: number, scale: number)
	if kept(x, z) then
		return
	end
	Trees.any(Vector3.new(x, y, z), scale, random, folder)
end

local function bush(x: number, y: number, z: number, scale: number)
	Trees.bush(Vector3.new(x, y, z), scale, random, folder)
end

-- Ground ------------------------------------------------------------------------

-- Hills around the town, higher further away. Returns the height at a point, for the trees on them.
local hills: { { x: number, z: number, radius: number, top: number } } = {}

local function heightAt(x: number, z: number): number
	local best = 0
	for _, h in hills do
		local d2 = (x - h.x) ^ 2 + (z - h.z) ^ 2
		if d2 < h.radius ^ 2 then
			best = math.max(best, math.sqrt(h.radius ^ 2 - d2) - h.radius + h.top)
		end
	end
	return best
end

local function buildGround()
	local terrain = Workspace.Terrain
	local grass = Enum.Material.Grass
	local wide, far = STREET_END + 220, BACK + 230
	-- Everywhere but under the plots and the street, where blades of grass would stick through.
	for _, side in { -1, 1 } do
		terrain:FillBlock(
			CFrame.new(0, -4, side * (BACK + far) / 2),
			Vector3.new(wide * 2, 8, far - BACK),
			grass
		)
		terrain:FillBlock(
			CFrame.new(side * (STREET_END + wide) / 2, -4, 0),
			Vector3.new(wide - STREET_END, 8, BACK * 2),
			grass
		)
		for _, x in { -HALF_ROW - END_LAND / 2, HALF_ROW + END_LAND / 2 } do
			terrain:FillBlock(
				CFrame.new(x, -4, side * (STREET_HALF + BACK) / 2),
				Vector3.new(END_LAND, 8, DEPTH),
				grass
			)
		end
	end
	-- No grass on the store's lot, nor on the way to the station beside it.
	local depth, half = storeConfig.size[2], storeConfig.size[1] / 2
	terrain:FillBlock(
		CFrame.new(Store.FRONT - depth / 2 + 4, 0, -8),
		Vector3.new(depth + 8, 16, half * 2 + 24),
		Enum.Material.Air
	)
	part(
		"StoreSide",
		Vector3.new(storeConfig.gap, GROUND, half * 2 + 24),
		CFrame.new(Store.FRONT + storeConfig.gap / 2, GROUND / 2, -8),
		STONE,
		Enum.Material.Pavement
	)
	part(
		"StoreSide",
		Vector3.new(depth, GROUND, 20),
		CFrame.new(Store.FRONT - depth / 2, GROUND / 2, -half - 10),
		LAWN,
		Enum.Material.Grass
	)
	part(
		"StoreSide",
		Vector3.new(depth, GROUND, 4),
		CFrame.new(Store.FRONT - depth / 2, GROUND / 2, half + 2),
		LAWN,
		Enum.Material.Grass
	)
	local function hill(x: number, z: number, radius: number, top: number)
		table.insert(hills, { x = x, z = z, radius = radius, top = top })
		terrain:FillBall(Vector3.new(x, top - radius, z), radius, grass)
	end
	hill(STREET_END + 53, 0, 52, 30) -- the street goes into this one (Fence)
	for _, side in { -1, 1 } do
		for x = -wide + 60, wide - 60, 120 do
			local top = random:NextNumber(16, 34)
			hill(x + random:NextNumber(-20, 20), side * (BACK + random:NextNumber(150, 185)), top * 3.4, top)
		end
		for z = -110, 110, 110 do
			local top = random:NextNumber(16, 30)
			hill(side * (STREET_END + random:NextNumber(110, 140)), z, top * 3.2, top)
		end
	end
end

local function buildStreet()
	local length = STREET_END - STREET_START
	local middle = (STREET_END + STREET_START) / 2
	local flat = Enum.Material.SmoothPlastic
	part(
		"Street",
		Vector3.new(length, 0.2, STREET_HALF * 2),
		CFrame.new(middle, 0.1, 0),
		ASPHALT,
		Enum.Material.Asphalt
	)
	for _, side in { -1, 1 } do
		-- As high as the plots' own land, so nobody trips.
		part(
			"Sidewalk",
			Vector3.new(length, GROUND, SIDEWALK),
			CFrame.new(middle, GROUND / 2, side * (STREET_HALF - SIDEWALK / 2)),
			STONE,
			Enum.Material.Pavement
		)
		part(
			"Curb",
			Vector3.new(length, GROUND + 0.04, 0.4),
			CFrame.new(middle, (GROUND + 0.04) / 2, side * (STREET_HALF - SIDEWALK - 0.2)),
			CHALK,
			Enum.Material.Concrete
		)
	end
	-- The park between the lanes: from the store's forecourt to the square before the tunnel.
	local west, east = STREET_START + 30, STREET_END - 44
	local long, centre = east - west, (east + west) / 2
	part(
		"Park",
		Vector3.new(long, GROUND, PARK * 2),
		CFrame.new(centre, GROUND / 2, 0),
		LAWN,
		Enum.Material.Grass
	)
	part(
		"ParkWay",
		Vector3.new(long, GROUND + 0.04, 9),
		CFrame.new(centre, (GROUND + 0.04) / 2, 0),
		STONE,
		Enum.Material.Pavement
	)
	for _, side in { -1, 1 } do
		part(
			"Curb",
			Vector3.new(long, GROUND + 0.06, 0.4),
			CFrame.new(centre, (GROUND + 0.06) / 2, side * PARK),
			CHALK,
			Enum.Material.Concrete
		)
		for x = STREET_START + 8, STREET_END - 8, 26 do
			deco(
				"Lane",
				Vector3.new(7, 0.04, 0.5),
				CFrame.new(x, 0.22, side * (PARK + CURB) / 2),
				CHALK,
				flat
			)
		end
	end
	for _, x in { west, east } do
		part(
			"Curb",
			Vector3.new(0.4, GROUND + 0.06, PARK * 2),
			CFrame.new(x, (GROUND + 0.06) / 2, 0),
			CHALK,
			Enum.Material.Concrete
		)
	end
	-- A crossing at every gate, over both lanes and through the park.
	for col = 0, 2 do
		local x = PlotBuilder.plotFrame(col).Position.X + W / 2
		for _, side in { -1, 1 } do
			for i = -3, 3 do
				deco(
					"Crossing",
					Vector3.new(1.1, 0.04, CURB - PARK - 1.2),
					CFrame.new(x + i * 2.1, 0.22, side * (PARK + CURB) / 2),
					CHALK,
					flat
				)
			end
		end
		if col ~= 1 then
			part(
				"ParkWay",
				Vector3.new(16, GROUND + 0.05, PARK * 2 - 0.8),
				CFrame.new(x, (GROUND + 0.05) / 2, 0),
				STONE,
				Enum.Material.Pavement
			)
		end
	end
end

-- Trees, benches and lamps along the way through the park; the Encore Hall has the middle to itself.
local function buildPark()
	local west, east = STREET_START + 30, STREET_END - 44
	local bench = plotConfig.street.hall + 12
	local n = 0
	for x = west + 14, east - 14, 38 do
		n += 1
		local clear = math.abs(x) > bench
		for col = 0, 2 do -- the crossings
			clear = clear and math.abs(x - PlotBuilder.plotFrame(col).Position.X - W / 2) > 14
		end
		if clear then
			for _, side in { -1, 1 } do
				anyTree(x + side * 5, GROUND, side * (PARK - 5), 0.95)
				local at = CFrame.new(x, 0, side * 6)
				deco(
					"Bench",
					Vector3.new(5, 0.35, 1.5),
					at * CFrame.new(0, GROUND + 1.4, 0),
					hex("#B9844F"),
					Enum.Material.Wood
				)
				deco(
					"Bench",
					Vector3.new(5, 1.5, 0.3),
					at * CFrame.new(0, GROUND + 2.3, side * 0.8),
					hex("#B9844F"),
					Enum.Material.Wood
				)
				for _, dx in { -1.9, 1.9 } do
					deco(
						"Bench",
						Vector3.new(0.3, 1.3, 1.3),
						at * CFrame.new(dx, GROUND + 0.65, 0),
						CHARCOAL,
						Enum.Material.Metal
					)
				end
			end
			if n % 2 == 0 then
				bush(x + 15, GROUND, PARK - 3.5, 1.3)
				bush(x - 15, GROUND, 3.5 - PARK, 1.3)
			end
		end
	end
end

local function lamp(x: number, side: number)
	local z = side * (CURB + 0.5)
	deco(
		"LampPost",
		Vector3.new(0.35, 11, 0.35),
		CFrame.new(x, GROUND + 5.5, z),
		CHARCOAL,
		Enum.Material.Metal
	)
	deco(
		"LampArm",
		Vector3.new(0.25, 0.25, 2.4),
		CFrame.new(x, GROUND + 10.9, z - side * 1.1),
		CHARCOAL,
		Enum.Material.Metal
	)
	local head = deco(
		"LampHead",
		Vector3.new(0.9, 0.3, 1.3),
		CFrame.new(x, GROUND + 10.7, z - side * 2),
		LIT,
		Enum.Material.Neon
	)
	head.CastShadow = false
end

-- Stations ------------------------------------------------------------------------

-- A small station in the gap beside a plot. Clients start behind the dark doorway, where nobody sees
-- them, and come out of it (config/plot visitors).
local function station(at: CFrame)
	local inside = plotConfig.visitors.approaches[1][1][2]
	local width, front, back, height = 13, 7, inside + 4, 10.5
	local middle = (front + back) / 2
	local brick, smooth = Enum.Material.Brick, Enum.Material.SmoothPlastic
	local wall = hex("#A55642")
	local function box(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		color: Color3,
		m: Enum.Material
	): Part
		return part(name, Vector3.new(w, h, d), at * CFrame.new(x, y, z), color, m)
	end
	local g = GROUND
	box("StationFloor", width + 2, g, back + 1, 0, g / 2, (back + 1) / 2, STONE, Enum.Material.Pavement)
	box("StationBack", width, height, 0.6, 0, g + height / 2, back, wall, brick)
	for _, s in { -1, 1 } do
		box(
			"StationSide",
			0.6,
			height,
			back - front,
			s * (width / 2 - 0.3),
			g + height / 2,
			middle,
			wall,
			brick
		)
		box(
			"StationFront",
			(width - 6) / 2,
			height,
			0.6,
			s * (width + 6) / 4,
			g + height / 2,
			front,
			wall,
			brick
		)
		local pillar = box(
			"StationPillar",
			0.7,
			height + 0.4,
			0.7,
			s * 3.35,
			g + height / 2,
			front - 0.35,
			CHALK,
			smooth
		)
		pillar.CanCollide = false
	end
	box("StationLintel", 6, height - 7.4, 0.6, 0, g + 7.4 + (height - 7.4) / 2, front, wall, brick)
	box(
		"StationRoof",
		width + 2,
		0.7,
		back - front + 3,
		0,
		g + height + 0.35,
		middle - 0.6,
		ROOF,
		Enum.Material.Slate
	)
	-- The dark behind the door. Clients walk through it; players do not.
	local dark = box("StationDark", 6, 7.4, 0.3, 0, g + 3.7, front + 1.6, hex("#141316"), smooth)
	dark.CastShadow = false
	local sign =
		deco("StationSign", Vector3.new(8, 1.7, 0.3), at * CFrame.new(0, g + 8.9, front - 0.55), TEAL, smooth)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(0.9, 0.8)
	text.Position = UDim2.fromScale(0.05, 0.1)
	text.BackgroundTransparency = 1
	text.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
	text.TextScaled = true
	text.TextColor3 = CHALK
	text.Text = "CITY STATION"
	text.Parent = gui
	gui.Parent = sign
	local glow = deco(
		"StationLight",
		Vector3.new(5, 0.2, 0.5),
		at * CFrame.new(0, g + 7.2, front - 0.2),
		LIT,
		Enum.Material.Neon
	)
	glow.CastShadow = false
end

local function buildStations()
	local seen: { [string]: boolean } = {}
	for index = 0, plotConfig.plotsPerServer - 1 do
		local special = plotConfig.visitors.besideStore[index]
		for side, way in plotConfig.visitors.approaches do
			if not (special and special.side == side) then
				local at = PlotBuilder.plotFrame(index) * CFrame.new(W - way[1][1], 0, 0)
				local key = string.format("%d %d", math.round(at.X), math.round(at.Z))
				if not seen[key] then
					seen[key] = true
					station(at)
				end
			end
		end
	end
	-- The one behind the Music Store, with its door to the gap beside the lot.
	local special = plotConfig.visitors.besideStore[3]
	local inside, corner = special.way[1], special.way[2]
	local frame = PlotBuilder.plotFrame(3)
	local depth = plotConfig.visitors.approaches[1][1][2]
	local from = frame * Vector3.new(W - inside[1], 0, inside[2])
	local out = frame:VectorToWorldSpace(Vector3.new(-(corner[1] - inside[1]), 0, 0)).Unit
	station(CFrame.lookAlong(from + out * depth, out))
end

-- Open ground -----------------------------------------------------------------------

-- Gardens in the gaps between the plots, behind the stations (nothing else lies under them), and the corners of
-- the town. Free plots bring their own park (PlotBuilder).
local function buildGardens()
	local behind = plotConfig.visitors.approaches[1][1][2] + 5.5 -- a station is this deep
	local n = 0
	for _, side in { -1, 1 } do
		for _, gap in { 0, 1, 2 } do
			-- The left edge as seen from the street.
			local x = -HALF_ROW + (gap + 1) * W + gap * GAP
			local at = if side > 0
				then CFrame.new(x + GAP, GROUND, STREET_HALF)
				else CFrame.new(x, GROUND, -STREET_HALF) * CFrame.Angles(0, math.pi, 0)
			n += 1
			Park.garden(at, GAP, behind, DEPTH, n, folder)
		end
	end
	local function corner(x0: number, x1: number, z: number, kind: string)
		local at = if z > 0 then CFrame.new(x1, 0, z) else CFrame.new(x0, 0, z) * CFrame.Angles(0, math.pi, 0)
		Park.corner(at, kind, folder)
	end
	corner(HALF_ROW + 17, STREET_END - 3, STREET_HALF + 3, "bus")
	corner(HALF_ROW + 17, STREET_END - 3, -STREET_HALF - 3, "camp")
	corner(WEST + 10, WEST + 54, 34, "tower")
	corner(WEST + 10, WEST + 54, -54, "yard")
end

-- Everything together ------------------------------------------------------------------

local function plant()
	for _, side in { -1, 1 } do
		-- A hedge and two loose rows of trees behind the plots.
		for x = -HALF_ROW - 40, HALF_ROW + 40, 11 do
			bush(x + random:NextNumber(-1, 1), 0, side * (BACK + 5), 1.7)
		end
		for x = -HALF_ROW - 45, HALF_ROW + 45, 26 do
			anyTree(
				x + random:NextNumber(-6, 6),
				0,
				side * (BACK + random:NextNumber(13, 20)),
				random:NextNumber(1.1, 1.6)
			)
			if random:NextNumber() < 0.7 then
				anyTree(
					x + random:NextNumber(-8, 8),
					0,
					side * (BACK + random:NextNumber(30, 44)),
					random:NextNumber(1.2, 1.9)
				)
			end
		end
		-- On the hills.
		for _ = 1, 20 do
			local x = random:NextNumber(-STREET_END - 120, STREET_END + 120)
			local z = side * (BACK + random:NextNumber(100, 180))
			anyTree(x, heightAt(x, z) - 0.6, z, random:NextNumber(1.6, 2.6))
		end
		-- Past the tunnel at the end of the street.
		for z = 26, BACK, 17 do
			anyTree(STREET_END + 16 + random:NextNumber(-4, 4), 0, side * z, random:NextNumber(1.2, 1.8))
		end
		for col = 0, 2 do
			local middle = PlotBuilder.plotFrame(col).Position.X + W / 2
			for _, way in { -1, 1 } do
				for _, dx in STREET_TREES do
					round(middle + way * dx, GROUND, side * (CURB + 0.6), 0.95)
				end
				for _, dx in STREET_LAMPS do
					lamp(middle + way * dx, side)
				end
			end
		end
	end
end

local function buildSky()
	local function ensure(class: string, parent: Instance): any
		local found = parent:FindFirstChildOfClass(class)
		if found then
			return found
		end
		local new = Instance.new(class :: any)
		new.Parent = parent
		return new
	end
	Lighting.ClockTime = 15.2
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2.6
	Lighting.OutdoorAmbient = hex("#8C8A96")
	Lighting.Ambient = hex("#6E6A74")
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.5
	local air = ensure("Atmosphere", Lighting)
	air.Density = 0.28
	air.Offset = 0.1
	air.Color = hex("#C9D6E2")
	air.Decay = hex("#A9B7C6")
	air.Haze = 1.2
	air.Glare = 0.2
	local color = ensure("ColorCorrectionEffect", Lighting)
	color.Saturation = 0.12
	color.Contrast = 0.05
	local clouds = ensure("Clouds", Workspace.Terrain)
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Color = CHALK
end

function Scenery.build(parent: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Town"
	-- The place's plain baseplate makes room for the grass.
	local plate = Workspace:FindFirstChild("Baseplate")
	if plate and plate:IsA("BasePart") then
		plate.Transparency = 1
	end
	buildGround()
	buildStreet()
	buildPark()
	EncoreHall.build(folder)
	buildStations()
	buildGardens()
	Fence.build(WEST, STREET_END, EDGE, folder)
	Landmarks.build(-HALF_ROW - 24, HALF_ROW + 24, BACK + 68, folder)
	plant()
	buildSky()
	folder.Parent = parent
end

return Scenery
