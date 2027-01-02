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
	song: Song?,
}

-- What a client plays while their session runs, for everybody who can hear it (client/world/Music): which song
-- (sound/Songs.of), since when (server time), and how good their signal is, 0 to 1.
export type Song = { id: string, at: number, share: number }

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

-- What the signs of somebody in a special band hang on: a part over their hat, which goes with the body and cannot be seen.
-- Roblox draws no sign of a part that is hidden behind others, and under all they wear their chest and their head are.
local function signOf(figure: Model): BasePart?
	local top = figure:GetAttribute(BandArt.TOP)
	if typeof(top) ~= "number" then
		return nil
	end
	local sign = Instance.new("Part")
	sign.Name = figure.Name .. "_Tag"
	sign.Size = Vector3.new(0.2, 0.2, 0.2)
	sign.CFrame = figure:GetPivot() * CFrame.new(0, top, 0)
	sign.Transparency = 1
	sign.Anchored = true
	sign.CanCollide = false
	sign.CanQuery = false
	sign.CanTouch = false
	sign.CastShadow = false
	sign.Parent = figure
	return sign
end

local function nameTag(figure: Model, name: string)
	local sign = signOf(figure)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(4, 0.9)
	gui.StudsOffsetWorldSpace = Vector3.new(0, if sign then 0.6 else 3.4, 0)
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
	gui.Parent = sign or figure:FindFirstChild(figure.Name .. "_UpperTorso") or figure
end

-- A light that goes with the figure (NpcController moves every part of the model).
local function glow(
	figure: Model,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	at: CFrame,
	transparency: number,
	tint: Color3
): Part
	local part = Instance.new("Part")
	part.Name = figure.Name .. "_" .. name
	part.Shape = shape
	part.Size = size
	part.CFrame = figure:GetPivot() * at
	part.Material = Enum.Material.Neon
	part.Color = tint
	part.Transparency = transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = figure
	return part
end

local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder lies along its X

-- The light on the ground, in the very colour of the plate (ui/Neon): more of it the rarer the band is (config/bands).
local function floor(figure: Model, grade: any)
	local tint = Neon.color(Color3.fromHex(grade.color))
	for i, disc in grade.floor.discs do
		local high, wide = 0.14 - i * 0.02, disc[1] * 2
		local part = glow(
			figure,
			"Ring",
			Enum.PartType.Cylinder,
			Vector3.new(high, wide, wide),
			CFrame.new(0, high / 2, 0) * UPRIGHT,
			disc[2],
			tint
		)
		if i == 1 and grade.floor.sparks > 0 then
			part:SetAttribute(
				BandArt.LIVE,
				"spark " .. grade.floor.sparks .. " " .. string.sub(grade.color, 2)
			)
		end
	end
	for _, ring in grade.floor.rings do
		for i = 1, ring.n do
			local stroke = glow(
				figure,
				"Ring",
				Enum.PartType.Block,
				Vector3.new(ring.long, 0.1, 0.14),
				CFrame.Angles(0, 2 * math.pi * i / ring.n, 0) * CFrame.new(0, 0.06, -ring.r),
				0.1,
				tint
			)
			stroke:SetAttribute(BandArt.LIVE, "spin 0 0 0 0 1 0 " .. ring.speed)
		end
	end
end

-- The light on the ground for everyone in a special band; over the one who speaks for it also a plate with the grade, as
-- colour and as a word (D17), and the band's name. They have colours of their own (D75), so nothing shines through them or
-- onto them.
local function decorate(figure: Model, show: Show, leads: boolean)
	floor(figure, show.grade)
	figure:SetAttribute(BandArt.COUNT, #figure:GetChildren())
	local sign = figure:FindFirstChild(figure.Name .. "_Tag")
	if leads and sign then
		GradeTag.add(sign, show.grade, show.name, nil, 2.2, 160)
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

local function sing(f: Figure)
	local model, song = f.model, f.song
	if model and song then
		model:SetAttribute("SongAt", song.at)
		model:SetAttribute("SongShare", song.share)
		model:SetAttribute("Song", song.id)
	end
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
		sing(f)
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

-- It is the one whose song is heard. Called again when the signal changes: the song goes on.
function ClientFigures.setSong(f: Figure, id: string, share: number)
	local song = f.song
	if song and song.id == id then
		if song.share == share then
			return
		end
		song.share = share
	else
		f.song = { id = id, at = now(), share = share }
	end
	sing(f)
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
