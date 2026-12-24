--!strict
-- The people a player sees (D36): clients, one by one (lib/ClientGroup keeps a band together), walking along shared/clients/Route. The server
-- only says where a figure goes and since when (attributes `Path` and `StartsAt`, `PathId` last); every
-- screen moves it there by itself (NpcController). The parts themselves stand at the end of the way, so
-- they stream in where the figure is needed.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local clients = Shared:WaitForChild("clients")
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any
local Route = require(clients:WaitForChild("Route") :: ModuleScript) :: any
local Stage = require(clients:WaitForChild("Stage") :: ModuleScript) :: any
local Walk = require(clients:WaitForChild("Walk") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local lib = script.Parent
local AssetLibrary = require(lib:WaitForChild("AssetLibrary") :: ModuleScript) :: any
local PlotBuilder = require(lib:WaitForChild("PlotBuilder") :: ModuleScript) :: any

local SPEED = plotConfig.visitors.speed
local FALLBACK_HIP = 3 -- height of a plain Roblox rig's root above its feet

export type Figure = {
	model: Model?, -- nil until it is built, and after it left
	frame: CFrame, -- the plot's
	way: any, -- Route.Way from its station
	walk: any, -- Walk, in plot coordinates (y = height)
	startedAt: number, -- server time
	studioId: string?, -- the studio it is in or going to
	look: { x: number, z: number }, -- the way it looks when it has arrived
	pathId: number,
	gone: boolean,
	playing: boolean,
}

-- How a special band is set apart (M3): its grade (config/bands) and its name.
export type Show = { grade: any, name: string }

local ClientFigures = {}

local folder: Folder

function ClientFigures.init()
	folder = Instance.new("Folder")
	folder.Name = "Npcs"
	folder.Parent = Workspace
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function toWorld(frame: CFrame, p: any): Vector3
	return frame * Vector3.new(plotConfig.size[1] - p.x, p.y, p.z)
end

local function nameTag(figure: Model, name: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(4, 0.9)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(0xFA, 0xF6, 0xEF)
	text.TextStrokeTransparency = 0.4
	text.Text = name
	text.Parent = gui
	gui.Parent = figure:FindFirstChild(figure.Name .. "_UpperTorso") or figure
end

-- A flat or tall cylinder that stands on the ground under the figure and goes with it (NpcController moves
-- every part of the model).
local function glow(
	figure: Model,
	name: string,
	height: number,
	width: number,
	transparency: number,
	tint: Color3
)
	local part = Instance.new("Part")
	part.Name = figure.Name .. "_" .. name
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(height, width, width)
	part.CFrame = figure:GetPivot() * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	part.Material = Enum.Material.Neon
	part.Color = tint
	part.Transparency = transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = figure
end

-- A light on the ground for everyone in a special band; over the one who speaks for it also a spotlight and
-- a plate with the grade, as colour and as a word (D17), and the band's name.
local function decorate(figure: Model, show: Show, leads: boolean)
	local tint = Color3.fromHex(show.grade.color)
	glow(figure, "Ring", 0.12, 3.6, 0.35, tint)
	if not leads then
		return
	end
	glow(figure, "Beam", 11, 3, 0.86, tint)
	local head = figure:FindFirstChild(figure.Name .. "_Head") or figure:FindFirstChildWhichIsA("BasePart")
	local light = Instance.new("PointLight")
	light.Color = tint
	light.Range = 14
	light.Brightness = 1.6
	light.Shadows = false
	light.Parent = head
	local gui = Instance.new("BillboardGui")
	gui.Name = "BandTag"
	gui.Size = UDim2.fromScale(7, 2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0)
	gui.MaxDistance = 160
	gui.LightInfluence = 0
	local pill = Instance.new("TextLabel")
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.fromScale(0.5, 0)
	pill.Size = UDim2.fromScale(0.56, 0.42)
	pill.BackgroundColor3 = tint
	pill.Font = Enum.Font.GothamBold
	pill.TextScaled = true
	pill.TextColor3 = Color3.fromHex(show.grade.ink)
	pill.Text = show.grade.displayName
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pill
	pill.Parent = gui
	local name = Instance.new("TextLabel")
	name.Position = UDim2.fromScale(0, 0.46)
	name.Size = UDim2.fromScale(1, 0.54)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.GothamBold
	name.TextScaled = true
	name.TextColor3 = Color3.fromRGB(0xFA, 0xF6, 0xEF)
	name.TextStrokeTransparency = 0.3
	name.Text = show.name
	name.Parent = gui
	gui.Parent = head
end

-- The figure of an NPC, not in the world yet. May yield while Roblox builds a plain rig.
local function build(npc: any): Model?
	local holder = Instance.new("Folder")
	local asset = npc.model or "CH_" .. npc.id .. "_" .. npc.name
	local figure = AssetLibrary.clone(asset, CFrame.identity, nil, holder)
	if figure then
		nameTag(figure, npc.name)
	else
		-- Models not imported: a plain Roblox rig in the NPC's colours.
		local desc = Instance.new("HumanoidDescription")
		local skin, top, bottom =
			Color3.fromHex(npc.skin), Color3.fromHex(npc.top), Color3.fromHex(npc.bottom)
		desc.HeadColor = skin
		desc.TorsoColor = top
		desc.LeftArmColor = top
		desc.RightArmColor = top
		desc.LeftLegColor = bottom
		desc.RightLegColor = bottom
		local ok, rig = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok or not rig then
			warn("[ClientFigures] rig failed: " .. tostring(rig))
			return nil
		end
		rig.Name = npc.name
		local humanoid = rig:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayName = npc.name
		end
		for _, part in rig:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide = false
				part.Anchored = part.Name == "HumanoidRootPart"
			end
		end
		rig:SetAttribute("Hip", FALLBACK_HIP)
		figure = rig
	end
	figure.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	figure.Parent = nil
	return figure
end

-- Tells every screen about the way, and puts the parts at its end.
local function send(f: Figure)
	local model = f.model
	if not model then
		return
	end
	local points = {}
	for _, p in f.walk.points do
		local at = toWorld(f.frame, p)
		table.insert(points, { x = at.X, y = at.Y, z = at.Z })
	end
	local finish = points[#points]
	local at = Vector3.new(finish.x, finish.y, finish.z)
	local look = f.frame:VectorToWorldSpace(Vector3.new(-f.look.x, 0, f.look.z))
	local hip = model:GetAttribute("Hip")
	local lift = if typeof(hip) == "number" then Vector3.new(0, hip, 0) else Vector3.zero
	model:PivotTo(CFrame.lookAt(at, at + look) + lift)
	model:SetAttribute("Path", Walk.encode(points))
	model:SetAttribute("StartsAt", f.startedAt)
	model:SetAttribute("Look", look)
	f.pathId += 1
	model:SetAttribute("PathId", f.pathId)
end

-- Where the figure is right now, in plot coordinates.
local function here(f: Figure): any
	return (Walk.at(f.walk, (now() - f.startedAt) * SPEED))
end

-- Height of the ground at a point: the sidewalk and yard, the path, or a studio's floor.
local function withHeight(p: any, inside: boolean): any
	return { x = p.x, y = if inside then PlotBuilder.FLOOR_TOP else PlotBuilder.GROUND, z = p.z }
end

-- `delay`: seconds until it sets off, so a band walks in single file.
local function go(f: Figure, way: { any }, look: any, delay: number?)
	local from = here(f)
	local points = { { x = from.x, y = from.y, z = from.z } }
	for _, p in way do
		local studio = f.studioId and plotConfig.studios[f.studioId]
		table.insert(points, withHeight(p, studio ~= nil and p.z > studio.position[2]))
	end
	f.walk = Walk.new(points)
	f.startedAt = now() + (delay or 0)
	f.look = look
	send(f)
end

-- Builds the model and puts it in the world, unless the figure is gone by then.
local function appear(f: Figure, npc: any, plays: string?, show: Show?, leads: boolean?)
	task.spawn(function()
		local model = build(npc)
		if not model then
			return
		end
		if show then
			decorate(model, show, leads == true)
		end
		model:SetAttribute("Plays", plays)
		model:SetAttribute("Playing", f.playing)
		if f.gone then
			model:Destroy()
			return
		end
		f.model = model
		send(f)
		model.Parent = folder
	end)
end

-- A client comes out of the station on one side of the plot (1 = left, 2 = right). Walks nowhere until
-- it is told to. `plays`: the device it plays in a band, for its moves. `show`: it is in a special band;
-- `leads`: and speaks for it.
function ClientFigures.new(
	plotIndex: number,
	npc: any,
	side: number,
	plays: string?,
	show: Show?,
	leads: boolean?
): Figure
	local way = Route.approach(plotIndex, side)
	local start = withHeight(way[1], false)
	local f: Figure = {
		model = nil,
		frame = PlotBuilder.plotFrame(plotIndex),
		way = way,
		walk = Walk.new({ start }),
		startedAt = now(),
		studioId = nil,
		look = { x = 0, z = -1 },
		pathId = 0,
		gone = false,
		playing = false,
	}
	appear(f, npc, plays, show, leads)
	return f
end

-- Somebody who stands in one place of the plot (the staff) until they are removed.
function ClientFigures.stand(plotIndex: number, npc: any, at: any, look: any): Figure
	local f: Figure = {
		model = nil,
		frame = PlotBuilder.plotFrame(plotIndex),
		way = {},
		walk = Walk.new({ { x = at.x, y = PlotBuilder.LOBBY_TOP, z = at.z } }),
		startedAt = now(),
		studioId = nil,
		look = look,
		pathId = 0,
		gone = false,
		playing = false,
	}
	appear(f, npc)
	return f
end

function ClientFigures.remove(f: Figure)
	f.gone = true
	if f.model then
		f.model:Destroy()
		f.model = nil
	end
end

-- Server time at which the figure reaches the end of its way.
function ClientFigures.arrivesAt(f: Figure): number
	return f.startedAt + f.walk.length / SPEED
end

function ClientFigures.toQueue(f: Figure, index: number, member: number?, delay: number?)
	go(f, Route.toQueue(here(f), index, f.way, member), { x = -1, z = 0 }, delay) -- looking along the line
end

-- To its place in a studio, `spot` (clients/Stage). `items`: the gear there (Layout.Placed). Called again
-- when the gear moved.
function ClientFigures.toStudio(f: Figure, studio: any, items: { any }, spot: any, delay: number?)
	local from = here(f)
	local corner = plotConfig.studios[studio.id].position
	local inside = f.studioId == studio.id and from.z > corner[2]
	local start = if inside then { x = from.x - corner[1], z = from.z - corner[2] } else nil
	local way = {}
	for _, p in Stage.way(studio, items, spot, start) do
		table.insert(way, Route.inStudio(studio.id, p))
	end
	local finish = way[#way]
	f.studioId = studio.id
	local last = f.walk.points[#f.walk.points]
	if inside and math.abs(last.x - finish.x) + math.abs(last.z - finish.z) < 0.1 then
		return -- still the right place
	end
	go(
		f,
		if inside then way else Route.toStudio(from, studio.id, studio.size[1], way, f.way),
		Layout.facing(spot.r),
		if inside then nil else delay
	)
end

function ClientFigures.setPlaying(f: Figure, playing: boolean)
	f.playing = playing
	if f.model then
		f.model:SetAttribute("Playing", playing)
	end
end

-- Walks home and is gone. `studio` and `items`: where it is now, if in a studio.
function ClientFigures.leave(f: Figure, studio: any?, items: { any }?, delay: number?)
	if f.gone then
		return
	end
	f.gone = true
	ClientFigures.setPlaying(f, false)
	local from = here(f)
	local inStudio = nil
	if studio and items and f.studioId == studio.id then
		local corner = plotConfig.studios[studio.id].position
		if from.z > corner[2] then
			local door = { x = studio.size[1] / 2, z = Layout.WALL + 0.8 }
			local at = { x = from.x - corner[1], z = from.z - corner[2] }
			local way = {}
			for _, p in Stage.way(studio, items, door, at) do
				table.insert(way, Route.inStudio(studio.id, p))
			end
			inStudio = { studioId = studio.id, width = studio.size[1], way = way }
		end
	end
	go(f, Route.home(from, f.way, inStudio), { x = 0, z = 1 }, delay)
	if f.model then
		Debris:AddItem(f.model, f.walk.length / SPEED + (delay or 0) + 0.5)
	end
end

return ClientFigures
