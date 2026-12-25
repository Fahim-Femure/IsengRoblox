--!strict
-- Everything on a plot besides the studios (MAP.md §8): the land with its lawn and paths, the front yard, the lobby,
-- the board about the next city, the table with the blueprints. The Green Room is in lib/Lounge.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any
local Site = require(Shared:WaitForChild("plot"):WaitForChild("Site") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any
local Props = require(script.Parent:WaitForChild("Props") :: ModuleScript) :: any
local Trees = require(script.Parent:WaitForChild("Trees") :: ModuleScript) :: any
local VipTag = require(script.Parent:WaitForChild("VipTag") :: ModuleScript) :: any

local boardText, disc, label = Blocks.boardText, Blocks.disc, Blocks.label
local plotBox, plotPoint = Blocks.plotBox, Blocks.plotPoint
local hex = Color3.fromHex
local C = Props.colors
local CHALK, CREAM_WALL, PAVING = C.chalk, C.cream, C.linen
local WALNUT, OAK, CHARCOAL = C.walnut, hex("#B9844F"), C.charcoal
local BLUEPRINT, STEEL = hex("#2F6FA8"), hex("#AEB4BE")
local GROUND = Blocks.GROUND
local W, D = plotConfig.size[1], plotConfig.size[2]
local YARD = plotConfig.reserved[1] -- x0, z0, x1, z1 of the paved front yard

local Yard = {}

-- Land ---------------------------------------------------------------------------

function Yard.ground(frame: CFrame, folder: Folder)
	local m = plotConfig.middle
	-- The grass lies under all plots, taken or not (lib/Scenery). This part only says where the plot is, to the screens
	-- of its owner (client/world/OwnPlot).
	local lawn = plotBox(frame, "Lawn", 0, 0, 0, W, GROUND, D, C.sage, folder)
	lawn.Transparency = 1
	lawn.CanCollide = false
	lawn.CanQuery = false
	lawn.CanTouch = false
	lawn.CastShadow = false
	-- The yard, and the strip behind the lobby up to the Green Room.
	plotBox(frame, "Yard", YARD[1], GROUND, 20, YARD[3], GROUND + 0.06, YARD[4], PAVING, folder)
	for _, x in { YARD[1], YARD[3] - 0.6 } do
		plotBox(frame, "YardEdge", x, GROUND, 20, x + 0.6, GROUND + 0.16, YARD[4], CREAM_WALL, folder)
	end
	for _, span in { { YARD[1], m }, { m + 48, m + 48 } } do
		if span[2] > span[1] then
			plotBox(
				frame,
				"YardEdge",
				span[1],
				GROUND,
				YARD[4] - 0.6,
				span[2],
				GROUND + 0.16,
				YARD[4],
				CREAM_WALL,
				folder
			)
		end
	end
	local k = Kit.at(plotPoint(frame, 0, GROUND, 0), folder, "Lamp")
	for _, at in { { YARD[1] + 2, 22 }, { YARD[1] + 2, 42 }, { YARD[3] - 2, 22 }, { YARD[3] - 2, 42 } } do
		Props.stand(k, at[1], at[2])
	end
end

-- Grass mown like a record, until something is built there.
local gardens: { { x: number, z: number } } =
	{ { x = 68, z = 42 }, { x = W - 62, z = 42 }, { x = W / 2, z = 130 } }
local GARDEN = 16 -- from the middle of one to its edge
Yard.GARDENS = #gardens

-- Trees on the lawn, until something is built there. Each has a number; `Yard.hasRoom` says which ones stand.
local spots: { { x: number, z: number, scale: number } } = {}
do
	local random = Random.new(11)
	local function add(x: number, z: number, scale: number)
		local free = x > 4 and x < W - 4 and z > 8 and z < D - 3
		for _, r in plotConfig.reserved do
			free = free and not (x > r[1] - 4 and x < r[3] + 4 and z > r[2] - 4 and z < r[4] + 4)
		end
		for _, g in gardens do
			free = free and (x - g.x) ^ 2 + (z - g.z) ^ 2 > (GARDEN + 4) ^ 2
		end
		if free then
			table.insert(spots, { x = x, z = z, scale = scale })
		end
	end
	for x = 12, W - 12, 24 do
		add(x + random:NextNumber(-5, 5), D - 6 + random:NextNumber(-2, 2), random:NextNumber(1, 1.4))
	end
	for z = 18, D - 24, 23 do
		add(6 + random:NextNumber(-1, 1), z + random:NextNumber(-4, 4), random:NextNumber(0.9, 1.2))
		add(W - 6 + random:NextNumber(-1, 1), z + random:NextNumber(-4, 4), random:NextNumber(0.9, 1.2))
	end
	for x = 38, W - 38, 41 do
		for z = 26, D - 26, 32 do
			add(x + random:NextNumber(-9, 9), z + random:NextNumber(-7, 7), random:NextNumber(0.8, 1.15))
		end
	end
end
Yard.SPOTS = #spots

local function distance(p: any, a: any, b: any): number
	local dx, dz = b.x - a.x, b.z - a.z
	local long = dx * dx + dz * dz
	local t = if long > 0 then math.clamp(((p.x - a.x) * dx + (p.z - a.z) * dz) / long, 0, 1) else 0
	return math.sqrt((a.x + dx * t - p.x) ^ 2 + (a.z + dz * t - p.z) ^ 2)
end

-- Whether something `r` studs wide around `s` has room between these studios and the paths to them.
local function isFree(s: any, r: number, sites: { any }, ways: { [string]: { any } }): boolean
	local body = { x = s.x, z = s.z, r = 0, half = r, front = r, back = r }
	for _, site in sites do
		if Layout.overlaps(body, Site.box(site, 1)) then
			return false
		end
	end
	for _, way in ways do
		for j = 2, #way do
			if distance(s, way[j - 1], way[j]) < r + 1.5 then
				return false
			end
		end
	end
	return true
end

function Yard.hasRoom(i: number, sites: { any }, ways: { [string]: { any } }): boolean
	return isFree(spots[i], 2.5, sites, ways)
end

function Yard.gardenHasRoom(i: number, sites: { any }, ways: { [string]: { any } }): boolean
	return isFree(gardens[i], GARDEN + 1, sites, ways)
end

function Yard.garden(frame: CFrame, i: number, accent: Color3, folder: Folder)
	local k = Kit.at(plotPoint(frame, gardens[i].x, GROUND, gardens[i].z), folder, "RecordGarden")
	Props.record(k, 0, 0, GARDEN, accent)
end

function Yard.tree(frame: CFrame, i: number, folder: Folder)
	local s = spots[i]
	Trees.any(plotPoint(frame, s.x, GROUND, s.z).Position, s.scale, Random.new(i * 7919), folder)
end

-- The path to a studio's door, from the yard, round the other studios. Plot points.
function Yard.way(site: any, blocks: { any }): { any }
	local goal = Site.outside(site)
	local from = {
		x = math.clamp(goal.x, YARD[1] + 3, YARD[3] - 3),
		z = math.clamp(goal.z, 23, YARD[4] - 3),
	}
	local list = Site.way(from, goal, blocks)
	table.insert(list, 1, from)
	return list
end

function Yard.path(frame: CFrame, site: any, way: { any }, folder: Folder)
	local top = 0.07
	for i = 2, #way do
		local a = plotPoint(frame, way[i - 1].x, GROUND, way[i - 1].z).Position
		local b = plotPoint(frame, way[i].x, GROUND, way[i].z).Position
		local long = (b - a).Magnitude
		if long > 0.5 then
			local slab = Blocks.part(
				"Path",
				Vector3.new(4.4, top, long),
				CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, top / 2, 0),
				PAVING,
				folder
			)
			slab.CanCollide = false
		end
		local joint = Blocks.part(
			"Path",
			Vector3.new(top, 4.4, 4.4),
			CFrame.new(b + Vector3.new(0, top / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			PAVING,
			folder
		)
		joint.Shape = Enum.PartType.Cylinder
		joint.CanCollide = false
	end
	-- In front of the door.
	local w = Layout.DOOR_WIDTH + 2
	local at = Site.door(site, Site.DOORSTEP / 2)
	Blocks.part(
		"Doorstep",
		Vector3.new(w, 0.12, Site.DOORSTEP),
		plotPoint(frame, at.x, GROUND + 0.06, at.z) * CFrame.Angles(0, math.rad(site.r), 0),
		PAVING,
		folder
	)
end

-- The table where studios are planned: a blueprint under a lamp, rolls beside it.
function Yard.buildTable(frame: CFrame, accent: Color3, folder: Folder)
	local at = plotConfig.buildTable
	local k = Kit.at(plotPoint(frame, at[1], GROUND + 0.06, at[2]), folder, "BuildTable")
	Kit.solid(k.box(0, 2.6, 0, 6, 0.3, 3, OAK))
	for _, x in { -2.6, 2.6 } do
		k.box(x, 0, -1, 0.35, 2.6, 0.35, WALNUT)
		k.box(x, 0, 1, 0.35, 2.6, 0.35, WALNUT)
	end
	k.box(-0.4, 2.9, -0.1, 4.2, 0.05, 2.3, BLUEPRINT)
	for _, line in
		{
			{ -0.4, -0.95, 3, 0.06 },
			{ -0.4, 0.75, 3, 0.06 },
			{ -1.9, -0.1, 0.06, 1.75 },
			{ 1.1, -0.1, 0.06, 1.75 },
			{ -0.7, 0.2, 0.06, 1.1 },
			{ 0.2, -0.3, 1.8, 0.06 },
		}
	do
		k.box(line[1], 2.95, line[2], line[3], 0.02, line[4], CHALK)
	end
	k.bar({ 2.2, 3.1, -1.1 }, { 2.2, 3.1, 1.1 }, 0.4, CHALK)
	k.bar({ 2.6, 3.1, -0.9 }, { 2.6, 3.1, 1.2 }, 0.4, BLUEPRINT)
	k.box(-2.4, 2.9, 0.9, 0.5, 0.9, 0.5, accent)
	for i, color in { hex("#F2A33A"), hex("#DE5A3E"), CHARCOAL } do
		k.bar({ -2.5 + i * 0.1, 3.5, 0.9 }, { -2.62 + i * 0.12, 4.3, 0.95 }, 0.1, color)
	end
	-- A sign on two posts behind it.
	for _, x in { -2.7, 2.7 } do
		k.box(x, 0, 1.7, 0.3, 7, 0.3, STEEL)
	end
	local board = plotBox(
		frame,
		"BuildSign",
		at[1] - 3,
		GROUND + 5,
		at[2] + 1.5,
		at[1] + 3,
		GROUND + 7.2,
		at[2] + 1.7,
		BLUEPRINT,
		folder
	)
	board.CanCollide = false
	boardText(board, "BUILD A STUDIO", CHALK)
	local anchor = plotBox(
		frame,
		"BuildTable",
		at[1] - 1,
		GROUND + 2.9,
		at[2] - 0.5,
		at[1] + 1,
		GROUND + 3.4,
		at[2] + 0.5,
		CHALK,
		folder
	)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor:SetAttribute("BuildTable", true)
end

-- Buildings ----------------------------------------------------------------------

-- The board about moving to another city (CityController), on the back wall of the lobby. Whoever moved here
-- has it before there is a lobby: that is where the bonuses are.
function Yard.cityBoard(frame: CFrame, city: any, inLobby: boolean, folder: Folder)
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
function Yard.lobby(frame: CFrame, accent: Color3, trim: Color3, folder: Folder)
	local g = GROUND
	local m, wall = plotConfig.middle, CREAM_WALL
	plotBox(frame, "LobbyFloor", m + 2, g, 44, m + 30, g + 0.25, 64, CHALK, folder)
	plotBox(frame, "LobbyRug", m + 7, g + 0.25, 47, m + 25, g + 0.3, 55, accent, folder).CanCollide = false
	local back = plotBox(frame, "LobbyBack", m + 2, g, 63.4, m + 30, g + 9, 64, wall, folder)
	plotBox(frame, "LobbyLeft", m + 2, g, 44, m + 2.6, g + 9, 63.4, wall, folder)
	plotBox(frame, "LobbyRight", m + 29.4, g, 44, m + 30, g + 9, 63.4, wall, folder)
	for _, x in { { m + 2.6, m + 10 }, { m + 22, m + 29.4 } } do
		plotBox(frame, "LobbyLow", x[1], g, 44, x[2], g + 3, 44.6, wall, folder)
		plotBox(frame, "LobbySill", x[1], g + 3, 43.9, x[2], g + 3.25, 44.7, accent, folder)
	end
	plotBox(frame, "LobbyTrim", m + 2, g + 9, 63.2, m + 30, g + 9.4, 64.1, trim, folder)
	plotBox(frame, "LobbyTrim", m + 1.9, g + 9, 44, m + 2.8, g + 9.4, 63.2, trim, folder)
	plotBox(frame, "LobbyTrim", m + 29.2, g + 9, 44, m + 30.1, g + 9.4, 63.2, trim, folder)
	plotBox(frame, "Reception", m + 8, g, 57, m + 24, g + 2.9, 59, OAK, folder)
	plotBox(frame, "ReceptionTop", m + 7.6, g + 2.9, 56.7, m + 24.4, g + 3.2, 59.3, WALNUT, folder)
	boardText(
		plotBox(frame, "LobbyBoard", m + 9, g + 4.6, 63.1, m + 23, g + 7.8, 63.4, accent, folder),
		"STAFF"
	)
	for _, x in { m + 4.4, m + 27.6 } do
		plotBox(frame, "LobbyPlanter", x - 1.2, g, 60.4, x + 1.2, g + 1.6, 62.8, WALNUT, folder)
		Trees.bush(plotPoint(frame, x, g + 1.7, 61.6).Position, 0.7, Random.new(3), folder)
	end
	label(back, "Lobby", 6, 1.2, 120)
end

function Yard.front(frame: CFrame, ownerName: string, city: any, vip: boolean, folder: Folder)
	local g = GROUND
	for _, path in plotConfig.paths do
		plotBox(frame, "Path", path[1], g, 0, path[2], g + 0.12, 20, PAVING, folder)
	end
	for _, pylon in plotConfig.pylons do
		local a, b = pylon[1], pylon[2]
		-- A channel of a mixer standing up: dark, with a fader in the colour of the city.
		local edge = if vip then VipTag.GOLD else C.cream
		local function band(name: string, y0: number, y1: number, out: number, color: Color3)
			plotBox(frame, name, a - out, g + y0, 16 - out, b + out, g + y1, 19 + out, color, folder)
		end
		band("GatePylon", 0, 12, 0, CHARCOAL)
		band("GateBase", 0, 1.2, 0.3, edge)
		band("GateBand", 2.9, 3.3, 0.12, edge)
		band("GateFader", 5.2, 8.8, 0.2, hex(city.accent))
		band("GateBand", 10.9, 11.4, 0.12, edge)
		plotBox(
			frame,
			"GateSign",
			a - 1.5,
			g + 12,
			15.6,
			b + 1.5,
			g + 16,
			19.4,
			if vip then VipTag.GOLD else CHARCOAL,
			folder
		)
		local face =
			plotBox(frame, "GateSignFace", a - 1, g + 12.5, 15.4, b + 1, g + 15.5, 15.6, C.cream, folder)
		boardText(face, ownerName .. "\n" .. string.upper(city.name))
	end
	local pots = Kit.at(plotPoint(frame, 0, g, 0), folder, "Pot")
	for i, x in plotConfig.planters.x do
		Props.pot(pots, x, 0, plotConfig.planters.z, 1.2, if i == 1 then C.tomato else C.teal)
	end
	local s = plotConfig.zones.spawn
	local sx, sz = s.position[1] + s.size[1] / 2, s.position[2] + s.size[2] / 2
	disc(frame, sx, g + 0.07, sz, 4, hex(city.accent), folder)
	if vip then
		disc(frame, sx, g + 0.04, sz, 4.5, VipTag.GOLD, folder)
	end
	disc(frame, sx, g + 0.1, sz, 3.4, CHALK, folder)
end

return Yard
