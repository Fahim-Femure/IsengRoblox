--!strict
-- Builds one player's plot from config (MAP.md §7, D24-D25, D27 K6, D35): land per stage, front yard,
-- lobby from stage 2, unlocked studios with the gear in them, and the empty lot of the next studio. Also
-- the empty plots nobody has claimed.
-- Blocks carry collision, taps and reach; the imported models are laid over them (D31). Without
-- the Assets folder the blocks stay visible as a greybox.
--
-- Plot frame: origin at the street edge, +Z away from the street. Models face the street (-Z); placed
-- gear faces the way its owner turned it (D36), with its ports in front.
-- Attributes for the client: ports carry StudioId/DeviceId/PortId, placed items StudioId/ItemId; the
-- plot folder carries OwnerUserId and Stage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local portStyles = require(config:WaitForChild("portStyles") :: ModuleScript) :: any
local plotConfig = require(config:WaitForChild("plot") :: ModuleScript) :: any
local economy = require(config:WaitForChild("economy") :: ModuleScript) :: any
local visuals = require(config:WaitForChild("deviceVisuals") :: ModuleScript) :: any
local studioFolder = Shared:WaitForChild("studio")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local City = require(Shared:WaitForChild("city"):WaitForChild("City") :: ModuleScript) :: any
local Collection =
	require(Shared:WaitForChild("collection"):WaitForChild("Collection") :: ModuleScript) :: any
