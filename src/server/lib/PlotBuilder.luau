--!strict
-- Builds one player's plot as a greybox from config (MAP.md §7, D24-D25, D27 K6): reserved land,
-- owned stage land, zones, unlocked studios with their rack slots and placed items, and a fenced
-- "for sale" lot for the next studio. Final modular art replaces the blocks later (ART.md).
--
-- Plot frame: local x along the street (0..260), local z away from the street (0..88).
-- Devices face the promenade (local -Z), so ports face a player standing in front of them.
-- Attributes for the client: ports carry StudioId/DeviceId/PortId, slot pads StudioId/SlotId/SlotKind,
-- placed items StudioId/SlotId/ItemId; every part carries OwnerUserId on the plot folder.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local portStyles = require(config:WaitForChild("portStyles") :: ModuleScript) :: any
local plotConfig = require(config:WaitForChild("plot") :: ModuleScript) :: any
local visuals = require(config:WaitForChild("deviceVisuals") :: ModuleScript) :: any
local Inventory = require(Shared:WaitForChild("studio"):WaitForChild("Inventory") :: ModuleScript) :: any

local PORT_SIZE = 1
local RING_THICKNESS = 0.04
local WALL_HEIGHT = 9
local LOW_WALL = 3
local DOOR_WIDTH = 8
local WALL_THICK = 0.6
local STREET_HALF = 12 -- street is 24 wide, centred on world z = 0

local CREAM = Color3.fromRGB(0xFA, 0xF6, 0xEF)

local PlotBuilder = {}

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

-- One port marker: colour + shape per connector and a light outline ring (ART.md §4).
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
	local ring = Instance.new("SelectionBox")
	ring.Name = "Ring"
	ring.Adornee = p
	ring.Color3 = rgb(portStyles.ringColor)
	ring.LineThickness = RING_THICKNESS
	ring.SurfaceTransparency = 1
	ring.Parent = p
	local attachment = Instance.new("Attachment")
	attachment.Name = "CableAttachment"
	attachment.Parent = p
	local styleLabel = if style then style.label else port.connector
	local portLabel = label(p, port.label .. " · " .. styleLabel, 1.1, 0.7, 40)
	portLabel.Name = "PortLabel"
	portLabel.Enabled = false -- shown by the client only while highlighted
	p.Parent = parent
	return p
end

function PlotBuilder.portKey(studioId: string, deviceId: string, portId: string): string
	return studioId .. "/" .. deviceId .. "/" .. portId
end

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

-- Builds the shared street once per server.
function PlotBuilder.buildStreet(parent: Instance)
	local w, gap = plotConfig.size[1], plotConfig.plotGap
	local length = 3 * w + 2 * gap + 120
	part(
		"Street",
		Vector3.new(length, 0.2, STREET_HALF * 2),
		CFrame.new(0, 0.1, 0),
		Color3.fromRGB(0x4A, 0x48, 0x50),
		parent
	)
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

local function buildZones(frame: CFrame, folder: Folder, stage: number)
	local depth = plotConfig.size[2]
	-- reserved land (whole plot) and owned land (this stage)
	boxIn(
		frame,
		"ReservedLand",
		0,
		0,
		0,
		plotConfig.size[1],
		0.15,
		depth,
		Color3.fromRGB(0x8E, 0x8A, 0x80),
		folder
	)
	local land = plotConfig.stages[stage]
	boxIn(
		frame,
		"OwnedLand",
		land.xMin,
		0.15,
		0,
		land.xMax,
		0.3,
		depth,
		Color3.fromRGB(0xA9, 0x8E, 0x6C),
		folder
	)
	local z = plotConfig.zones
	local function zone(name: string, zoneDef: any, color: Color3, text: string?)
		local x0, z0 = zoneDef.position[1], zoneDef.position[2]
		local p =
			boxIn(frame, name, x0, 0.3, z0, x0 + zoneDef.size[1], 0.45, z0 + zoneDef.size[2], color, folder)
		if text then
			label(p, text, 2, 1.2, 120)
		end
		return p
	end
	-- the promenade and front yard follow the owned land only
	local fy, pr = z.frontYard, z.promenade
	boxIn(
		frame,
		"FrontYard",
		land.xMin,
		0.3,
		fy.position[2],
		land.xMax,
		0.4,
		fy.position[2] + fy.size[2],
		Color3.fromRGB(0x9C, 0xB0, 0x7C),
		folder
	)
	boxIn(
		frame,
		"Promenade",
		land.xMin,
		0.3,
		pr.position[2],
		land.xMax,
		0.45,
		pr.position[2] + pr.size[2],
		Color3.fromRGB(0xD8, 0xCF, 0xBE),
		folder
	)
	zone("MythicSlot", z.mythicSlot, Color3.fromRGB(0x7A, 0x9E, 0xB8), "Mythic display")
	zone("Spawn", z.spawn, Color3.fromRGB(0xE8, 0xB0, 0x3A), nil)
	zone("Lobby", z.lobby, Color3.fromRGB(0xC9, 0xB8, 0x9C), "Lobby")
	local shop = zone("ShopCounter", z.shop, Color3.fromRGB(0x5C, 0x8F, 0x6A), "Shop")
	shop.Name = "ShopCounter"
