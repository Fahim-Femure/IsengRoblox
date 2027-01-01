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
local Site = require(Shared:WaitForChild("plot"):WaitForChild("Site") :: ModuleScript) :: any
local Stage = require(clients:WaitForChild("Stage") :: ModuleScript) :: any
local Walk = require(clients:WaitForChild("Walk") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local lib = script.Parent
local AssetLibrary = require(lib:WaitForChild("AssetLibrary") :: ModuleScript) :: any
local BandArt = require(Shared:WaitForChild("ui"):WaitForChild("BandArt") :: ModuleScript) :: any
local GradeTag = require(lib:WaitForChild("GradeTag") :: ModuleScript) :: any
local Neon = require(Shared:WaitForChild("ui"):WaitForChild("Neon") :: ModuleScript) :: any
local PlotBuilder = require(lib:WaitForChild("PlotBuilder") :: ModuleScript) :: any

local SPEED = plotConfig.visitors.speed
local FALLBACK_HIP = 3 -- height of a plain Roblox rig's root above its feet

export type Figure = {
	model: Model?, -- nil until it is built, and after it left
	frame: CFrame, -- the plot's
	way: any, -- Route.Way from its station
	walk: any, -- Walk, in plot coordinates (y = height)
	startedAt: number, -- server time
	site: any, -- of the studio it is in or going to (plot/Site), nil without
	look: { x: number, z: number }, -- the way it looks when it has arrived
	sits: boolean, -- and whether it sits down there
	pathId: number,
	id: number,
	watches: number?, -- the figure it takes pictures of (its id)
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

-- How far over the middle of `part` something is that should be `gap` over the whole figure; `usual` for the imported
-- ones, which are all the same height. Somebody in a band out of plain parts may wear a lighthouse.
local function over(figure: Model, part: Instance?, gap: number, usual: number): number
	local top = figure:GetAttribute(BandArt.TOP)
	if typeof(top) ~= "number" or not (part and part:IsA("BasePart")) then
		return usual
	end
	return figure:GetPivot().Position.Y + top + gap - part.CFrame.Position.Y
end

local function nameTag(figure: Model, name: string)
	local chest = figure:FindFirstChild(figure.Name .. "_UpperTorso")
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(4, 0.9)
	gui.StudsOffsetWorldSpace = Vector3.new(0, over(figure, chest, 0.6, 3.4), 0)
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(0xFA, 0xF6, 0xEF)
	text.TextStrokeTransparency = 0.4
	text.Text = name
	text.Parent = gui
	gui.Parent = chest or figure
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
-- a plate with the grade, as colour and as a word (D17), and the band's name. The bands out of plain parts (D75) have
-- colours of their own, so nothing shines through them or onto them: only the ground, in the very colour of the plate.
local function decorate(figure: Model, show: Show, leads: boolean)
	local tint = Color3.fromHex(show.grade.color)
	local own = figure:GetAttribute(BandArt.TOP) ~= nil
	glow(figure, "Ring", 0.12, 3.6, 0.35, if own then Neon.color(tint) else tint)
	if not leads then
		return
	end
	local head = figure:FindFirstChild(figure.Name .. "_Head") or figure:FindFirstChildWhichIsA("BasePart")
	if not own then
		glow(figure, "Beam", 11, 3, 0.86, tint)
		local light = Instance.new("PointLight")
		light.Color = tint
		light.Range = 14
		light.Brightness = 1.6
		light.Shadows = false
		light.Parent = head
	end
	if head then
		GradeTag.add(head, show.grade, show.name, nil, over(figure, head, 2.2, 4.4), 160)
	end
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
	model:SetAttribute("Sits", f.sits)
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
local function go(f: Figure, way: { any }, look: any, delay: number?, sits: boolean?)
	local from = here(f)
	local points = { { x = from.x, y = from.y, z = from.z } }
	for _, p in way do
		table.insert(points, withHeight(p, f.site ~= nil and Site.contains(f.site, p)))
	end
	f.walk = Walk.new(points)
	f.startedAt = now() + (delay or 0)
	f.look = look
	f.sits = sits == true
	send(f)
end

-- The phone in the hand of somebody who takes pictures; it goes with the hand (client/world/Pose).
local function givePhone(figure: Model)
	local hand = figure:FindFirstChild(figure.Name .. "_RightHand")
	if not (hand and hand:IsA("BasePart")) then
		return
	end
	local tag = figure:FindFirstChild("NameTag", true)
	if tag then
		tag:Destroy()
	end
	local phone = Instance.new("Part")
	phone.Name = figure.Name .. "_Phone"
	phone.Size = Vector3.new(0.95, 0.52, 0.09)
	-- It lies slanted in the hand, so that it stands upright once the arm is lifted.
	phone.CFrame = figure:GetPivot() * CFrame.new(0.75, 1.7, 0) * CFrame.Angles(0.64, 0, 0)
	phone.Color = Color3.fromHex("#1B1A1D")
	phone.Material = Enum.Material.SmoothPlastic
	phone.Anchored = true
	phone.CanCollide = false
	phone.CanQuery = false
	phone.CanTouch = false
	phone.CastShadow = false
	phone.Parent = figure
end

local lastId = 0
local function nextId(): number
	lastId += 1
	return lastId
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
		if f.watches then
			givePhone(model)
			model:SetAttribute("Watches", f.watches)
		end
		model:SetAttribute("FigureId", f.id)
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

-- What it paid, for the screen of the player who got it (client/world/PayText). `PaidId` last: that is what the
-- screen listens to.
function ClientFigures.paid(f: Figure, userId: number, cash: number, reputation: number, remark: string)
	local model = f.model
	if model then
		model:SetAttribute("PaidTo", userId)
		model:SetAttribute("PaidCash", cash)
		model:SetAttribute("PaidReputation", reputation)
		model:SetAttribute("PaidRemark", remark)
		model:SetAttribute("PaidId", nextId())
	end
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
		site = nil,
		sits = false,
		look = { x = 0, z = -1 },
		pathId = 0,
		id = nextId(),
		watches = nil,
		gone = false,
		playing = false,
	}
	appear(f, npc, plays, show, leads)
	return f
end

-- Somebody who came to see `star` (a figure) and takes pictures of them. Walks like a client.
function ClientFigures.fan(plotIndex: number, npc: any, side: number, star: Figure): Figure
	local way = Route.approach(plotIndex, side)
	local f: Figure = {
		model = nil,
		frame = PlotBuilder.plotFrame(plotIndex),
		way = way,
		walk = Walk.new({ withHeight(way[1], false) }),
		startedAt = now(),
		site = nil,
		sits = false,
		look = { x = 0, z = -1 },
		pathId = 0,
		id = nextId(),
		watches = star.id,
		gone = false,
		playing = false,
	}
	appear(f, npc)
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
		site = nil,
		sits = false,
		look = look,
		pathId = 0,
		id = nextId(),
		watches = nil,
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

-- Whether it has been told to go somewhere and is not there yet.
function ClientFigures.isWalking(f: Figure): boolean
	return now() < ClientFigures.arrivesAt(f) - 0.05
end

-- Server time at which the figure reaches the end of its way.
function ClientFigures.arrivesAt(f: Figure): number
	return f.startedAt + f.walk.length / SPEED
end

-- `blocks`: what stands on the plot (Site.blocks).
function ClientFigures.toQueue(f: Figure, index: number, blocks: { any }, member: number?, delay: number?)
	local _, look = Route.queue(index, member)
	go(f, Route.toQueue(here(f), index, f.way, blocks, member), look, delay, true)
end

-- To a point outside the houses, looking the way `look` there.
function ClientFigures.toSpot(f: Figure, goal: any, look: any, blocks: { any }, delay: number?)
	f.site = nil
	go(f, Route.toPoint(here(f), goal, f.way, blocks), look, delay)
end

-- To its place in a studio that stands at `site`, on `spot` (clients/Stage). `items`: the gear there
-- (Layout.Placed). Called again when the gear moved.
function ClientFigures.toStudio(
	f: Figure,
	studio: any,
	site: any,
	blocks: { any },
	items: { any },
	spot: any,
	delay: number?
)
	local from = here(f)
	local inside = f.site ~= nil and f.site.id == site.id and Site.contains(site, from)
	local start = if inside then Site.toStudio(site, from) else nil
	local way = {}
	for _, p in Stage.way(studio, items, spot, start) do
		table.insert(way, Site.toPlot(site, p))
	end
	local finish = way[#way]
	f.site = site
	local last = f.walk.points[#f.walk.points]
	if inside and math.abs(last.x - finish.x) + math.abs(last.z - finish.z) < 0.1 then
		return -- still the right place
	end
	go(
		f,
		if inside then way else Route.toStudio(from, site, way, f.way, blocks),
		Layout.facing(spot.r + site.r),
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
function ClientFigures.leave(f: Figure, blocks: { any }, studio: any?, items: { any }?, delay: number?)
	if f.gone then
		return
	end
	f.gone = true
	ClientFigures.setPlaying(f, false)
	local from, site = here(f), f.site
	local inStudio = nil
	if studio and items and site and site.id == studio.id and Site.contains(site, from) then
		local door = { x = studio.size[1] / 2, z = Layout.WALL + 0.8 }
		local way = {}
		for _, p in Stage.way(studio, items, door, Site.toStudio(site, from)) do
			table.insert(way, Site.toPlot(site, p))
		end
		inStudio = { site = site, way = way }
	end
	go(f, Route.home(from, f.way, blocks, inStudio), { x = 0, z = 1 }, delay)
	if f.model then
		Debris:AddItem(f.model, f.walk.length / SPEED + (delay or 0) + 0.5)
	end
end

return ClientFigures