local Inventory = require(studioFolder:WaitForChild("Inventory") :: ModuleScript) :: any
local Layout = require(studioFolder:WaitForChild("Layout") :: ModuleScript) :: any
local Robux = require(Shared:WaitForChild("robux"):WaitForChild("Robux") :: ModuleScript) :: any
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local Style = require(Shared:WaitForChild("clients"):WaitForChild("Style") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local AssetLibrary = require(script.Parent:WaitForChild("AssetLibrary") :: ModuleScript) :: any
local GradeTag = require(script.Parent:WaitForChild("GradeTag") :: ModuleScript) :: any
local Trees = require(script.Parent:WaitForChild("Trees") :: ModuleScript) :: any
local VipTag = require(script.Parent:WaitForChild("VipTag") :: ModuleScript) :: any

local PORT_SIZE = Layout.PORT_SIZE
local WALL_HEIGHT = 9
local LOW_WALL = 3
local DOOR_WIDTH = Layout.DOOR_WIDTH
local WALL_THICK = Layout.WALL
local STREET_HALF = 12 -- street is 24 wide, centred on world z = 0
local GROUND = 0.4 -- top of the plot's land
local SOCKET_PLATE = Color3.fromHex("#8B868F") -- behind the sockets: neither the black nor the yellow ones vanish on it
local FLOOR_TOP = 0.65 -- top of a studio floor

local CREAM = Color3.fromRGB(0xFA, 0xF6, 0xEF)

local PlotBuilder = {}
PlotBuilder.GROUND = GROUND
PlotBuilder.FLOOR_TOP = FLOOR_TOP
PlotBuilder.LOBBY_TOP = GROUND + 0.25

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function label(
	adornee: BasePart,
	text: string,
	offsetY: number,
	scale: number,
	maxDistance: number
): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(4 * scale, 1 * scale)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = CREAM
	t.TextStrokeTransparency = 0.4
	t.Text = text
	t.Parent = gui
	gui.Parent = adornee
	return gui
end

-- Box spanning local [x0, x1] x [y0, y1] x [z0, z1] in the given frame.
local function boxIn(
	frame: CFrame,
	name: string,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	color: Color3,
	parent: Instance
): Part
	local size = Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
	local center = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	return part(name, size, frame * CFrame.new(center), color, parent)
end

-- One port marker: colour + shape per connector (ART.md §4).
local function makePort(port: any, cf: CFrame, parent: Instance): BasePart
	local style = portStyles.styles[port.connector]
	local color = if style then rgb(style.color) else Color3.new(1, 1, 1)
	local shape = if style then style.shape else "block"
	local p: BasePart
	local size = Vector3.new(PORT_SIZE, PORT_SIZE, PORT_SIZE)
	if shape == "wedge" then
		local w = Instance.new("WedgePart")
		w.Size = size
		w.CFrame = cf * CFrame.Angles(0, math.rad(90), 0)
		p = w
	else
		local b = Instance.new("Part")
		b.Size = size
		b.CFrame = cf
		if shape == "ball" then
			b.Shape = Enum.PartType.Ball
		elseif shape == "cylinder" then
			b.Shape = Enum.PartType.Cylinder
			b.Size = Vector3.new(PORT_SIZE * 1.2, PORT_SIZE * 0.8, PORT_SIZE * 0.8)
		elseif shape == "diamond" then
			b.CFrame = cf * CFrame.Angles(0, 0, math.rad(45))
		end
		p = b
	end
	p.Name = "Port_" .. port.id
	p.Anchored = true
	p.CanCollide = false
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	local attachment = Instance.new("Attachment")
	attachment.Name = "CableAttachment"
	attachment.Parent = p
	local styleLabel = if style then style.label else port.connector
	local portLabel = label(p, port.label .. " (" .. styleLabel .. ")", 1.1, 0.7, 40)
	portLabel.Name = "PortLabel"
	portLabel.Enabled = false -- shown by the client only while highlighted
	p.Parent = parent
	return p
end

function PlotBuilder.portKey(studioId: string, deviceId: string, portId: string): string
	return studioId .. "/" .. deviceId .. "/" .. portId
end

-- Plot coordinates --------------------------------------------------------------
-- Config x runs left to right as seen from the street. A plot frame looks away from the street
-- (+Z), so its own X runs the other way: every plot x is flipped here, once.
local PLOT_W = plotConfig.size[1]

local function plotBox(
	frame: CFrame,
	name: string,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	color: Color3,
	parent: Instance
): Part
	return boxIn(frame, name, PLOT_W - x1, y0, z0, PLOT_W - x0, y1, z1, color, parent)
end

local function plotPoint(frame: CFrame, x: number, y: number, z: number): CFrame
	return frame * CFrame.new(PLOT_W - x, y, z)
end

-- Turns a block into a pure collider once a model stands in its place.
local function hide(p: BasePart, tappable: boolean?)
	p.Transparency = 1
	p.CastShadow = false
	p.CanQuery = tappable == true
end

local function hideIf(model: Model?, blocks: { BasePart })
	if model then
		for _, p in blocks do
			hide(p)
		end
	end
end

local hex = Color3.fromHex
local CHALK, SAND, CONCRETE = hex("#FAF6EF"), hex("#D8C09C"), hex("#9A948C")
local GLASS = hex("#A9D3DC")
local LAWN, CREAM_WALL = hex("#6F9A4F"), hex("#F3E7D1")
local GLOW, TOMATO = hex("#4FE3E0"), hex("#DE5A3E")
local WALNUT, OAK, CHARCOAL = hex("#6F4429"), hex("#B9844F"), hex("#2B2A2E")

-- World frame of plot `index` (0-based): 3 plots north of the street facing south, 3 south facing north.
function PlotBuilder.plotFrame(index: number): CFrame
	local w, gap = plotConfig.size[1], plotConfig.plotGap
	local col = index % 3
	local rowWidth = 3 * w + 2 * gap
	local x0 = col * (w + gap) - rowWidth / 2
	if index < 3 then
		return CFrame.new(x0, 0, STREET_HALF)
	end
	return CFrame.new(x0 + w, 0, -STREET_HALF) * CFrame.Angles(0, math.pi, 0)
end

-- Players start on the street, not on the place's own spawn plate. Once per server.
function PlotBuilder.hideSpawnPlate()
	-- New players arrive on the street: keep the place's spawn point, but not its big plate.
	for _, inst in Workspace:GetDescendants() do
		if inst:IsA("SpawnLocation") then
			inst.Transparency = 1
			inst.CanCollide = false
			for _, face in inst:GetChildren() do
				if face:IsA("Decal") then
					face.Transparency = 1
				end
			end
		end
	end
end

local function ownedStage(data: any, ctx: any): number
	local stage = 1
	for studioId, s in data.studios do
		local def = ctx.studios[studioId]
		if s.unlocked and def and def.stage > stage then
			stage = def.stage
		end
	end
	return stage
end

-- Land, lobby and front yard ----------------------------------------------------

local function disc(
	frame: CFrame,
	x: number,
	y: number,
	z: number,
	radius: number,
	color: Color3,
	parent: Instance
)
	local p = part(
		"SpawnRing",
		Vector3.new(0.1, radius * 2, radius * 2),
		plotPoint(frame, x, y, z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		parent
	)
	p.Shape = Enum.PartType.Cylinder
	p.CanCollide = false
end

local function boardText(board: BasePart, value: string, tint: Color3?): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "BoardText"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(0.94, 0.9)
	text.Position = UDim2.fromScale(0.03, 0.05)
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = tint or CHARCOAL
	text.Text = value
	text.Parent = gui
	gui.Parent = board
	return gui
end

-- The board about moving to another city (CityController), on the back wall of the lobby. Whoever moved here
-- has it before there is a lobby: that is where the bonuses are.
local function buildCityBoard(frame: CFrame, city: any, inLobby: boolean, folder: Folder)
	local b = plotConfig.cityBoard
	local g = GROUND
	if not inLobby then
		for _, x in { b.x[1], b.x[2] - 0.4 } do
			plotBox(frame, "CityBoardPost", x, g, b.z - 0.1, x + 0.4, g + b.y[2], b.z + 0.3, WALNUT, folder)
		end
	end
	plotBox(
		frame,
		"CityBoardFrame",
		b.x[1] - 0.2,
		g + b.y[1] - 0.2,
		b.z - 0.15,
		b.x[2] + 0.2,
		g + b.y[2] + 0.2,
		b.z,
		WALNUT,
		folder
	)
	local face = plotBox(
		frame,
		"CityBoard",
		b.x[1],
		g + b.y[1],
		b.z - 0.3,
		b.x[2],
		g + b.y[2],
		b.z - 0.15,
		hex(city.accent),
		folder
	)
	boardText(face, "NEXT\nCITY")
end

-- Built from blocks: the imported lobby has the old corner shop in the same mesh (D37).
local function buildLobby(frame: CFrame, accent: Color3, trim: Color3, folder: Folder)
	local g = GROUND
	local wall = CREAM_WALL
	plotBox(frame, "LobbyFloor", 132, g, 44, 160, g + 0.25, 64, CHALK, folder)
	plotBox(frame, "LobbyRug", 137, g + 0.25, 47, 155, g + 0.3, 55, accent, folder).CanCollide = false
	local back = plotBox(frame, "LobbyBack", 132, g, 63.4, 160, g + 9, 64, wall, folder)
	plotBox(frame, "LobbyLeft", 132, g, 44, 132.6, g + 9, 63.4, wall, folder)
	plotBox(frame, "LobbyRight", 159.4, g, 44, 160, g + 9, 63.4, wall, folder)
	for _, x in { { 132.6, 140 }, { 152, 159.4 } } do
		plotBox(frame, "LobbyLow", x[1], g, 44, x[2], g + 3, 44.6, wall, folder)
		plotBox(frame, "LobbySill", x[1], g + 3, 43.9, x[2], g + 3.25, 44.7, accent, folder)
	end
	plotBox(frame, "LobbyTrim", 132, g + 9, 63.2, 160, g + 9.4, 64.1, trim, folder)
	plotBox(frame, "LobbyTrim", 131.9, g + 9, 44, 132.8, g + 9.4, 63.2, trim, folder)
	plotBox(frame, "LobbyTrim", 159.2, g + 9, 44, 160.1, g + 9.4, 63.2, trim, folder)
	plotBox(frame, "Reception", 138, g, 57, 154, g + 2.9, 59, OAK, folder)
	plotBox(frame, "ReceptionTop", 137.6, g + 2.9, 56.7, 154.4, g + 3.2, 59.3, WALNUT, folder)
	boardText(plotBox(frame, "LobbyBoard", 139, g + 4.6, 63.1, 153, g + 7.8, 63.4, accent, folder), "STAFF")
	for _, x in { 134.4, 157.6 } do
		plotBox(frame, "LobbyPlanter", x - 1.2, g, 60.4, x + 1.2, g + 1.6, 62.8, WALNUT, folder)
		Trees.bush(plotPoint(frame, x, g + 1.7, 61.6).Position, 0.7, Random.new(3), folder)
	end
	label(back, "Lobby", 6, 1.2, 120)
end

-- Text on the street side of a board.
local function buildFrontYard(frame: CFrame, ownerName: string, city: any, vip: boolean, folder: Folder)
	local g = GROUND
	for _, path in plotConfig.paths do
		plotBox(frame, "Path", path[1], g, 0, path[2], g + 0.12, 20, CHALK, folder)
	end
	for _, pylon in plotConfig.pylons do
		local a, b = pylon[1], pylon[2]
		plotBox(frame, "GatePylon", a, g, 16, b, g + 12, 19, WALNUT, folder)
		local sign = plotBox(frame, "GateSign", a - 1.5, g + 12, 15.6, b + 1.5, g + 16, 19.4, OAK, folder)
		if vip then
			sign.Color = VipTag.GOLD
			plotBox(frame, "GateBase", a - 0.3, g, 15.7, b + 0.3, g + 1.2, 19.3, VipTag.GOLD, folder)
			plotBox(
				frame,
				"GateBand",
				a - 0.15,
				g + 10.9,
				15.85,
				b + 0.15,
				g + 11.5,
				19.15,
				VipTag.GOLD,
				folder
			)
		end
		local face =
			plotBox(frame, "GateSignFace", a - 1, g + 12.5, 15.4, b + 1, g + 15.5, 15.6, CHALK, folder)
		boardText(face, ownerName .. "\n" .. string.upper(city.name))
	end
	local random = Random.new(7)
	for _, x in plotConfig.planters.x do
		local pz = plotConfig.planters.z
		plotBox(frame, "Planter", x - 1.6, g, pz - 1.6, x + 1.6, g + 1.4, pz + 1.6, OAK, folder)
		Trees.round(plotPoint(frame, x, g + 1.2, pz).Position, 0.72, random, folder)
	end
	local s = plotConfig.zones.spawn
	local sx, sz = s.position[1] + s.size[1] / 2, s.position[2] + s.size[2] / 2
	disc(frame, sx, g + 0.05, sz, 4, hex(city.accent), folder)
	if vip then
		disc(frame, sx, g + 0.02, sz, 4.5, VipTag.GOLD, folder)
	end
	disc(frame, sx, g + 0.1, sz, 3.4, CHALK, folder)
end

-- The waiting line for clients (D36), along the promenade: a sign, a strip on the ground and a rope
-- behind it.
local function buildQueue(frame: CFrame, accent: Color3, rope: Color3, extra: number, folder: Folder)
	local v = plotConfig.visitors
	local g = GROUND
	local places = economy.queue.maxSize + 1 + extra -- one for a special band
	local z, first, last = v.queue[1][2], v.queue[1][1], v.queue[places][1]
	local x0, x1 = first - 2.4, last + 2.4
	plotBox(frame, "QueueMat", x0, g, z - 1.6, x1, g + 0.06, z + 1.6, accent, folder).CanCollide = false
	for i = 1, places do
		local spot = v.queue[i]
		local mark =
			plotBox(frame, "QueueMark", spot[1] - 1, g, z - 1, spot[1] + 1, g + 0.1, z + 1, CHALK, folder)
		mark.CanCollide = false
	end
	local back = z + 2.1
	local posts = 4
	for i = 0, posts - 1 do
		local x = x0 + (x1 - x0) * i / (posts - 1)
		local post = plotBox(
			frame,
			"QueuePost",
			x - 0.12,
			g,
			back - 0.12,
			x + 0.12,
			g + 3,
			back + 0.12,
			CHARCOAL,
			folder
		)
		post.CanCollide = false
	end
	local line =
		plotBox(frame, "QueueRope", x0, g + 2.55, back - 0.07, x1, g + 2.7, back + 0.07, rope, folder)
	line.CanCollide = false
	local sx, sz = v.sign[1], v.sign[2]
	plotBox(frame, "QueueSignPost", sx - 0.15, g, sz - 0.15, sx + 0.15, g + 4.2, sz + 0.15, WALNUT, folder)
	local board =
		plotBox(frame, "QueueSign", sx - 1.9, g + 4.2, sz - 0.12, sx + 1.9, g + 6, sz + 0.12, CHALK, folder)
	boardText(board, "WAIT HERE")
end

local function buildSaleSign(frame: CFrame, parcel: any, studio: any, folder: Folder)
	local cx = parcel.x + parcel.width / 2
	local g = GROUND
	local board = plotBox(frame, "SaleSign", cx - 6, g + 4, 8.3, cx + 6, g + 7, 8.5, CHALK, folder)
	board.Transparency = 1
	board.CanCollide = false
	boardText(
		board,
		string.format("FOR SALE\n%s\n%s Cash", studio.displayName, Store.withCommas(studio.price))
			.. (
				if studio.minReputation > 0
					then string.format(" and %s reputation", Store.withCommas(studio.minReputation))
					else ""
			)
	)
end

-- What the next room will be, on its empty lot: its outline in light, and the pad where the owner
-- builds it (UpgradeController puts the price and the prompt on it).
local function buildNextRoom(frame: CFrame, studio: any, folder: Folder)
	local corner = plotConfig.studios[studio.id].position
	local x0, z0 = corner[1], corner[2]
	local x1, z1 = x0 + studio.size[1], z0 + studio.size[2]
	local y0, y1 = GROUND + 0.05, GROUND + WALL_HEIGHT
	local function edge(ax: number, ay: number, az: number, bx: number, by: number, bz: number)
		local t = 0.12
		local p = plotBox(frame, "RoomOutline", ax - t, ay - t, az - t, bx + t, by + t, bz + t, GLOW, folder)
		p.Material = Enum.Material.Neon
		p.Transparency = 0.35
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
	end
	for _, y in { y0 + 0.12, y1 } do
		edge(x0, y, z0, x1, y, z0)
		edge(x0, y, z1, x1, y, z1)
		edge(x0, y, z0, x0, y, z1)
		edge(x1, y, z0, x1, y, z1)
	end
	for _, x in { x0, x1 } do
		for _, z in { z0, z1 } do
			edge(x, y0, z, x, y1, z)
		end
	end
	local pad = plotConfig.upgradePad
	local cx, cz = (x0 + x1) / 2, z0 - pad.front
	disc(frame, cx, GROUND + 0.1, cz, pad.radius, CHARCOAL, folder)
	disc(frame, cx, GROUND + 0.16, cz, pad.radius - 0.5, hex("#F2A33A"), folder)
	disc(frame, cx, GROUND + 0.22, cz, pad.radius - 1.1, CHARCOAL, folder)
	local anchor = plotBox(
		frame,
		"UpgradePad",
		cx - 1,
		GROUND + 0.3,
		cz - 1,
		cx + 1,
		GROUND + 0.4,
		cz + 1,
		CHALK,
		folder
	)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor:SetAttribute("StudioId", studio.id)
end

-- A few trees on land nobody uses, at these x, far enough from the street to leave the view open.
local function grove(frame: CFrame, xs: { number }, seed: number, folder: Folder)
	local random = Random.new(seed)
	for _, x in xs do
		local z = random:NextNumber(48, 76)
		local at = plotPoint(frame, x + random:NextNumber(-4, 4), GROUND, z).Position
		Trees.any(at, random:NextNumber(1, 1.4), random, folder)
		Trees.bush(plotPoint(frame, x + 9, GROUND, z - 9).Position, 1, random, folder)
	end
end

local function buildLand(
	frame: CFrame,
	stage: number,
	nextStudio: any?,
	ownerName: string,
	city: any,
	hasMoved: boolean,
	perks: { [string]: boolean },
	parent: Instance
)
	local folder = Instance.new("Folder")
	folder.Name = "Land"
	local accent, vip = hex(city.accent), perks.vip == true
	local depth = plotConfig.size[2]
	for index, parcel in plotConfig.parcels do
		local x0, x1 = parcel.x, parcel.x + parcel.width
		local owned = index <= stage
		local ground = plotBox(
			frame,
			if owned then "OwnedLand" else "ReservedLand",
			x0,
			0,
			0,
			x1,
			GROUND,
			depth,
			if owned then CONCRETE else LAWN,
			folder
		)
		if not owned and index > stage + 1 then
			ground.Material = Enum.Material.Grass
			grove(frame, { x0 + parcel.width * 0.3, x0 + parcel.width * 0.72 }, index, folder)
		end
		local suffix = if owned then "_Owned" elseif index == stage + 1 then "_ForSale" else nil
		if suffix then
			local at = plotPoint(frame, x0 + parcel.width / 2, GROUND, 0)
			hideIf(AssetLibrary.clone("SM_Parcel_" .. index .. suffix, at, nil, folder), { ground })
		end
	end
	if stage >= plotConfig.lobbyStage then
		buildLobby(frame, accent, if vip then VipTag.GOLD else accent, folder)
		buildCityBoard(frame, city, true, folder)
	else
		local lot = plotConfig.emptyLot
		local x, z = lot.position[1], lot.position[2]
		plotBox(
			frame,
			"EmptyLot",
			x,
			GROUND,
			z,
			x + lot.size[1],
			GROUND + 0.05,
			z + lot.size[2],
			SAND,
			folder
		)
		if hasMoved then
			buildCityBoard(frame, city, false, folder)
		end
	end
	buildFrontYard(frame, ownerName, city, vip, folder)
	buildQueue(frame, accent, if vip then VipTag.GOLD else TOMATO, Robux.places(perks), folder)
	if nextStudio then
		buildSaleSign(frame, plotConfig.parcels[stage + 1], nextStudio, folder)
		buildNextRoom(frame, nextStudio, folder)
	end
	folder.Parent = parent
end

-- A plot nobody owns yet: bare sand behind a low fence, with a sign (D35). The folder's attributes
-- tell the client's plot picker where it is; parts far away may not have streamed in.
function PlotBuilder.buildVacant(index: number, parent: Instance): Folder
	local frame = PlotBuilder.plotFrame(index)
	local w, depth = plotConfig.size[1], plotConfig.size[2]
	local g = GROUND
	local folder = Instance.new("Folder")
	folder.Name = "Vacant_" .. index
	folder:SetAttribute("Index", index)
	folder:SetAttribute("Center", frame * CFrame.new(w / 2, g, depth / 2))
	folder:SetAttribute("Size", Vector3.new(w, 0, depth))
	plotBox(frame, "VacantLand", 0, 0, 0, w, g, depth, LAWN, folder).Material = Enum.Material.Grass
	local middle = w / 2
	grove(frame, { 24, 62, 96, 164, 200, 238 }, 100 + index, folder)
	for _, span in { { 0, middle - 14 }, { middle + 14, w } } do
		plotBox(frame, "FenceRail", span[1], g + 1.5, 1, span[2], g + 1.8, 1.3, OAK, folder)
		for x = span[1], span[2], (span[2] - span[1]) / 12 do
			local left = math.clamp(x, span[1], span[2] - 0.5)
			plotBox(frame, "FencePost", left, g, 0.9, left + 0.5, g + 2.2, 1.4, OAK, folder)
		end
	end
	for _, x in { middle - 6.5, middle + 6 } do
		plotBox(frame, "SignPost", x, g, 12.2, x + 0.5, g + 9, 12.7, WALNUT, folder)
	end
	local board = plotBox(frame, "Sign", middle - 8, g + 4.5, 11.8, middle + 8, g + 9.5, 12.2, CHALK, folder)
	boardText(board, "FREE PLOT\n" .. index + 1)
	folder.Parent = parent
	return folder
end

-- Studios -----------------------------------------------------------------------

-- Frame of a studio: x from its right wall (as seen from the street), z from its front.
local function studioFrame(frame: CFrame, studio: any): CFrame
	local pos = plotConfig.studios[studio.id].position
	return frame * CFrame.new(PLOT_W - pos[1] - studio.size[1], 0, pos[2])
end

-- Floor, walls and the low glazed front (D25). Built once; only the items inside change.
local function buildShell(sframe: CFrame, studio: any, folder: Folder)
	local place = plotConfig.studios[studio.id]
	local w, d = studio.size[1], studio.size[2]
	local wall, trim = hex(place.wall), hex(place.trim)
	local floor = boxIn(sframe, "StudioFloor", 0, GROUND, 0, w, FLOOR_TOP - 0.01, d, hex(place.floor), folder)
	floor:SetAttribute("StudioId", studio.id)
	label(floor, studio.displayName, 15, 2, 150) -- clear of the sign over the door
	local top = GROUND + WALL_HEIGHT
	local walls = {
		boxIn(sframe, "WallBack", 0, GROUND, d - WALL_THICK, w, top, d, wall, folder),
		boxIn(sframe, "WallLeft", 0, GROUND, 0, WALL_THICK, top, d, wall, folder),
		boxIn(sframe, "WallRight", w - WALL_THICK, GROUND, 0, w, top, d, wall, folder),
	}

	-- Modules are 4 wide; a wall module's face is its front (-Z) and it is 0.4 thick around z = 0.
	local shell = Instance.new("Folder")
	shell.Name = "Shell"
	local complete = true
	local function module(name: string, cf: CFrame)
		if not AssetLibrary.clone(name, sframe * cf, nil, shell) then
			complete = false
		end
	end
	for x = 2, w - 2, 4 do
		module(place.wallAsset, CFrame.new(x, GROUND, d - 0.2))
		for z = 2, d - 2, 4 do
			module(place.floorAsset, CFrame.new(x, FLOOR_TOP, z))
		end
	end
	for z = 2, d - 2, 4 do
		module(place.wallAsset, CFrame.new(0.2, GROUND, z) * CFrame.Angles(0, -math.pi / 2, 0))
		module(place.wallAsset, CFrame.new(w - 0.2, GROUND, z) * CFrame.Angles(0, math.pi / 2, 0))
	end
	for i = 1, place.panels do
		module("SM_AcousticPanel", CFrame.new(w * i / (place.panels + 1), GROUND + 5.2, d - 0.45))
	end
	if complete then
		for _, p in walls do
			hide(p)
		end
	elseif place.ribs then
		-- No modules yet: sheets between ribs, and the panels against the blocks.
		local rib = hex(place.ribs)
		for x = 4, w - 4, 4 do
			boxIn(sframe, "Rib", x - 0.15, GROUND, d - WALL_THICK - 0.12, x + 0.15, top, d - 0.3, rib, shell)
		end
		for z = 4, d - 4, 4 do
			boxIn(sframe, "Rib", 0.3, GROUND, z - 0.15, WALL_THICK + 0.12, top, z + 0.15, rib, shell)
			boxIn(sframe, "Rib", w - WALL_THICK - 0.12, GROUND, z - 0.15, w - 0.3, top, z + 0.15, rib, shell)
		end
	end
	shell.Parent = folder

	-- Front: low wall, sill, mullions and top rail on both sides of the door gap (MAP.md §7.3).
	local doorX0, doorX1 = w / 2 - DOOR_WIDTH / 2, w / 2 + DOOR_WIDTH / 2
	local low = GROUND + LOW_WALL
	for _, span in { { WALL_THICK, doorX0 }, { doorX1, w - WALL_THICK } } do
		local a, b = span[1], span[2]
		boxIn(sframe, "WallFront", a, GROUND, 0, b, low, WALL_THICK, wall, folder)
		boxIn(sframe, "Sill", a, low, -0.1, b, low + 0.25, WALL_THICK + 0.1, trim, folder)
		boxIn(sframe, "TopRail", a, top - 0.4, 0.1, b, top, 0.5, trim, folder)
		for x = a + 3, b - 2, 4 do
			boxIn(sframe, "Mullion", x - 0.15, low + 0.25, 0.15, x + 0.15, top - 0.4, 0.45, trim, folder)
		end
	end
	for _, x in { doorX0, doorX1 - 0.4 } do
		boxIn(sframe, "DoorPost", x, GROUND, 0, x + 0.4, top, WALL_THICK, trim, folder)
	end
end

-- The partition of a control room (D44): low walls with glass over them, open in the middle. The camera
-- looks in from the street side, so it stays low and clear.
local PARTITION_LOW, PARTITION_TOP = 2.2, 6.5
local function buildPartition(sframe: CFrame, studio: any, folder: Folder)
	if not studio.walls then
		return
	end
	local place = plotConfig.studios[studio.id]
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

-- Where an item stands: its base centre, facing the way its ports do.
local function itemFrame(sframe: CFrame, studio: any, spot: any, v: any): CFrame
	return sframe
		* CFrame.new(studio.size[1] - spot.x, FLOOR_TOP + v.elevation, spot.z)
		* CFrame.Angles(0, math.rad(spot.r), 0)
end

local function buildItem(sframe: CFrame, studio: any, placed: any, def: any, folder: Instance): Model
	local v = visuals[placed.defId] or { size = { 2, 2, 2 }, elevation = 0, color = { 200, 200, 200 } }
	local tier = "_T" .. studio.stage
	local model = Instance.new("Model")
	model.Name = placed.itemId
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("StudioId", studio.id)
	model:SetAttribute("ItemId", placed.itemId)
	model.Parent = folder
	local sx, sy, sz = v.size[1], v.size[2], v.size[3]
	local at = itemFrame(sframe, studio, placed.spot, v)
	local depth = sz

	if v.elevation > 0 and not v.wall then
		local dw, dd = math.max(Layout.DESK[1], sx), math.max(Layout.DESK[2], sz)
		local desk = boxIn(at, "Table", -dw / 2, -v.elevation, -dd / 2, dw / 2, 0, dd / 2, WALNUT, model)
		local deskAt = at * CFrame.new(0, -v.elevation, 0)
		for _, x in UiModels.desks(sx) do
			local rack = AssetLibrary.clone(
				"SM_Rack_Slot" .. tier,
				deskAt * CFrame.new(x, 0, 0),
				v.elevation / UiModels.DESK_HEIGHT,
				model
			)
			hideIf(rack, { desk })
		end
		depth = dd
	end

	local body = boxIn(at, "Body", -sx / 2, 0, -sz / 2, sx / 2, sy, sz / 2, rgb(v.color), model)
	body:SetAttribute("StudioId", studio.id)
	body:SetAttribute("ItemId", placed.itemId)
	model.PrimaryPart = body
	if def then -- decor needs no name tag
		label(body, def.displayName, sy / 2 + 1.2, 1, 60)
	end
	if v.asset then
		local lift = if v.stand then v.standHeight * v.scale else 0
		local name = UiModels.device(placed.defId, studio.stage)
		local visual = AssetLibrary.clone(name, at * CFrame.new(0, lift, 0), v.scale, model)
		if visual then
			hide(body, true)
			if v.stand then
				AssetLibrary.clone(v.stand .. tier, at, v.scale, model)
			end
		end
	end
	if not def then
		return model -- decor: no ports
	end

	-- Ports sit on a patch bar in front of the item: big enough to tap, whatever side the real sockets
	-- are on (D31).
	local count = #def.ports
	local spacing, half = Layout.portRow(count, sx)
	local barY = if v.elevation > 0 then -0.9 else 0.75
	local barZ = -depth / 2 - PORT_SIZE / 2 - 0.1
	local bar = boxIn(
		at,
		"PatchBar",
		-half,
		barY - 0.65,
		barZ + 0.1,
		half,
		barY + 0.65,
		barZ + PORT_SIZE / 2,
		SOCKET_PLATE,
		model
	)
	bar.CanCollide = false
	bar.Material = Enum.Material.Metal
	for index, port in def.ports do
		-- first port on the left as seen from the street (+X is right to left there)
		local px = ((count + 1) / 2 - index) * spacing
		local p = makePort(port, at * CFrame.new(px, barY, barZ), model)
		p:SetAttribute("StudioId", studio.id)
		p:SetAttribute("DeviceId", placed.itemId)
		p:SetAttribute("PortId", port.id)
	end
	return model
end

-- Over the door, once styles are open: what the studio is known for, or that the owner can choose.
local function buildStyleSign(sframe: CFrame, studio: any, data: any, ctx: any, folder: Instance)
	if not Actions.stylesOpen(data, ctx) then
		return
	end
	local style = Style.get(Actions.styleOf(data, studio.id))
	local value = if style then style.id else "none"
	local old = folder:FindFirstChild("StyleSign")
	if old then
		if old:GetAttribute("Style") == value then
			return
		end
		old:Destroy()
	end
	local middle, top = studio.size[1] / 2, GROUND + WALL_HEIGHT
	local face = if style then hex(style.accent) else CHALK
	local board = boxIn(sframe, "StyleSign", middle - 4.4, top, 0, middle + 4.4, top + 2, 0.3, face, folder)
	board:SetAttribute("Style", value)
	board:SetAttribute("StudioId", studio.id)
	boardText(board, if style then string.upper(style.displayName) else "PICK A STYLE")
end

local function buildStudio(frame: CFrame, studio: any, data: any, ctx: any, parent: Instance)
	local sframe = studioFrame(frame, studio)
	local folder = parent:FindFirstChild(studio.id)
	if not folder then
		local created = Instance.new("Folder")
		created.Name = studio.id
		created:SetAttribute("StudioId", studio.id)
		buildShell(sframe, studio, created)
		buildPartition(sframe, studio, created)
		created.Parent = parent
		folder = created
	end
	local items = (folder :: Instance):FindFirstChild("Items")
	if not items then
		local created = Instance.new("Folder")
		created.Name = "Items"
		created.Parent = folder
		items = created
	end
	buildStyleSign(sframe, studio, data, ctx, folder :: Instance)
	-- Only what changed is built again: moving one item leaves the rest, and its cables, alone.
	local wanted: { [string]: string } = {}
	local placedItems = Inventory.placedIn(data.inventory, studio.id)
	for _, placed in placedItems do
		local s = placed.spot
		wanted[placed.itemId] = string.format("%.2f %.2f %d", s.x, s.z, s.r)
	end
	local standing: { [string]: boolean } = {}
	for _, model in (items :: Instance):GetChildren() do
		if wanted[model.Name] == model:GetAttribute("Spot") then
			standing[model.Name] = true
		else
			model:Destroy()
		end
	end
	for _, placed in placedItems do
		if not standing[placed.itemId] then
			local model =
				buildItem(sframe, studio, placed, ctx.catalog.devices[placed.defId], items :: Instance)
			model:SetAttribute("Spot", wanted[placed.itemId])
		end
	end
end

-- Just inside a studio's door, looking in. The floor there is always free (studio/Layout).
function PlotBuilder.doorway(index: number, studio: any): CFrame
	local frame = PlotBuilder.plotFrame(index)
	local corner = plotConfig.studios[studio.id].position
	local x = corner[1] + studio.size[1] / 2
	return CFrame.lookAt(
		plotPoint(frame, x, 4, corner[2] + Layout.DOOR_DEPTH / 2).Position,
		plotPoint(frame, x, 4, corner[2] + studio.size[2] / 2).Position
	)
end

-- The number on the plate of a display model. `size` and `at`: of the plate, as the model has it at scale 1.
local function numberPlate(
	base: CFrame,
	scale: number,
	size: Vector3,
	at: Vector3,
	text: string,
	parent: Instance
)
	local plate = part("NumberPlate", size * scale, base * CFrame.new(at * scale), hex("#C9CDD2"), parent)
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CastShadow = false
	boardText(plate, text).PixelsPerStud = 160
end

-- The pedestals along the street and the pool between the paths, each with the piece of band gear its owner
-- shows there (collection/Collection). Only what changed is built again.
local function buildDisplays(frame: CFrame, data: any, plot: Instance)
	local folder = plot:FindFirstChild("Displays")
	if not folder then
		local created = Instance.new("Folder")
		created.Name = "Displays"
		created.Parent = plot
		folder = created
	end
	local ped, pool = plotConfig.pedestals, plotConfig.zones.mythicSlot
	for slot = 1, Collection.POOL do
		local key = data.collection.shown[tostring(slot)] or ""
		local name = "Slot" .. slot
		local old = (folder :: Instance):FindFirstChild(name)
		if old and old:GetAttribute("Shows") == key then
			continue
		elseif old then
			old:Destroy()
		end
		local group = Instance.new("Folder")
		group.Name = name
		group:SetAttribute("Shows", key)
		local item = data.collection.items[key]
		local grade = if item then Bands.gradeOf(item.band) else nil
		local isPool = slot == Collection.POOL
		local x = if isPool then pool.position[1] + pool.size[1] / 2 else ped.x[slot]
		local z = if isPool then pool.position[2] + pool.size[2] / 2 else ped.z
		local block: Part
		if isPool then
			local w, d = pool.size[1] / 2 - 1, pool.size[2] / 2 - 1
			block = plotBox(frame, "Pedestal", x - w, GROUND, z - d, x + w, GROUND + 0.4, z + d, CHALK, group)
		else
			local r = 1.3 * ped.scale
			block = plotBox(
				frame,
				"Pedestal",
				x - r,
				GROUND,
				z - r,
				x + r,
				GROUND + 1.1 * ped.scale,
				z + r,
				CHARCOAL,
				group
			)
		end
		block:SetAttribute("Slot", slot)
		local base = plotPoint(frame, x, GROUND + (if isPool then 0.4 else 0), z)
		local scale = if isPool then pool.scale else ped.scale
		if grade then
			local model = AssetLibrary.clone(Bands.displayOf(item.band), base, scale, group)
			if not isPool then
				hideIf(model, { block })
			end
			local top = if isPool then 5.7 else 4.8
			local text = string.format("#%03d / %d", item.serial, grade.supply)
			if isPool then
				numberPlate(
					base,
					scale,
					Vector3.new(0.9, 0.24, 0.02),
					Vector3.new(0, 0.24, -1.715),
					text,
					group
				)
			else
				numberPlate(
					base,
					scale,
					Vector3.new(0.84, 0.3, 0.02),
					Vector3.new(0, 0.45, -1.33),
					text,
					group
				)
			end
			GradeTag.add(
				block,
				grade,
				Bands.gearName(item.band),
				text,
				top * scale + 1.4 - block.Size.Y / 2,
				70
			)
		elseif isPool then
			label(block, "Mythic display", 2, 1, 60)
		else
			hideIf(AssetLibrary.clone(ped.asset, base, scale, group), { block })
		end
		group.Parent = folder
	end
end

-- Builds again what stands in front of the plot of `owner`, and nothing else.
function PlotBuilder.refreshDisplays(owner: Player, index: number, data: any, parent: Instance)
	local plot = parent:FindFirstChild(tostring(owner.UserId))
	if plot then
		buildDisplays(PlotBuilder.plotFrame(index), data, plot)
	end
end

export type Built = {
	folder: Folder,
	spawnCFrame: CFrame,
}

-- Builds or updates the plot of `owner` in `parent`. Land and studio shells stay as they are while
-- the stage, the city and the passes do not change; of the gear only what moved is built again.
-- `perks`: the passes the owner has now (config/robux).
function PlotBuilder.build(
	owner: Player,
	index: number,
	data: any,
	ctx: any,
	parent: Instance,
	perks: { [string]: boolean }
): Built
	local frame = PlotBuilder.plotFrame(index)
	local stage = ownedStage(data, ctx)
	local look = string.format("%s%d", if perks.vip then "vip" else "", Robux.places(perks))
	local folder = parent:FindFirstChild(tostring(owner.UserId))
	if
		folder
		and (
			folder:GetAttribute("PlotIndex") ~= index
			or folder:GetAttribute("Stage") ~= stage
			or folder:GetAttribute("City") ~= data.city.id
			or folder:GetAttribute("Look") ~= look
		)
	then
		folder:Destroy()
		folder = nil
	end
	if not folder then
		local created = Instance.new("Folder")
		created.Name = tostring(owner.UserId)
		created:SetAttribute("OwnerUserId", owner.UserId)
		created:SetAttribute("PlotIndex", index)
		created:SetAttribute("Stage", stage)
		created:SetAttribute("City", data.city.id)
		created:SetAttribute("Look", look)
		local nextStudio: any = nil
		for _, studio in ctx.studios do
			if studio.stage == stage + 1 then
				nextStudio = studio
			end
		end
		local city = City.get(data.city.id)
		buildLand(frame, stage, nextStudio, owner.DisplayName, city, data.city.moves > 0, perks, created)
		local studiosFolder = Instance.new("Folder")
		studiosFolder.Name = "Studios"
		studiosFolder.Parent = created
		folder = created
	end
	local plot = folder :: Folder
	local studios = plot:FindFirstChild("Studios") :: Instance
	for _, studio in ctx.studios do
		local s = data.studios[studio.id]
		if s and s.unlocked then
			buildStudio(frame, studio, data, ctx, studios)
		end
	end
	buildDisplays(frame, data, plot)
	plot.Parent = parent

	local sp = plotConfig.zones.spawn
	local x, z = sp.position[1] + sp.size[1] / 2, sp.position[2] + sp.size[2] / 2
	-- Facing the first studio, where every player starts.
	local first = ctx.studios.garage_booth
	local corner = plotConfig.studios[first.id].position
	local spawnCFrame = CFrame.lookAt(
		plotPoint(frame, x, 4, z).Position,
		plotPoint(frame, corner[1] + first.size[1] / 2, 4, corner[2] + first.size[2] / 2).Position
	)
	return { folder = plot, spawnCFrame = spawnCFrame }
end

return PlotBuilder
