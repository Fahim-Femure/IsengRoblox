--!strict
-- The town around the plots (D36): lawns and hills, trees, a street with sidewalks and lamps, landmarks in the distance
-- (Landmarks), and the stations clients come out of. Built once per server from plain parts, so it needs no imported
-- models. Its style is that of the page "Gaya Peta" in Figma (D58): flat colours, no terrain, and a street made of studio
-- gear (lib/Props, lib/Turf, lib/Trees). Only looks: nothing here is in anybody's way.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local storeConfig = require(Shared:WaitForChild("config"):WaitForChild("store") :: ModuleScript) :: any
local town = require(Shared:WaitForChild("config"):WaitForChild("town") :: ModuleScript) :: any

local ChartBoard = require(script.Parent:WaitForChild("ChartBoard") :: ModuleScript) :: any
local EncoreHall = require(script.Parent:WaitForChild("EncoreHall") :: ModuleScript) :: any
local Fence = require(script.Parent:WaitForChild("Fence") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any
local Landmarks = require(script.Parent:WaitForChild("Landmarks") :: ModuleScript) :: any
local Park = require(script.Parent:WaitForChild("Park") :: ModuleScript) :: any
local PlotBuilder = require(script.Parent:WaitForChild("PlotBuilder") :: ModuleScript) :: any
local Props = require(script.Parent:WaitForChild("Props") :: ModuleScript) :: any
local TradingPost = require(script.Parent:WaitForChild("TradingPost") :: ModuleScript) :: any
local Trees = require(script.Parent:WaitForChild("Trees") :: ModuleScript) :: any
local Turf = require(script.Parent:WaitForChild("Turf") :: ModuleScript) :: any

local hex = Color3.fromHex
local ROOF, LIT = hex("#45434A"), hex("#FFE3B0")
local C = Props.colors
local CHALK, TEAL = C.chalk, C.teal
local FLAT = Enum.Material.SmoothPlastic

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
local KERB = 0.7 -- how wide the kerb is
local GATES: { number } = {} -- x of the middle of the plots, where the crossings are
for col = 0, 2 do
	table.insert(GATES, PlotBuilder.plotFrame(col).Position.X + W / 2)
end

local function toGate(x: number): number
	local best = math.huge
	for _, gate in GATES do
		best = math.min(best, math.abs(x - gate))
	end
	return best
end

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

-- Pieces of lib/Kit called `name`, standing at height `y` in the world. A kit's x runs against the world's.
local function kitAt(name: string, y: number): any
	return Kit.at(CFrame.new(0, y, 0), folder, name)
end

local function anyTree(x: number, y: number, z: number, scale: number)
	if kept(x, z) then
		return
	end
	Trees.any(Vector3.new(x, y, z), scale, random, folder)
end

-- Ground ------------------------------------------------------------------------

-- Hills around the town, higher further away. Returns the height at a point, for the trees on them.
local hills: { { x: number, z: number, r: number, top: number } } = {}

local function heightAt(x: number, z: number): number
	local best = 0
	for _, h in hills do
		best = math.max(best, Props.hillHeight(math.sqrt((x - h.x) ^ 2 + (z - h.z) ^ 2), h.r, h.top))
	end
	return best
end

local function buildGround()
	-- What lies outside the fence is few large pieces that everybody sees all the time: it does not stream.
	local horizon = Instance.new("Model")
	horizon.Name = "Horizon"
	horizon.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local wide, far = STREET_END + 220, BACK + 230
	local depth, half = storeConfig.size[2], storeConfig.size[1] / 2
	local behind, beside = Store.FRONT - depth, half + 4 -- the store's lot reaches this far
	for _, side in { -1, 1 } do
		-- From `a` to `b` studs off the middle of the street.
		local function lay(x0: number, x1: number, a: number, b: number, top: number)
			Turf.lay(folder, x0, x1, math.min(side * a, side * b), math.max(side * a, side * b), top)
		end
		local function layFar(x0: number, x1: number, a: number, b: number)
			local z0, z1 = math.min(side * a, side * b), math.max(side * a, side * b)
			Turf.lay(horizon, x0, x1, z0, z1, 0, town.farStripe)
		end
		lay(-HALF_ROW, HALF_ROW, STREET_HALF, BACK, GROUND) -- under the plots and the gaps between them
		lay(HALF_ROW, STREET_END, STREET_HALF, BACK, 0)
		lay(behind, -HALF_ROW, if side > 0 then beside else beside + 16, BACK, 0)
		lay(WEST - 12, behind, 0, BACK, 0)
		layFar(-wide, wide, BACK, far)
		layFar(-wide, WEST - 12, 0, BACK)
		layFar(STREET_END, wide, 0, BACK)
	end
	-- Beside the store: the way to the station behind it, and grass on either side.
	part(
		"StoreSide",
		Vector3.new(storeConfig.gap, GROUND, 2 * beside + 16),
		CFrame.new(Store.FRONT + storeConfig.gap / 2, GROUND / 2, -8),
		C.linen,
		FLAT
	)
	Turf.lay(folder, behind, Store.FRONT, -beside - 16, -half, GROUND)
	Turf.lay(folder, behind, Store.FRONT, half, beside, GROUND)

	local k = Kit.at(CFrame.new(), horizon, "Hill")
	local function hill(x: number, z: number, r: number, top: number)
		table.insert(hills, { x = x, z = z, r = r, top = top })
		Props.hill(k, -x, z, r, top)
	end
	hill(STREET_END + 53, 0, 47, 30) -- the street goes into this one (Fence)
	for _, side in { -1, 1 } do
		for x = -wide + 60, wide - 60, 120 do
			local top = random:NextNumber(16, 34)
			hill(x + random:NextNumber(-20, 20), side * (BACK + random:NextNumber(150, 185)), top * 2.4, top)
		end
		for z = -110, 110, 110 do
			local top = random:NextNumber(16, 30)
			hill(side * (STREET_END + random:NextNumber(110, 140)), z, top * 2.3, top)
		end
	end
	horizon.Parent = folder
end

-- A kerb along x that ends at `z`, with an amber line towards the lane that lies `lane` (1 or -1) of it. Where a crossing
-- meets it, it is amber all over.
local function kerb(z: number, lane: number, x0: number, x1: number)
	local function piece(a: number, b: number, color: Color3)
		part(
			"Curb",
			Vector3.new(b - a, GROUND + 0.06, KERB),
			CFrame.new((a + b) / 2, (GROUND + 0.06) / 2, z - lane * KERB / 2),
			color,
			FLAT
		).CastShadow =
			false
	end
	local reach = town.crossing / 2 + 0.6
	local from = x0
	for _, gate in GATES do
		piece(from, gate - reach, C.cream)
		piece(gate - reach, gate + reach, C.amber)
		from = gate + reach
	end
	piece(from, x1, C.cream)
	deco(
		"CurbLine",
		Vector3.new(x1 - x0, 0.32, 0.16),
		CFrame.new((x0 + x1) / 2, 0.16, z + lane * 0.08),
		C.amber,
		FLAT
	).CastShadow =
		false
end

local function buildStreet()
	local start = -HALF_ROW -- before that lies the store's forecourt
	local length, middle = STREET_END - start, (STREET_END + start) / 2
	part("Street", Vector3.new(length, 0.2, CURB * 2), CFrame.new(middle, 0.1, 0), C.graphite, FLAT)
	part(
		"Curb",
		Vector3.new(KERB, GROUND + 0.06, CURB * 2),
		CFrame.new(start, (GROUND + 0.06) / 2, 0),
		C.cream,
		FLAT
	)
	local lane = (PARK + CURB) / 2
	local tiles = kitAt("Tile", GROUND)
	for _, side in { -1, 1 } do
		-- As high as the plots' own land, so nobody trips.
		part(
			"Sidewalk",
			Vector3.new(length, GROUND, SIDEWALK),
			CFrame.new(middle, GROUND / 2, side * (STREET_HALF - SIDEWALK / 2)),
			C.linen,
			FLAT
		)
		kerb(side * CURB, -side, start, STREET_END)
		local wide = SIDEWALK - KERB
		local walk = side * (STREET_HALF - wide / 2) -- the middle of what people walk on
		for x = start + town.seam, STREET_END - 1, town.seam do
			deco("Seam", Vector3.new(0.14, 0.03, wide), CFrame.new(x, GROUND + 0.015, walk), C.seam, FLAT).CastShadow =
				false
		end
		-- One special tile in a while, in the middle of a slab and not under a lamp.
		local function taken(x: number): boolean
			for _, gate in GATES do
				for _, dx in STREET_LAMPS do
					if math.abs(math.abs(x - gate) - dx) < 3 then
						return true
					end
				end
			end
			return toGate(x) < 8.5
		end
		local kind = if side > 0 then 1 else 2
		for x = start + 2.5 * town.seam, STREET_END - town.seam, town.tile do
			local at = x
			while taken(at) do
				at += town.seam
			end
			Props.tile(tiles, -at, walk, kind)
			kind = kind % Props.TILES + 1
		end
	end

	-- The park between the lanes: from the store's forecourt to the square before the tunnel.
	local west, east = STREET_START + 30, STREET_END - 44
	local long, centre = east - west, (east + west) / 2
	Turf.lay(folder, west, east, -PARK, PARK, GROUND)
	part(
		"ParkWay",
		Vector3.new(long, GROUND + 0.04, 9),
		CFrame.new(centre, (GROUND + 0.04) / 2, 0),
		C.linen,
		FLAT
	)
	for _, side in { -1, 1 } do
		kerb(side * PARK, side, west, east)
	end
	for _, x in { west, east } do
		part(
			"Curb",
			Vector3.new(KERB, GROUND + 0.06, PARK * 2),
			CFrame.new(x, (GROUND + 0.06) / 2, 0),
			C.cream,
			FLAT
		)
	end

	-- Level meters down both lanes, each the way its lane goes, and a crossing at every gate, over both lanes and
	-- through the park. In the middle that is where the Encore Hall stands.
	local marks, keys = kitAt("LevelMark", 0.2), kitAt("Crossing", 0.2)
	for _, side in { -1, 1 } do
		for x = start + town.mark / 2, STREET_END - 8, town.mark do
			if toGate(x) > town.crossing / 2 + 4.5 then
				Props.mark(marks, -x, side * lane, -side)
			end
		end
		for _, gate in GATES do
			Props.crossing(keys, -gate, side * lane, CURB - PARK - 0.36)
		end
	end
	for col, gate in GATES do
		if col ~= 2 then
			part(
				"ParkWay",
				Vector3.new(town.crossing + 1.2, GROUND + 0.05, PARK * 2 - 2 * KERB),
				CFrame.new(gate, (GROUND + 0.05) / 2, 0),
				C.linen,
				FLAT
			)
		end
	end
end

-- Trees, benches, hedges and pots along the way through the park; the Encore Hall has the middle to itself, and the
-- Trading Post its place beside it.
local function buildPark()
	local west, east = STREET_START + 30, STREET_END - 44
	local clearOf = plotConfig.street.hall + 12
	local benches, hedges, pots = kitAt("Bench", GROUND), kitAt("Hedge", GROUND), kitAt("Pot", GROUND)
	local function free(x0: number, x1: number): boolean
		for _, place in { plotConfig.street.post, plotConfig.street.charts } do
			if x1 >= place.x - place.half - 3 and x0 <= place.x + place.half + 3 then
				return false
			end
		end
		return true
	end
	local n = 0
	for x = west + 14, east - 14, 38 do
		n += 1
		if math.abs(x) > clearOf and toGate(x) > 14 then
			if free(x - 9, x + 9) then
				for _, side in { -1, 1 } do
					anyTree(x + side * 5, GROUND, side * (PARK - 5), 0.95)
					Props.bench(benches, -x, side * 6.2, 0)
				end
			end
			if n % 2 == 0 and free(x + 9, x + 21) then
				Props.hedge(hedges, -x - 21, -x - 9, PARK - 3.5, 1.5, 0.62)
			end
			if n % 2 == 0 and free(x - 17, x - 13) then
				Props.pot(pots, -x + 15, 0, 3.5 - PARK, 1.2, if n % 4 == 0 then C.tomato else C.teal)
			end
		end
	end
end

local function lamp(x: number, side: number)
	Props.lamp(kitAt("Lamp", GROUND), -x, side * (CURB + 0.7), -side)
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
	-- A little over the lawn it lies on.
	box("StationFloor", width + 2, g + 0.04, back + 1, 0, (g + 0.04) / 2, (back + 1) / 2, C.linen, smooth)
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
		Props.hedge(kitAt("Hedge", 0), -HALF_ROW - 40, HALF_ROW + 40, side * (BACK + 5), town.hedge, 1.3)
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
			anyTree(x, heightAt(x, z), z, random:NextNumber(1.6, 2.6))
		end
		-- Past the tunnel at the end of the street.
		for z = 26, BACK, 17 do
			anyTree(STREET_END + 16 + random:NextNumber(-4, 4), 0, side * z, random:NextNumber(1.2, 1.8))
		end
		for col = 0, 2 do
			local middle = PlotBuilder.plotFrame(col).Position.X + W / 2
			for _, way in { -1, 1 } do
				for _, dx in STREET_TREES do
					anyTree(middle + way * dx, GROUND, side * (CURB + 0.6), 0.95)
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
	Lighting.Ambient = hex("#8A868F") -- the first city (config/cities)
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
	-- The one of Studio's own template puts a wide white haze round every bright wall. A hint of it is enough.
	local bloom = ensure("BloomEffect", Lighting)
	bloom.Intensity = 0.2
	bloom.Size = 12
	local clouds = ensure("Clouds", Workspace.Terrain)
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Color = CHALK
end

function Scenery.build(parent: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Town"
	-- The place's plain baseplate makes room for the lawns.
	local plate = Workspace:FindFirstChild("Baseplate")
	if plate and plate:IsA("BasePart") then
		plate.Transparency = 1
		for _, inst in plate:GetChildren() do
			if inst:IsA("Texture") then
				inst.Transparency = 1 -- its grid lay over the lawns
			end
		end
	end
	buildGround()
	buildStreet()
	buildPark()
	EncoreHall.build(folder)
	TradingPost.build(folder)
	ChartBoard.build(folder)
	buildStations()
	buildGardens()
	Fence.build(WEST, STREET_END, EDGE, folder)
	Landmarks.build(-HALF_ROW - 24, HALF_ROW + 24, BACK + 68, folder)
	plant()
	buildSky()
	folder.Parent = parent
end

return Scenery