end

local function buildItem(frame: CFrame, studioId: string, slot: any, placed: any, def: any, folder: Instance)
	local v = visuals[placed.defId] or { size = { 2, 2, 2 }, elevation = 0, color = { 200, 200, 200 } }
	local model = Instance.new("Model")
	model.Name = placed.itemId
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("StudioId", studioId)
	model:SetAttribute("SlotId", slot.id)
	model:SetAttribute("ItemId", placed.itemId)
	model.Parent = folder
	local sx, sy, sz = v.size[1], v.size[2], v.size[3]
	local base = 0.65 + v.elevation -- studio floor top + table height
	local x, z = slot.position[1], slot.position[2]
	if v.elevation > 0 and def then
		boxIn(
			frame,
			"Table",
			x - sx / 2 - 0.5,
			0.65,
			z - sz / 2 - 0.5,
			x + sx / 2 + 0.5,
			base,
			z + sz / 2 + 0.5,
			Color3.fromRGB(0x6B, 0x4E, 0x37),
			model
		)
	end
	local body = boxIn(
		frame,
		"Body",
		x - sx / 2,
		base,
		z - sz / 2,
		x + sx / 2,
		base + sy,
		z + sz / 2,
		rgb(v.color),
		model
	)
	body:SetAttribute("StudioId", studioId)
	body:SetAttribute("SlotId", slot.id)
	body:SetAttribute("ItemId", placed.itemId)
	model.PrimaryPart = body
	label(body, if def then def.displayName else placed.defId, sy / 2 + 1.2, 1, 60)
	if not def then
		return -- decor: no ports
	end
	local portY = base + math.min(sy / 2, 1.2)
	local frontZ = z - sz / 2 - PORT_SIZE / 2
	for index, port in def.ports do
		local px = x - sx / 2 + (index - 0.5) * sx / #def.ports
		local p = makePort(port, frame * CFrame.new(px, portY, frontZ), model)
		p:SetAttribute("StudioId", studioId)
		p:SetAttribute("DeviceId", placed.itemId)
		p:SetAttribute("PortId", port.id)
	end
end

local function buildStudio(frame: CFrame, studio: any, data: any, ctx: any, parent: Instance)
	local place = plotConfig.studios[studio.id]
	local ox, oz = place.position[1], place.position[2]
	local w, d = studio.size[1], studio.size[2]
	local sframe = frame * CFrame.new(ox, 0, oz) -- studio local: x 0..w, z 0..d, front (z = 0) faces the promenade
	local folder = Instance.new("Folder")
	folder.Name = studio.id
	folder:SetAttribute("StudioId", studio.id)
	folder.Parent = parent
	local wall = Color3.fromRGB(0xE6, 0xDD, 0xCE)
	local floor =
		boxIn(sframe, "StudioFloor", 0, 0.45, 0, w, 0.65, d, Color3.fromRGB(0x8A, 0x6E, 0x52), folder)
	floor:SetAttribute("StudioId", studio.id)
	label(floor, studio.displayName, 12, 2, 150)
	-- back and side walls full height; front wall low with a door gap (MAP.md §7.3, no roof)
	boxIn(sframe, "WallBack", 0, 0.65, d - WALL_THICK, w, WALL_HEIGHT, d, wall, folder)
	boxIn(sframe, "WallLeft", 0, 0.65, 0, WALL_THICK, WALL_HEIGHT, d, wall, folder)
	boxIn(sframe, "WallRight", w - WALL_THICK, 0.65, 0, w, WALL_HEIGHT, d, wall, folder)
	local doorX0, doorX1 = w / 2 - DOOR_WIDTH / 2, w / 2 + DOOR_WIDTH / 2
	boxIn(sframe, "WallFrontLeft", 0, 0.65, 0, doorX0, LOW_WALL, WALL_THICK, wall, folder)
	boxIn(sframe, "WallFrontRight", doorX1, 0.65, 0, w, LOW_WALL, WALL_THICK, wall, folder)

	local placedBySlot: { [string]: any } = {}
	for _, p in Inventory.placedIn(data.inventory, studio.id) do
		placedBySlot[p.slotId] = p
	end
	for _, slot in studio.slots do
		local placed = placedBySlot[slot.id]
		if placed then
			buildItem(sframe, studio.id, slot, placed, ctx.catalog.devices[placed.defId], folder)
		else
			local x, z = slot.position[1], slot.position[2]
			local pad = boxIn(
				sframe,
				"SlotPad_" .. slot.id,
				x - 1,
				0.65,
				z - 1,
				x + 1,
				0.8,
				z + 1,
				Color3.fromRGB(0xCF, 0xC6, 0xB4),
				folder
			)
			pad.CanCollide = false
			pad.Transparency = 0.2
			pad:SetAttribute("StudioId", studio.id)
			pad:SetAttribute("SlotId", slot.id)
			pad:SetAttribute("SlotKind", slot.kind)
			label(pad, "+ " .. slot.kind, 1.2, 0.6, 30)
		end
	end
