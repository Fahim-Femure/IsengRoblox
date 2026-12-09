--!strict
-- Builds the M0 test room from blocks (PLAN.md step 8). Final art replaces this after M0 (ART.md).
-- Port parts carry attributes DeviceId, PortId, OwnerUserId so the client can raycast them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local portStylesModule =
	require(Shared:WaitForChild("config"):WaitForChild("portStyles") :: ModuleScript) :: any

local PORT_SIZE = 1
local RING_THICKNESS = 0.04

local RoomBuilder = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function makePart(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function addLabel(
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
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(0xFA, 0xF6, 0xEF)
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = gui
	gui.Parent = adornee
	return gui
end

-- One port marker: colour + shape per connector, light outline ring (ART.md §4).
local function makePort(port: any, cframe: CFrame, parent: Instance): BasePart
	local style = portStylesModule.styles[port.connector]
	local color = if style then rgb(style.color) else Color3.new(1, 1, 1)
	local shape = if style then style.shape else "block"

	local part: BasePart
	local size = Vector3.new(PORT_SIZE, PORT_SIZE, PORT_SIZE)
	if shape == "wedge" then
		local wedge = Instance.new("WedgePart")
		-- Turn the triangular face toward the player (-Z).
		wedge.CFrame = cframe * CFrame.Angles(0, math.rad(90), 0)
		wedge.Size = size
		part = wedge
	else
		local p = Instance.new("Part")
		p.Size = size
		if shape == "ball" then
			p.Shape = Enum.PartType.Ball
			p.CFrame = cframe
		elseif shape == "cylinder" then
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(PORT_SIZE * 1.2, PORT_SIZE * 0.8, PORT_SIZE * 0.8)
			p.CFrame = cframe
		elseif shape == "diamond" then
			p.CFrame = cframe * CFrame.Angles(0, 0, math.rad(45))
		else
			p.CFrame = cframe
		end
		part = p
	end
	part.Name = "Port_" .. port.id
	part.Anchored = true
	part.CanCollide = false
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic

	local ring = Instance.new("SelectionBox")
	ring.Name = "Ring"
	ring.Adornee = part
	ring.Color3 = rgb(portStylesModule.ringColor)
	ring.LineThickness = RING_THICKNESS
	ring.SurfaceTransparency = 1
	ring.Parent = part

	local attachment = Instance.new("Attachment")
	attachment.Name = "CableAttachment"
	attachment.Parent = part

	local styleLabel = if style then style.label else port.connector
	-- Hidden until the client selects this port or offers it as a target (keeps the rack readable).
	local portLabel = addLabel(part, port.label .. " · " .. styleLabel, 1.1, 0.7, 40)
	portLabel.Name = "PortLabel"
	portLabel.Enabled = false

	part.Parent = parent
	return part
end

export type BuiltRoom = {
	folder: Folder,
	portParts: { [string]: BasePart }, -- key "deviceId/portId"
	startCFrame: CFrame,
}

function RoomBuilder.portKey(deviceId: string, portId: string): string
	return deviceId .. "/" .. portId
end

function RoomBuilder.build(
	owner: Player,
	origin: Vector3,
	layout: any,
	catalog: any,
	parent: Instance
): BuiltRoom
	local folder = Instance.new("Folder")
	folder.Name = tostring(owner.UserId)
	folder:SetAttribute("OwnerUserId", owner.UserId)

	local fs = layout.floorSize
	makePart(
		"Floor",
		Vector3.new(fs[1], fs[2], fs[3]),
		CFrame.new(origin - Vector3.new(0, fs[2] / 2, 0)),
		rgb(layout.floorColor),
		folder
	)

	local portParts: { [string]: BasePart } = {}

	for _, device in layout.devices do
		local def = catalog.devices[device.defId]
		assert(def, "RoomBuilder: unknown device def " .. device.defId)

		local model = Instance.new("Model")
		model.Name = device.id
		model:SetAttribute("DeviceId", device.id)
		-- Stream each device as one unit so its body and ports arrive together.
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model.Parent = folder

		local size = Vector3.new(device.size[1], device.size[2], device.size[3])
		local baseY = origin.Y + device.elevation
		local center =
			Vector3.new(origin.X + device.position[1], baseY + size.Y / 2, origin.Z + device.position[2])

		if device.elevation > 0 then
			makePart(
				"Table",
				Vector3.new(size.X + 1, device.elevation, size.Z + 1),
				CFrame.new(center.X, origin.Y + device.elevation / 2, center.Z),
				Color3.fromRGB(0x6B, 0x4E, 0x37),
				model
			)
		end

		local body = makePart("Body", size, CFrame.new(center), rgb(device.color), model)
		model.PrimaryPart = body
		addLabel(body, def.displayName, size.Y / 2 + 1.2, 1, 60)

		-- Ports in a row along the front face (-Z), near the bottom of tall bodies.
		local ports = def.ports
		local portY = baseY + math.min(size.Y / 2, 1.2)
		local frontZ = center.Z - size.Z / 2 - PORT_SIZE / 2
		for index, port in ports do
			local x = center.X - size.X / 2 + (index - 0.5) * size.X / #ports
			local part = makePort(port, CFrame.new(x, portY, frontZ), model)
			part:SetAttribute("DeviceId", device.id)
			part:SetAttribute("PortId", port.id)
			part:SetAttribute("OwnerUserId", owner.UserId)
			portParts[RoomBuilder.portKey(device.id, port.id)] = part
		end
	end

	local ps = layout.playerStart
	local startPos = origin + Vector3.new(ps[1], ps[2], ps[3])
	local startCFrame = CFrame.lookAt(startPos, startPos + Vector3.new(0, 0, 1))

	folder.Parent = parent
	return { folder = folder, portParts = portParts, startCFrame = startCFrame }
end

return RoomBuilder
