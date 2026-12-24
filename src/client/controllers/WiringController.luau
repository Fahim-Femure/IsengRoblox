--!strict
-- Drag a cable from port to port, or tap one port and then the other (GDD 3.5), per studio on the
-- player's plot (M1). The player walks around as usual; the rack view is a close-up for wiring.
-- Also routes taps on slot pads and placed items to PlacementController. Renders server state and
-- sends intents; a local mirror graph per studio only predicts which ports fit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local signal = Shared:WaitForChild("signal")
local config = Shared:WaitForChild("config")

local CablePath = require(signal:WaitForChild("CablePath") :: ModuleScript) :: any
local Catalog = require(signal:WaitForChild("Catalog") :: ModuleScript) :: any
local Graph = require(signal:WaitForChild("Graph") :: ModuleScript) :: any
local Rules = require(signal:WaitForChild("Rules") :: ModuleScript) :: any
local archetypeList = require(config:WaitForChild("archetypes") :: ModuleScript) :: any
local messages = require(config:WaitForChild("messages") :: ModuleScript) :: any
local portStyles = require(config:WaitForChild("portStyles") :: ModuleScript) :: any
local studioList = require(config:WaitForChild("studios") :: ModuleScript) :: any

local world = script.Parent.Parent:WaitForChild("world")
local CableMesh = require(world:WaitForChild("CableMesh") :: ModuleScript) :: any
local CameraAim = require(world:WaitForChild("CameraAim") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local TAP_MAX_MOVE = 12 -- px; more is a drag (of a cable or of the camera), not a tap
-- px around a port that still count as the port
local SNAP_MOUSE = 26
local SNAP_TOUCH = 40
local SNAP_ON_DEVICE = 16 -- pointing at a device itself, with no cable in hand, opens the device
local MAX_REACH = 150 -- studs from the camera
local ARRIVE_DISTANCE = 60 -- studs from the first studio: the character is on its plot
local ARRIVE_TRIES = 200 -- times 0.1 s; loading a save can take a while
local ARRIVE_SECONDS = 0.4 -- for the server's move to reach this client
local FOLLOW_SECONDS = 0.25 -- how often the HUD checks which studio the player is in

-- Rack view, in studs above the studio floor and in front of a slot's centre.
local EYE_HEIGHT = 14.5
local PORT_HEIGHT = 0.6
local PORT_FRONT = 1
local PORT_CLEARANCE = 11 -- screen pixels between a source port's centre and the wiring bar

local SELECTED = Color3.fromRGB(0xFA, 0xF6, 0xEF)
local FITS = Color3.fromRGB(0x5C, 0xC0, 0x6A)
local FITS_WARN = Color3.fromRGB(0xE8, 0xB0, 0x3A)

type PortRef = { deviceId: string, portId: string }

local WiringController = {}

local player = Players.LocalPlayer
local catalog: any
local archetypes: { [string]: any } = {}
local remotes: Folder
local plotFolder: Folder?
local cableFolder: Folder
local premium = false

local mirrors: { [string]: any } = {} -- studioId -> mirror graph
local snaps: { [string]: any } = {} -- studioId -> last snapshot
local activeStudio = "garage_booth"
local selected: PortRef? = nil
local selectedStudio: string? = nil

-- Port parts by "studio/device/port", kept current as parts stream in and out.
local portParts: { [string]: BasePart } = {}
local onPortsChanged: (() -> ())? = nil

local function key(studioId: string, ref: PortRef): string
	return studioId .. "/" .. ref.deviceId .. "/" .. ref.portId
end

local function portKeyOf(inst: Instance): string?
	if not inst:IsA("BasePart") then
		return nil
	end
	local s, d, p = inst:GetAttribute("StudioId"), inst:GetAttribute("DeviceId"), inst:GetAttribute("PortId")
	if typeof(s) == "string" and typeof(d) == "string" and typeof(p) == "string" then
		return s .. "/" .. d .. "/" .. p
	end
	return nil
end

local function addPort(inst: Instance)
	local k = portKeyOf(inst)
	if k then
		portParts[k] = inst :: BasePart
		if onPortsChanged then
			onPortsChanged()
		end
	end
end

local function indexPlot(folder: Folder)
	plotFolder = folder
	table.clear(portParts)
	for _, inst in folder:GetDescendants() do
		addPort(inst)
	end
	folder.DescendantAdded:Connect(addPort)
	folder.DescendantRemoving:Connect(function(inst)
		local k = portKeyOf(inst)
		if k and portParts[k] == inst then
			portParts[k] = nil
		end
	end)
end

local function mirrorOf(studioId: string): any
	return mirrors[studioId] or Graph.new(catalog)
end

local function describe(studioId: string, ref: PortRef): string
	local mirror = mirrorOf(studioId)
	local def = Graph.getDef(mirror, ref.deviceId)
	local port = Graph.getPort(mirror, ref)
	if def and port then
		return def.displayName .. " " .. port.label
	end
	return ref.portId
end

-- The owned cable for a pair of ports: matching connectors, preferring the chosen tier.
local function cableFor(studioId: string, a: PortRef, b: PortRef): string?
	local mirror = mirrorOf(studioId)
	local pa, pb = Graph.getPort(mirror, a), Graph.getPort(mirror, b)
	if not (pa and pb) then
		return nil
	end
	local wantTier = if premium then 2 else 1
	local fallback: string? = nil
	for id, cable in catalog.cables do
		if StateController.ownsCable(id) then
			local fits = (cable.connectorA == pa.connector and cable.connectorB == pb.connector)
				or (cable.connectorB == pa.connector and cable.connectorA == pb.connector)
			if fits then
				if cable.tier == wantTier then
					return id
				end
				fallback = fallback or id
			end
		end
	end
	return fallback
end

local function ownsPremium(): boolean
	for id, cable in catalog.cables do
		if cable.tier >= 2 and StateController.ownsCable(id) then
			return true
		end
	end
	return false
end

local function predict(studioId: string, a: PortRef, b: PortRef): (any?, string?)
	local cableId = cableFor(studioId, a, b)
	if not cableId then
		return nil, nil
	end
	local mirror = mirrorOf(studioId)
	local from, to = Rules.orient(mirror, a, b)
	return Rules.check(mirror, from, to, cableId), cableId
end

-- Highlights ---------------------------------------------------------------------

local function setBox(part: BasePart, color: Color3?)
	local label = part:FindFirstChild("PortLabel")
	if label and label:IsA("BillboardGui") then
		label.Enabled = color ~= nil
	end
	local box = part:FindFirstChild("Candidate")
	if color == nil then
		if box then
			box:Destroy()
		end
		return
	end
	if not box then
		local b = Instance.new("SelectionBox")
		b.Name = "Candidate"
		b.Adornee = part
		b.LineThickness = 0.09
		b.SurfaceTransparency = 0.75
		b.Parent = part
		box = b
	end
	local sel = box :: SelectionBox
	sel.Color3 = color
	sel.SurfaceColor3 = color
end

local function clearCandidates()
	for _, p in portParts do
		setBox(p, nil)
	end
end

local function showCandidates(studioId: string, from: PortRef)
	clearCandidates()
	local prefix = studioId .. "/"
	for k, p in portParts do
		if string.sub(k, 1, #prefix) == prefix then
			local d, port = p:GetAttribute("DeviceId") :: string, p:GetAttribute("PortId") :: string
			if d == from.deviceId and port == from.portId then
				setBox(p, SELECTED)
			else
				local check = predict(studioId, from, { deviceId = d, portId = port })
				if check and check.ok then
					setBox(p, if #check.warnings > 0 then FITS_WARN else FITS)
				end
			end
		end
	end
end

-- Cables ------------------------------------------------------------------------

local CABLE_RADIUS = { 0.085, 0.11 } -- by cable tier: premium cables are thicker
local FLOOR_GAP = 0.03 -- the floor models stand out this much from the floor block

local studioFloor: (studioId: string) -> BasePart?

local function jacketColor(connector: string?): Color3
	local style = connector and portStyles.styles[connector]
	local c = if style then style.color else { 60, 60, 60 }
	return Color3.fromRGB(c[1], c[2], c[3]):Lerp(Color3.new(0, 0, 0), 0.12)
end

local function connectorOf(studioId: string, ref: PortRef): string?
	local port = Graph.getPort(mirrorOf(studioId), ref)
	return if port then port.connector else nil
end

-- Points of a cable plugged into two ports, and its plugs set into them.
local function plugIn(
	floor: BasePart,
	radius: number,
	slack: number,
	a: BasePart,
	plugA: PVInstance,
	b: BasePart,
	plugB: PVInstance
): { any }
	local out = floor.CFrame.LookVector -- every port faces the street
	local y = floor.Position.Y + floor.Size.Y / 2 + FLOOR_GAP + radius
	local dir = CableMesh.toPoint(out)
	return CablePath.plugged(
		CableMesh.toPoint(CableMesh.plugInto(plugA, a.Position, out)),
		dir,
		CableMesh.toPoint(CableMesh.plugInto(plugB, b.Position, out)),
		dir,
		y,
		slack
	)
end

local function redrawCables()
	cableFolder:ClearAllChildren()
	for studioId, mirror in mirrors do
		local floor = studioFloor(studioId)
		for index, conn in mirror.connections do
			local a, b = portParts[key(studioId, conn.from)], portParts[key(studioId, conn.to)]
			if floor and a and b then
				local connector = connectorOf(studioId, conn.from) or ""
				local cable = catalog.cables[conn.cableId]
				local radius = CABLE_RADIUS[if cable then cable.tier else 1] or CABLE_RADIUS[1]
				-- Spread the cables over the floor, alternating left and right.
				local slack = (0.4 + 0.35 * (index % 4)) * (if index % 2 == 0 then 1 else -1)
				local plugA = CableMesh.plug(connector, cableFolder)
				local plugB = CableMesh.plug(connector, cableFolder)
				local points = plugIn(floor, radius, slack, a, plugA, b, plugB)
				CableMesh.tube(cableFolder).draw(points, jacketColor(connector), radius)
			end
		end
	end
end

-- State ------------------------------------------------------------------------

-- Where a required device stands on its way to the speaker (HudView.ItemStatus).
local function statusOf(item: any): string
	if item.deviceId == nil then
		local state = StateController.get()
		for _, owned in if state then state.items else {} do
			if owned.defId == item.defId and owned.slot == nil then
				return "place"
			end
		end
		return "missing"
	elseif item.complete then
		return "live"
	elseif item.breakReason == "NO_POWER" then
		return "power"
	elseif item.breakReason == "DEAD_END" or (item.breakAt and item.breakAt.deviceId ~= item.deviceId) then
		return "output" -- plugged in, but the signal stops at a later device
	end
	return "plug"
end

local function outConnector(def: any): string?
	for _, port in def.ports do
		if port.direction == "out" then
			return port.connector
		end
	end
	return nil
end

local function showHud(studioId: string)
	local snap = snaps[studioId]
	local archetype = snap and archetypes[snap.archetypeId]
	if not archetype then
		return
	end
	local lines = {}
	for _, item in snap.items do
		local def = catalog.devices[item.defId]
		table.insert(lines, {
			defId = item.defId,
			name = if def then def.displayName else item.defId,
			status = statusOf(item),
			connector = if def then outConnector(def) else nil,
		})
	end
	HudController.setCard({
		studioId = studioId,
		archetypeId = archetype.id,
		archetypeName = archetype.displayName,
		score = snap.signalScore,
		goal = archetype.targetSignal,
		lines = lines,
	})
end

local function applySnapshot(studioId: any, snap: any)
	if typeof(studioId) ~= "string" or typeof(snap) ~= "table" then
		return
	end
	snaps[studioId] = snap
	local mirror = Graph.new(catalog)
	for _, device in snap.devices do
		Graph.addDevice(mirror, device.id, device.defId)
	end
	for _, conn in snap.connections do
		Graph.addConnection(mirror, conn)
	end
	mirrors[studioId] = mirror
	if studioId == activeStudio then
		showHud(studioId)
	end
	redrawCables()
	local result = snap.result
	if result then
		if not result.ok then
			HudController.showMessage(messages.errors[result.errors[1]] or "Can't connect that.", "error")
		elseif #result.warnings > 0 then
			HudController.showMessage(messages.warnings[result.warnings[1]] or "Connected.", "warn")
		else
			HudController.showMessage("Connected!", "success")
		end
	end
end

local function hintText(studioId: string, hint: any): (string, PortRef?, PortRef?)
	if hint.kind == "CONNECT" then
		local cable = catalog.cables[cableFor(studioId, hint.from, hint.to) or hint.cableId]
		return string.format(
			"Connect %s to %s (%s)",
			describe(studioId, hint.from),
			describe(studioId, hint.to),
			if cable then cable.displayName else hint.cableId
		),
			hint.from,
			hint.to
	elseif hint.kind == "POWER" then
		local def = Graph.getDef(mirrorOf(studioId), hint.deviceId)
		return "Plug " .. (if def then def.displayName else "it") .. " into the power strip",
			hint.from,
			hint.to
	elseif hint.kind == "MISSING_DEVICE" then
		local def = catalog.devices[hint.defId]
		return "You need a " .. (if def then def.displayName else hint.defId) .. ". Buy it in the Shop.",
			nil,
			nil
	elseif hint.kind == "NO_TARGET" then
		return "No free input fits " .. describe(studioId, hint.from) .. ". Unplug something first.",
			hint.from,
			nil
	elseif hint.kind == "NO_POWER_SOCKET" then
		return "No free power socket.", nil, nil
	end
	return "All set! The client can start playing.", nil, nil
end

local function onHint(studioId: any, hint: any)
	if typeof(studioId) ~= "string" or typeof(hint) ~= "table" then
		return
	end
	local text, from, to = hintText(studioId, hint)
	HudController.showMessage(text, if hint.kind == "DONE" then "success" else "info")
	selected, selectedStudio = nil, nil
	clearCandidates()
	for _, ref in { from, to } do
		local p = ref and portParts[key(studioId, ref)]
		if p then
			setBox(p, SELECTED)
		end
	end
end

-- Views -------------------------------------------------------------------------
-- Walking: the usual follow camera behind the player's character. Rack view: a fixed close-up from
-- the active studio's open front (GDD 10.2) with the character see-through; moving ends it.

local rackView = false

local ghosted: Model? = nil

-- See-through while the close-up is on. Only undone after it was done: in first person Roblox hides
-- the character the same way, and that must stay.
local function setCharacterGhost(ghost: boolean)
	local character = player.Character
	if not character or (not ghost and ghosted ~= character) then
		return
	end
	ghosted = if ghost then character else nil
	for _, inst in character:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.LocalTransparencyModifier = if ghost then 0.75 else 0
		end
	end
end

function studioFloor(studioId: string): BasePart?
	local studios = plotFolder and plotFolder:FindFirstChild("Studios")
	local folder = studios and studios:FindFirstChild(studioId)
	local floor = folder and folder:FindFirstChild("StudioFloor")
	return if floor and floor:IsA("BasePart") then floor else nil
end

-- How far down the rack camera looks on a phone: far enough to lift the source row's ports, the row
-- nearest to the camera, just clear of the wiring bar. The rack row then lands below the banners.
local function phonePitch(camera: Camera, studioId: string, depth: number, eyeZ: number): number
	local rowZ = depth / 2
	for _, studio in studioList do
		if studio.id == studioId then
			for _, slot in studio.slots do
				if slot.kind == "source" then
					rowZ = math.min(rowZ, slot.position[2] - depth / 2 - PORT_FRONT)
				end
			end
		end
	end
	-- The camera itself says how far below its centre that pixel looks: ViewportSize leaves out the
	-- system bars of some phones, but the picture does not.
	local rowY = HudController.wiringTop() - PORT_CLEARANCE
	local ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, rowY)
	local look = camera.CFrame:VectorToObjectSpace(ray.Direction)
	return math.atan2(EYE_HEIGHT - PORT_HEIGHT, rowZ - eyeZ) - math.atan2(-look.Y, -look.Z)
end

-- How far to move the rack camera sideways on a phone, so the room sits in the middle of the space
-- between the card and the keys. `distance`: from the camera to the rack row.
local function phoneShift(camera: Camera, distance: number): number
	local center = camera.ViewportSize / 2
	local ray = camera:ViewportPointToRay(center.X + HudController.freeOffset(), center.Y)
	local look = camera.CFrame:VectorToObjectSpace(ray.Direction)
	return -distance * look.X / -look.Z
end

local function applyView()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local floor = studioFloor(activeStudio)
	if rackView and floor then
		local depth = floor.Size.Z
		-- High enough to see the power strip's sockets over a mic stand in the source row.
		local eyeZ = -depth / 2 + 3
		local eye = floor.CFrame * Vector3.new(0, EYE_HEIGHT, eyeZ)
		local targetZ = depth / 4
		local aim = 1.5 -- the rack row
		local shift = 0
		local onPhone = camera.ViewportSize.Y < 500
		if onPhone then
			aim = EYE_HEIGHT - math.tan(phonePitch(camera, activeStudio, depth, eyeZ)) * (targetZ - eyeZ)
		end
		local target = floor.CFrame * Vector3.new(0, aim, targetZ)
		if onPhone then
			shift = phoneShift(camera, (target - eye).Magnitude)
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(eye, target) * CFrame.new(shift, 0, 0)
	else
		camera.CameraType = Enum.CameraType.Custom
	end
	setCharacterGhost(rackView and floor ~= nil)
	HudController.setRackControls(rackView and floor ~= nil)
	HudController.setView(if rackView then "Walk" else "Wire") -- the button says what it does
end

-- The server moves a new character to the plot and turns it to the first studio; the camera would
-- keep looking the way it did at Roblox's own spawn point. Put it behind the character once.
local function lookFromBehind(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not (root and root:IsA("BasePart")) then
		return
	end
	for _ = 1, ARRIVE_TRIES do
		task.wait(0.1)
		local floor = studioFloor("garage_booth")
		if floor and (root.Position - floor.Position).Magnitude < ARRIVE_DISTANCE then
			task.wait(ARRIVE_SECONDS)
			if not rackView then
				CameraAim.behind(root, 4)
			end
			return
		end
	end
end

local function setRackView(on: boolean)
	rackView = on
	applyView()
end

local function setActive(studioId: string)
	if studioId ~= activeStudio then
		activeStudio = studioId
		showHud(studioId)
		applyView()
	end
end

-- Input ------------------------------------------------------------------------

local function hitAt(screenPos: Vector2): RaycastResult?
	local folder = plotFolder
	local camera = Workspace.CurrentCamera
	if not folder or not camera then
		return nil
	end
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	return Workspace:Raycast(ray.Origin, ray.Direction * 300, params)
end

local function samePort(a: PortRef, b: PortRef): boolean
	return a.deviceId == b.deviceId and a.portId == b.portId
end

local function fits(studioId: string, from: PortRef, to: PortRef): boolean
	local check = predict(studioId, from, to)
	return check ~= nil and check.ok
end

-- The placed item a part belongs to, whatever part of it was hit.
local function itemModelOf(inst: Instance?): Instance?
	local current = inst
	while current and current ~= plotFolder do
		if current:IsA("Model") and typeof(current:GetAttribute("ItemId")) == "string" then
			return current
		end
		current = current.Parent
	end
	return nil
end

-- The port meant by a point on the screen: the one under it, else the nearest one within `snap`
-- pixels. While a cable is held (`from`) only ports it fits count as near, and pointing at a device
-- means its first port that fits.
local function portAt(screenPos: Vector2, snap: number, studio: string?, from: PortRef?): (string?, PortRef?)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil, nil
	end
	local hit = hitAt(screenPos)
	local inst = if hit then hit.Instance else nil
	if inst and portKeyOf(inst) then
		return inst:GetAttribute("StudioId") :: string,
			{
				deviceId = inst:GetAttribute("DeviceId") :: string,
				portId = inst:GetAttribute("PortId") :: string,
			}
	end
	local item = itemModelOf(inst)
	local reach = if item and not from then math.min(snap, SNAP_ON_DEVICE) else snap
	local best, bestStudio, bestDistance = nil :: PortRef?, nil :: string?, reach
	for _, part in portParts do
		local p, onScreen = camera:WorldToScreenPoint(part.Position)
		if onScreen and p.Z < MAX_REACH then
			local distance = (Vector2.new(p.X, p.Y) - screenPos).Magnitude
			if distance < bestDistance then
				local studioId = part:GetAttribute("StudioId") :: string
				local ref = {
					deviceId = part:GetAttribute("DeviceId") :: string,
					portId = part:GetAttribute("PortId") :: string,
				}
				if
					from == nil
					or (studioId == studio and (samePort(from, ref) or fits(studioId, from, ref)))
				then
					best, bestStudio, bestDistance = ref, studioId, distance
				end
			end
		end
	end
	if best then
		return bestStudio, best
	end
	if from and studio and item and item:GetAttribute("StudioId") == studio then
		local deviceId = item:GetAttribute("ItemId") :: string
		local def = Graph.getDef(mirrorOf(studio), deviceId)
		for _, port in if def then def.ports else {} do
			local ref = { deviceId = deviceId, portId = port.id }
			if fits(studio, from, ref) then
				return studio, ref
			end
		end
	end
	return nil, nil
end

local function deselect()
	selected, selectedStudio = nil, nil
	clearCandidates()
end

local function hold(studioId: string, ref: PortRef)
	setActive(studioId)
	selected, selectedStudio = ref, studioId
	showCandidates(studioId, ref)
end

-- The cable stays in hand when a tap or drop hits nothing, so a near miss costs nothing.
local function missed()
	HudController.showMessage("Tap a green port to connect, or the white one to let go.", "info")
end

local function plug(studioId: string, from: PortRef, to: PortRef)
	deselect()
	local check, cableId = predict(studioId, from, to)
	if not cableId then
		HudController.showMessage(messages.errors.CONNECTOR_MISMATCH, "error")
		return
	end
	if check and not check.ok then
		HudController.showMessage(messages.errors[check.errors[1]] or "Can't connect that.", "error")
		return
	end
	(remotes:WaitForChild("RequestConnect") :: RemoteEvent):FireServer(
		studioId,
		from.deviceId,
		from.portId,
		to.deviceId,
		to.portId,
		cableId
	)
end

local function onPortTap(studioId: string, ref: PortRef)
	local current = selected
	if current == nil or selectedStudio ~= studioId then
		hold(studioId, ref)
		if Graph.connectionAt(mirrorOf(studioId), ref) then
			HudController.showMessage("Tap " .. describe(studioId, ref) .. " again to unplug it.", "info")
		end
		return
	end
	if not samePort(current, ref) then
		plug(studioId, current, ref)
		return
	end
	deselect()
	if Graph.connectionAt(mirrorOf(studioId), ref) then
		(remotes:WaitForChild("RequestDisconnect") :: RemoteEvent):FireServer(
			studioId,
			ref.deviceId,
			ref.portId
		)
	end
end

local function onTap(screenPos: Vector2, snap: number)
	local studioId, ref = portAt(screenPos, snap, selectedStudio, selected)
	if studioId and ref then
		onPortTap(studioId, ref)
		return
	end
	local hit = hitAt(screenPos)
	local inst = if hit then hit.Instance else nil
	local slotKind = inst and inst:GetAttribute("SlotKind")
	if inst and typeof(slotKind) == "string" then
		local slotStudio = inst:GetAttribute("StudioId") :: string
		deselect()
		setActive(slotStudio)
		PlacementController.onSlotTapped(slotStudio, inst:GetAttribute("SlotId") :: string, slotKind)
		return
	end
	if selected then
		missed()
		return
	end
	local item = itemModelOf(inst)
	if item then
		local itemStudio = item:GetAttribute("StudioId") :: string
		setActive(itemStudio)
		PlacementController.onItemTapped(
			itemStudio,
			item:GetAttribute("SlotId") :: string,
			item:GetAttribute("ItemId") :: string
		)
	end
end

type Press = {
	input: InputObject,
	pos: Vector2,
	snap: number,
	studioId: string?,
	port: PortRef?, -- the port the press started on
	dragging: boolean,
}

local press: Press? = nil
local pointer: Vector2? = nil -- where the mouse or the dragging finger is

local function onPressed(input: InputObject, processed: boolean)
	local t = input.UserInputType
	local isTouch = t == Enum.UserInputType.Touch
	if processed or press or not (isTouch or t == Enum.UserInputType.MouseButton1) then
		return
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local snap = if isTouch then SNAP_TOUCH else SNAP_MOUSE
	local studioId, port = portAt(pos, snap, nil, nil)
	pointer = pos
	press = { input = input, pos = pos, snap = snap, studioId = studioId, port = port, dragging = false }
end

local function onMoved(input: InputObject)
	local current = press
	local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
	if not (isMouse or (current and current.input == input)) then
		return
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	pointer = pos
	if current and current.port and not current.dragging then
		if (pos - current.pos).Magnitude > TAP_MAX_MOVE then
			current.dragging = true
			hold(current.studioId :: string, current.port)
		end
	end
end

local function onReleased(input: InputObject)
	local current = press
	if not current or current.input ~= input then
		return
	end
	press = nil
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	if current.dragging then
		local from = current.port :: PortRef
		local studioId, target = portAt(pos, current.snap, current.studioId, from)
		if studioId ~= nil and studioId == current.studioId and target and not samePort(from, target) then
			plug(studioId, from, target)
		else
			missed()
		end
	elseif (pos - current.pos).Magnitude <= TAP_MAX_MOVE then
		onTap(pos, current.snap)
	end
	if input.UserInputType == Enum.UserInputType.Touch then
		pointer = nil -- no finger, no cable end to draw
	end
end

-- The cable in the player's hand: from the held port to the pointer, or into the port it would go in.
local handFolder: Folder
local handTube: any
local handConnector: string? = nil
local handPlugs: { PVInstance } = {}

local function dropHand()
	if handConnector then
		handConnector = nil
		handTube.clear()
		for _, held in handPlugs do
			held:Destroy()
		end
		table.clear(handPlugs)
	end
end

local function drawHand()
	local from, studioId, at = selected, selectedStudio, pointer
	local camera = Workspace.CurrentCamera
	local part = if from and studioId then portParts[key(studioId, from)] else nil
	local floor = if studioId then studioFloor(studioId) else nil
	local connector = if from and studioId then connectorOf(studioId, from) else nil
	if not (from and studioId and at and camera and part and floor and connector) then
		dropHand()
		return
	end
	if connector ~= handConnector then
		dropHand()
		handConnector = connector
		handPlugs = { CableMesh.plug(connector, handFolder), CableMesh.plug(connector, handFolder) }
	end
	local radius = CABLE_RADIUS[if premium then 2 else 1]
	local snap = if press then press.snap else SNAP_MOUSE
	local _, target = portAt(at, snap, studioId, from)
	local targetPart = if target and not samePort(from, target) then portParts[key(studioId, target)] else nil
	local points: { any }
	if targetPart then
		points = plugIn(floor, radius, 0.6, part, handPlugs[1], targetPart, handPlugs[2])
	else
		local start = CableMesh.plugInto(handPlugs[1], part.Position, floor.CFrame.LookVector)
		local hit = hitAt(at)
		local ray = camera:ScreenPointToRay(at.X, at.Y)
		local reach = (part.Position - ray.Origin).Magnitude
		local tip = if hit then hit.Position + hit.Normal * 0.3 else ray.Origin + ray.Direction * reach
		-- The free plug points on from the cable, its cable end back towards the start.
		local back = Vector3.new(start.X - tip.X, 0.6, start.Z - tip.Z)
		local grip = CableMesh.placePlug(handPlugs[2], tip, back)
		local y = floor.Position.Y + floor.Size.Y / 2 + FLOOR_GAP + radius
		points = CablePath.inHand(CableMesh.toPoint(start), CableMesh.toPoint(grip), y)
	end
	handTube.draw(points, jacketColor(connector), radius)
end

-- The HUD follows the studio the player walks into, and walking ends the close-up.
local function followPlayer()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and root:IsA("BasePart")) then
		return
	end
	if rackView then
		if humanoid.MoveDirection.Magnitude > 0 then
			setRackView(false)
		end
		return
	end
	for _, studio in studioList do
		local floor = studioFloor(studio.id)
		if floor then
			local p = floor.CFrame:PointToObjectSpace(root.Position)
			if math.abs(p.X) <= floor.Size.X / 2 and math.abs(p.Z) <= floor.Size.Z / 2 then
				setActive(studio.id)
				return
			end
		end
	end
end

function WiringController.init()
	catalog = Catalog.default()
	for _, archetype in archetypeList do
		archetypes[archetype.id] = archetype
	end
	cableFolder = Instance.new("Folder")
	cableFolder.Name = "LocalCables"
	cableFolder.Parent = Workspace
	handFolder = Instance.new("Folder")
	handFolder.Name = "CableInHand"
	handFolder.Parent = Workspace
	handTube = CableMesh.tube(handFolder)
end

function WiringController.start()
	remotes = ReplicatedStorage:WaitForChild("Remotes") :: Folder

	-- Buying gear or cables changes what the card and the wiring bar say.
	StateController.onChanged(function()
		HudController.setPremiumOwned(ownsPremium())
		showHud(activeStudio)
	end)

	local hintRequest = remotes:WaitForChild("RequestHint") :: RemoteEvent
	HudController.onSuggest(function()
		hintRequest:FireServer(activeStudio)
	end)
	HudController.onCablePick(function(wantPremium: boolean)
		if wantPremium and not ownsPremium() then
			HudController.showMessage("Premium cables are sold in the Shop.", "info")
			return
		end
		premium = wantPremium
		HudController.setPremium(premium)
		if selected and selectedStudio then
			showCandidates(selectedStudio, selected)
		end
	end)
	HudController.onViewToggle(function()
		setRackView(not rackView)
	end)

	local pending = false
	onPortsChanged = function()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			redrawCables()
		end)
	end
	-- The plot appears once the player has claimed it, and again whenever the server rebuilds it (a new
	-- studio): index the new one.
	local plots = Workspace:WaitForChild("Plots")
	local arrived = false
	local function adopt(child: Instance)
		if child.Name ~= tostring(player.UserId) or not child:IsA("Folder") then
			return
		end
		indexPlot(child)
		redrawCables()
		task.defer(applyView)
		if not arrived then
			arrived = true
			if player.Character then
				task.spawn(lookFromBehind, player.Character)
			end
		end
	end
	plots.ChildAdded:Connect(adopt)
	for _, child in plots:GetChildren() do
		adopt(child)
	end
	player.CharacterAdded:Connect(function(character)
		task.spawn(lookFromBehind, character)
		task.wait(0.5)
		applyView()
	end)

	local stateRemote = remotes:WaitForChild("SignalState") :: RemoteEvent
	stateRemote.OnClientEvent:Connect(applySnapshot)
	local hintRemote = remotes:WaitForChild("HintResult") :: RemoteEvent
	hintRemote.OnClientEvent:Connect(onHint)

	UserInputService.InputBegan:Connect(onPressed)
	UserInputService.InputChanged:Connect(onMoved)
	UserInputService.InputEnded:Connect(onReleased)
	RunService.RenderStepped:Connect(drawHand)
	while true do
		task.wait(FOLLOW_SECONDS)
		followPlayer()
	end
end

return WiringController