end

local function buildForSale(frame: CFrame, studio: any, parent: Instance)
	local place = plotConfig.studios[studio.id]
	if not place then
		return
	end
	local ox, oz = place.position[1], place.position[2]
	local w, d = studio.size[1], studio.size[2]
	local sframe = frame * CFrame.new(ox, 0, oz)
	local folder = Instance.new("Folder")
	folder.Name = "ForSale_" .. studio.id
	folder.Parent = parent
	local fence = Color3.fromRGB(0x6B, 0x5A, 0x48)
	boxIn(sframe, "Fence", 0, 0.3, 0, w, 2.5, 0.3, fence, folder)
	boxIn(sframe, "Fence", 0, 0.3, d - 0.3, w, 2.5, d, fence, folder)
	boxIn(sframe, "Fence", 0, 0.3, 0, 0.3, 2.5, d, fence, folder)
	boxIn(sframe, "Fence", w - 0.3, 0.3, 0, w, 2.5, d, fence, folder)
	local sign = boxIn(
		sframe,
		"SaleSign",
		w / 2 - 3,
		0.3,
		1,
		w / 2 + 3,
		5,
		1.4,
		Color3.fromRGB(0xD9, 0x4A, 0x3A),
		folder
	)
	label(
		sign,
		string.format(
			"FOR SALE · %s · %d Cash · rep %d",
			studio.displayName,
			studio.price,
			studio.minReputation
		),
		3.5,
		2.2,
		150
	)
end

export type Built = {
	folder: Folder,
	spawnCFrame: CFrame,
}

-- (Re)builds the whole plot for `owner` into `parent`. Replaces an existing folder of the same name.
function PlotBuilder.build(owner: Player, index: number, data: any, ctx: any, parent: Instance): Built
	local existing = parent:FindFirstChild(tostring(owner.UserId))
	if existing then
		existing:Destroy()
	end
	local frame = PlotBuilder.plotFrame(index)
	local folder = Instance.new("Folder")
	folder.Name = tostring(owner.UserId)
	folder:SetAttribute("OwnerUserId", owner.UserId)
	folder:SetAttribute("PlotIndex", index)

	local stage = ownedStage(data, ctx)
	buildZones(frame, folder, stage)
	local studiosFolder = Instance.new("Folder")
	studiosFolder.Name = "Studios"
	studiosFolder.Parent = folder
	local nextLocked: any = nil
	for _, studio in ctx.studios do
		local s = data.studios[studio.id]
		if s and s.unlocked then
			buildStudio(frame, studio, data, ctx, studiosFolder)
		elseif studio.stage == stage + 1 then
			nextLocked = studio
		end
	end
	if nextLocked then
		buildForSale(frame, nextLocked, folder)
	end

	local sp = plotConfig.zones.spawn
	local spawnPos = frame * Vector3.new(sp.position[1] + sp.size[1] / 2, 4, sp.position[2] + sp.size[2] / 2)
	local lookAt = frame * Vector3.new(sp.position[1] + sp.size[1] / 2, 4, 80)
	folder.Parent = parent
	return { folder = folder, spawnCFrame = CFrame.lookAt(spawnPos, lookAt) }
end

return PlotBuilder
