--!strict
-- Drag a cable from port to port, or tap one port and then the other (GDD 3.5), per studio on the
-- player's plot (M1). The player walks around as usual; the close-up (world/WireCamera) is for wiring
-- and for placing gear. Owns the pointer: presses go to PlacementController while an item is being
-- placed. Renders server state and sends intents; a local mirror graph per studio only predicts which
-- ports fit.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local signal = Shared:WaitForChild("signal")
local config = Shared:WaitForChild("config")

local CablePath = require(signal:WaitForChild("CablePath") :: ModuleScript) :: any
local Catalog = require(signal:WaitForChild("Catalog") :: ModuleScript) :: any
local Graph = require(signal:WaitForChild("Graph") :: ModuleScript) :: any
local Hints = require(signal:WaitForChild("Hints") :: ModuleScript) :: any
local Style = require(Shared:WaitForChild("clients"):WaitForChild("Style") :: ModuleScript) :: any
local PortText = require(signal:WaitForChild("PortText") :: ModuleScript) :: any
local Rules = require(signal:WaitForChild("Rules") :: ModuleScript) :: any
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local messages = require(config:WaitForChild("messages") :: ModuleScript) :: any
local portStyles = require(config:WaitForChild("portStyles") :: ModuleScript) :: any

local world = script.Parent.Parent:WaitForChild("world")
local Assemble = require(world:WaitForChild("Assemble") :: ModuleScript) :: any
local CableMesh = require(world:WaitForChild("CableMesh") :: ModuleScript) :: any
local CameraAim = require(world:WaitForChild("CameraAim") :: ModuleScript) :: any
local Modes = require(world:WaitForChild("Modes") :: ModuleScript) :: any
local RightClick =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("RightClick") :: ModuleScript) :: any
local Pointer = require(world:WaitForChild("Pointer") :: ModuleScript) :: any
local Room = require(world:WaitForChild("Room") :: ModuleScript) :: any
local GearTags = require(world:WaitForChild("GearTags") :: ModuleScript) :: any
local Roofs = require(world:WaitForChild("Roofs") :: ModuleScript) :: any
local RoomLight = require(world:WaitForChild("RoomLight") :: ModuleScript) :: any
local Sfx = require(world:WaitForChild("Sfx") :: ModuleScript) :: any
local SocketTip = require(world:WaitForChild("SocketTip") :: ModuleScript) :: any
local WireCamera = require(world:WaitForChild("WireCamera") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local TAP_MAX_MOVE = 12 -- px; more is a drag (of a cable or of the camera), not a tap
-- px around a port that still count as the port
local SNAP_MOUSE = 26
local SNAP_TOUCH = 40
-- Pointing at a device itself, with no cable in hand, opens the device; its row of ports is for wiring.
local SNAP_ON_DEVICE = 7
local SNAP_ON_PORTS = 24
local MAX_REACH = 150 -- studs from the camera
local ARRIVE_TRIES = 200 -- times 0.1 s; loading a save can take a while
local ARRIVE_SECONDS = 0.4 -- for the server's move to reach this client
local VISIT_SECONDS = 3 -- how long a trip to another studio may take
local FOLLOW_SECONDS = 0.25 -- how often the HUD checks which studio the player is in

local PORT_ROOM = 1.6 -- studs above a port that the close-up also keeps in view
local CABLE_ROOM = 2.8 -- studs in front of a port, for its plug and the bend of the cable
local FAR_BACK, NEAR_BACK = 13, 9 -- studs the camera stays away: from a studio, and from one cable on a phone
local WHEEL_STEP = 1.18 -- closer per notch of the mouse wheel
local REDRAW_SECONDS = 0.05 -- between redraws of the cables while an item is being moved

local SELECTED = Color3.fromRGB(0xF2, 0xA3, 0x3A)
local GLOW_SIZE = 1.36 -- studs: the light around a socket
local TIP_SECONDS = 0.07 -- how often it is looked up what the pointer is on
local TIP_REACH = 40 -- studs from the camera, while walking
local HINT_SECONDS = 5 -- the words over the two sockets of a hint
local WATCH_SECONDS = 0.5 -- for the camera to get over the studio
local FITS = Color3.fromRGB(0x5C, 0xC0, 0x6A)
local FITS_WARN = Color3.fromRGB(0xE8, 0xB0, 0x3A)

type PortRef = { deviceId: string, portId: string }

local WiringController = {}

local player = Players.LocalPlayer
local catalog: any
local archetypes: { [string]: any } = Bands.directory
local remotes: Folder
local plotFolder: Folder?
local cableFolder: Folder
local premium, hadPremium = false, false

local mirrors: { [string]: any } = {} -- studioId -> mirror graph
local snaps: { [string]: any } = {} -- studioId -> last snapshot
local activeStudio = "" -- none before the first one is built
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

-- Light round a socket, behind its plate; nil takes it away.
local function setBox(part: BasePart, color: Color3?)
	local box = part:FindFirstChild("Candidate")
	if color == nil then
		if box then
			box:Destroy()
		end
		return
	end
	if not box then
		local halo = Instance.new("Part")
		halo.Name = "Candidate"
		halo.Shape = Enum.PartType.Cylinder
		halo.Size = Vector3.new(0.05, GLOW_SIZE, GLOW_SIZE)
		halo.CFrame = part.CFrame * CFrame.new(0, 0, 0.07) * CFrame.Angles(0, math.pi / 2, 0)
		halo.Material = Enum.Material.Neon
		halo.Anchored = true
		halo.CanCollide = false
		halo.CanQuery = false
		halo.CanTouch = false
		halo.CastShadow = false
		halo.Parent = part
		box = halo
	end
	(box :: BasePart).Color = color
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

local RUBBER = Color3.fromHex("#1B1A1D")
local studioFloor: (studioId: string) -> BasePart?

-- Black rubber with a touch of the colour of its plugs.
local function jacketColor(connector: string?): Color3
	local style = connector and portStyles.styles[connector]
	local c = if style then style.color else { 60, 60, 60 }
	return Color3.fromRGB(c[1], c[2], c[3]):Lerp(RUBBER, 0.5)
end

local function connectorOf(studioId: string, ref: PortRef): string?
	local port = Graph.getPort(mirrorOf(studioId), ref)
	return if port then port.connector else nil
end

-- Which way a port opens: the way its device faces.
local function portOut(port: BasePart): Vector3
	local model = port.Parent
	local body = if model and model:IsA("Model") then model.PrimaryPart else nil
	return (body or port).CFrame.LookVector
end

-- Points of a cable plugged into two ports, and its plugs set into them. `boxes`: the gear to go round.
local function plugIn(
	floor: BasePart,
	boxes: { any },
	radius: number,
	lane: number,
	a: BasePart,
	plugA: PVInstance,
	b: BasePart,
	plugB: PVInstance
): { any }
	local outA, outB = portOut(a), portOut(b)
	local edge = Layout.WALL + radius
	local points = CablePath.plugged(
		Room.toRoom(floor, CableMesh.plugInto(plugA, a.Position, outA)),
		Room.direction(floor, outA),
		Room.toRoom(floor, CableMesh.plugInto(plugB, b.Position, outB)),
		Room.direction(floor, outB),
		FLOOR_GAP + radius,
		lane,
		boxes,
		{ x0 = edge, z0 = edge, x1 = floor.Size.X - edge, z1 = floor.Size.Z - edge }
	)
	for i, p in points do
		points[i] = CableMesh.toPoint(Room.toWorld(floor, p))
	end
	return points
end

-- The cables on screen, by what they connect; kept and redrawn when gear moves.
type Drawn = { folder: Folder, plugA: PVInstance, plugB: PVInstance, tube: any }
local drawn: { [string]: Drawn } = {}

local function redrawCables()
	local wanted: { [string]: boolean } = {}
	for studioId, mirror in mirrors do
		local floor = studioFloor(studioId)
		local boxes = Layout.obstacles(PlacementController.gearIn(studioId), Studios.def(studioId))
		for index, conn in mirror.connections do
			local from, to = key(studioId, conn.from), key(studioId, conn.to)
			local a, b = portParts[from], portParts[to]
			if floor and a and b then
				local connector = connectorOf(studioId, conn.from) or ""
				local cable = catalog.cables[conn.cableId]
				local radius = CABLE_RADIUS[if cable then cable.tier else 1] or CABLE_RADIUS[1]
				local id = from .. ">" .. to .. ":" .. conn.cableId
				wanted[id] = true
				local d = drawn[id]
				if not d then
					local folder = Instance.new("Folder")
					folder.Name = "Cable"
					d = {
						folder = folder,
						plugA = CableMesh.plug(connector, "out", folder),
						plugB = CableMesh.plug(connector, "in", folder),
						tube = CableMesh.tube(folder),
					}
					folder.Parent = cableFolder
					drawn[id] = d
				end
				local points = plugIn(floor, boxes, radius, index, a, d.plugA, b, d.plugB)
				d.tube.draw(points, jacketColor(connector), radius)
			end
		end
	end
	for id, d in drawn do
		if not wanted[id] then
			d.folder:Destroy()
			drawn[id] = nil
		end
	end
end

-- State ------------------------------------------------------------------------

-- Somebody plugs in the cables for the player: the technician, or the Auto-Patch pass.
local function isHelped(): boolean
	local state = StateController.get()
	if not state then
		return false
	end
	for _, person in state.staff do
		if person.id == "technician" and person.on then
			return true
		end
	end
	return state.autoWire == true
end

-- The client a studio is wired for, as they are there (clients/Style).
local function guestOf(studioId: string): any?
	local snap = snaps[studioId]
	local archetype = snap and archetypes[snap.archetypeId]
	local known = StateController.styleOf(studioId)
	return archetype and Style.apply(archetype, if known then known.style else nil, studioId)
end

local function showHud(studioId: string)
	local snap = snaps[studioId]
	local archetype = guestOf(studioId)
	if archetype then
		HudController.setSignal({
			studioId = studioId,
			score = snap.signalScore,
			goal = archetype.targetSignal,
		})
	elseif studioId == "" then
		HudController.setSignal(nil)
	end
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
		return "You need a "
			.. (if def then def.displayName else hint.defId)
			.. ". Buy it in the Music Store.",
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

local tipFor: (studioId: string, ref: PortRef, from: PortRef?) -> any?
local hinted = 0
local function onHint(studioId: any, hint: any)
	if typeof(studioId) ~= "string" or typeof(hint) ~= "table" then
		return
	end
	local text, from, to = hintText(studioId, hint)
	HudController.showMessage(text, if hint.kind == "DONE" then "success" else "info")
	selected, selectedStudio = nil, nil
	clearCandidates()
	for slot, ref in { from = from, to = to } do
		local p = portParts[key(studioId, ref)]
		if p then
			setBox(p, SELECTED)
			SocketTip.show(slot, p, tipFor(studioId, ref, nil))
		end
	end
	hinted += 1
	local mine = hinted
	task.delay(HINT_SECONDS, function()
		if mine == hinted then
			SocketTip.show("from", nil, nil)
			SocketTip.show("to", nil, nil)
		end
	end)
end

-- Views -------------------------------------------------------------------------
-- Walking: the usual follow camera behind the player's character. Close-up: from above the active
-- studio's open front (GDD 10.2) with the character see-through; walking off ends it.

local closeUp = false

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

-- On a phone the sockets of a whole studio are too small for a finger: with a client there the next cable fills the
-- screen, and once it is in, the one after that (audit C1). Nil: everything, also after the player moved away from it
-- once, and while somebody else plugs in the cables.
local wide = false
local function nextPorts(): { BasePart }?
	if wide or not HudController.isShort() or not HudController.hasClient() then
		return nil
	elseif PlacementController.isPlacing() or isHelped() then
		return nil
	end
	local hint = WiringController.nextCable()
	local from = hint and hint.from and portParts[key(activeStudio, hint.from)]
	local to = hint and hint.to and portParts[key(activeStudio, hint.to)]
	return if from and to then { from, to } else nil
end

local function minBack(): number
	return if nextPorts() then NEAR_BACK else FAR_BACK
end

-- What the close-up must show: the ports, or the whole floor while gear is being placed or if there is
-- nothing to wire yet.
local function framePoints(): { Vector3 }
	local list: { Vector3 } = {}
	local floor = studioFloor(activeStudio)
	local function show(port: BasePart, room: number)
		table.insert(list, port.Position)
		table.insert(list, port.Position + Vector3.new(0, PORT_ROOM * room, 0))
		table.insert(list, port.Position + portOut(port) * CABLE_ROOM * room)
	end
	local pair = nextPorts()
	if pair then
		for _, port in pair do
			show(port, 0.5)
		end
		return list
	end
	if not PlacementController.isPlacing() then
		local prefix = activeStudio .. "/"
		for k, port in portParts do
			if string.sub(k, 1, #prefix) == prefix then
				show(port, 1)
			end
		end
	end
	if #list == 0 and floor then
		for _, x in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				table.insert(
					list,
					floor.CFrame * Vector3.new(floor.Size.X * x, floor.Size.Y / 2, floor.Size.Z * z)
				)
			end
		end
	end
	return list
end

local function applyView()
	if Modes.building then
		return -- the camera is over the plot
	end
	local floor = studioFloor(activeStudio)
	local on = closeUp and floor ~= nil
	if on then
		WireCamera.open(floor, framePoints, HudController.freeArea, minBack)
	else
		WireCamera.close()
	end
	ProximityPromptService.Enabled = not on -- they would cover the ports
	setCharacterGhost(on)
	Roofs.lookInto(if on and floor then floor.Parent else nil)
	RoomLight.lookInto(if on and floor then floor.Parent else nil)
	GearTags.lookInto(if on and floor then floor.Parent else nil)
	HudController.setRackControls(on)
	HudController.setView(if closeUp then "Walk" else "Wire") -- the button says what it does
end

-- The land of the player's plot.
local function isOnPlot(root: BasePart): boolean
	local ground = plotFolder and plotFolder:FindFirstChild("Ground")
	local lawn = ground and ground:FindFirstChild("Lawn")
	if not (lawn and lawn:IsA("BasePart")) then
		return false
	end
	local at = lawn.CFrame:PointToObjectSpace(root.Position)
	return math.abs(at.X) < lawn.Size.X / 2 and math.abs(at.Z) < lawn.Size.Z / 2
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
		if isOnPlot(root) then
			task.wait(ARRIVE_SECONDS)
			if not closeUp and not Modes.building then
				CameraAim.behind(root, 4)
			end
			return
		end
	end
end

local viewListeners: { (on: boolean) -> () } = {}

local function setCloseUp(on: boolean): boolean
	local before = closeUp
	closeUp = on
	if on and not before then
		wide = false
		if HudController.isShort() and not HudController.isTeaching() then
			HudController.hint("pinch", "Pinch to zoom. Drag to look around.")
		end
	end
	applyView()
	if before ~= on then
		for _, callback in viewListeners do
			callback(on)
		end
	end
	if before and not on then
		-- Back behind the character, or the follow camera would go on looking down from above.
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			task.spawn(CameraAim.behind, root, 4)
		end
	end
	return before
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
	local reach = snap
	if inst and item and not from then
		reach = math.min(snap, if inst.Name == "PatchBar" then SNAP_ON_PORTS else SNAP_ON_DEVICE)
	end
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
	Sfx.play("grab")
end

-- The cable stays in hand when a tap or drop hits nothing, so a near miss costs nothing.
local function missed()
	HudController.hint(
		"missed",
		if Pointer.isMouse()
			then "Click a green socket to connect. Right click lets go of the cable."
			else "Tap a green socket to connect, or the orange one to let go."
	)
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
			HudController.hint("unplug", "Tap " .. describe(studioId, ref) .. " again to unplug it.")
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
	if selected then
		missed()
		return
	end
	local item = itemModelOf(inst)
	if item then
		setActive(item:GetAttribute("StudioId") :: string)
		PlacementController.onItemTapped(item:GetAttribute("ItemId") :: string)
	end
end

-- What a press turned into once it moved, or from the start.
type Drag = "none" | "cable" | "item" | "view"

type Press = {
	input: InputObject,
	pos: Vector2, -- where it began
	last: Vector2, -- where it is now
	snap: number,
	studioId: string?,
	port: PortRef?, -- the port the press started on
	drag: Drag,
}

local press: Press? = nil
local onGui = false -- the mouse is over a key of the HUD
local pointer: Vector2? = nil -- where the mouse or the dragging finger is

local function rayAt(pos: Vector2): Ray?
	local camera = Workspace.CurrentCamera
	return if camera then camera:ScreenPointToRay(pos.X, pos.Y) else nil
end

-- Input positions start below the top bar; the camera counts from the top of the screen.
local function zoomAt(factor: number, pos: Vector2)
	local at = pos + GuiService:GetGuiInset()
	if factor < 1 and not WireCamera.isZoomed() then
		wide = true -- away from the one cable a phone shows
	end
	WireCamera.zoom(factor, at.X, at.Y)
end

-- A right click lets go of the cable; a drag with the right button still turns the view.
local right = RightClick.new()

local function letGo()
	if selected then
		if press and press.drag == "cable" then
			press = nil
		end
		deselect()
	end
end

local function onPressed(input: InputObject, processed: boolean)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseButton2 and not processed then
		right.press(os.clock())
		if press and press.drag == "cable" then -- while the left button holds it
			letGo()
			return
		end
	end
	local isTouch = t == Enum.UserInputType.Touch
	local turnsView = t == Enum.UserInputType.MouseButton2 and WireCamera.isOpen()
	if
		Modes.building
		or processed
		or press
		or not (isTouch or turnsView or t == Enum.UserInputType.MouseButton1)
	then
		return
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local new: Press = {
		input = input,
		pos = pos,
		last = pos,
		snap = if isTouch then SNAP_TOUCH else SNAP_MOUSE,
		studioId = nil,
		port = nil,
		drag = if turnsView then "view" else "none",
	}
	if PlacementController.isPlacing() then
		local ray = rayAt(pos)
		if isTouch and ray and PlacementController.grab(ray) then
			new.drag = "item"
		end
	elseif not turnsView then
		new.studioId, new.port = portAt(pos, new.snap, nil, nil)
	end
	pointer = pos
	press = new
end

local function onMoved(input: InputObject, processed: boolean)
	onGui = processed and input.UserInputType == Enum.UserInputType.MouseMovement
	if Modes.building then
		return
	end
	local current = press
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		zoomAt(WHEEL_STEP ^ input.Position.Z, Vector2.new(input.Position.X, input.Position.Y))
		return
	end
	local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
	if not (isMouse or (current and current.input == input)) then
		return
	end
	if isMouse then
		right.move(input.Delta.Magnitude)
	end
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	pointer = pos
	if not current then
		local ray = if PlacementController.isPlacing() then rayAt(pos) else nil
		if ray then
			PlacementController.point(ray)
		end
		return
	end
	local by = pos - current.last
	current.last = pos
	if current.drag == "none" and (pos - current.pos).Magnitude > TAP_MAX_MOVE then
		if current.port then
			current.drag = "cable"
			hold(current.studioId :: string, current.port)
		elseif WireCamera.isOpen() then
			current.drag = "view"
		end
	end
	if current.drag == "view" then
		WireCamera.turn(by)
	elseif current.drag == "item" then
		local ray = rayAt(pos)
		if ray then
			PlacementController.point(ray)
		end
	end
end

local function onReleased(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and right.release(os.clock()) then
		letGo()
	end
	local current = press
	if not current or current.input ~= input then
		return
	end
	press = nil
	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local isTouch = input.UserInputType == Enum.UserInputType.Touch
	local tapped = (pos - current.pos).Magnitude <= TAP_MAX_MOVE
	if current.drag == "cable" then
		local from = current.port :: PortRef
		local studioId, target = portAt(pos, current.snap, current.studioId, from)
		if studioId ~= nil and studioId == current.studioId and target and not samePort(from, target) then
			plug(studioId, from, target)
		else
			missed()
		end
	elseif PlacementController.isPlacing() then
		if current.drag == "none" and tapped then
			local ray = rayAt(pos)
			if ray then
				PlacementController.point(ray)
			end
			if not isTouch then
				PlacementController.confirm() -- a click puts it down; a finger uses the button
			end
		end
		PlacementController.release()
	elseif current.drag == "none" and tapped then
		onTap(pos, current.snap)
	end
	if isTouch then
		pointer = nil -- no finger, no cable end to draw
	end
end

-- Two fingers: closer or further away. Whatever the first finger was doing stops.
local pinch = 1
local function onPinch(positions: { Vector2 }, scale: number, _speed: number, state: Enum.UserInputState)
	if Modes.building or not WireCamera.isOpen() or #positions < 2 then
		return
	end
	if state == Enum.UserInputState.Begin then
		pinch = 1
		press = nil
		PlacementController.release()
	end
	if scale > 0 then
		local middle = (positions[1] + positions[2]) / 2
		zoomAt(scale / pinch, middle)
		pinch = scale
	end
end

-- The cable in the player's hand: from the held port to the pointer, or into the port it would go in.
local handFolder: Folder
local handTube: any
local handConnector: string? = nil -- and which end is plugged in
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
	local held = connector .. key(studioId, from)
	if held ~= handConnector then
		dropHand()
		handConnector = held
		local port = Graph.getPort(mirrorOf(studioId), from)
		local side = if port then port.direction else "out"
		handPlugs = {
			CableMesh.plug(connector, side, handFolder),
			CableMesh.plug(connector, if side == "out" then "in" else "out", handFolder),
		}
	end
	local radius = CABLE_RADIUS[if premium then 2 else 1]
	local snap = if press then press.snap else SNAP_MOUSE
	local _, target = portAt(at, snap, studioId, from)
	local targetPart = if target and not samePort(from, target) then portParts[key(studioId, target)] else nil
	local points: { any }
	if targetPart then
		local boxes = Layout.obstacles(PlacementController.gearIn(studioId), Studios.def(studioId))
		points = plugIn(floor, boxes, radius, 0, part, handPlugs[1], targetPart, handPlugs[2])
	else
		local start = CableMesh.plugInto(handPlugs[1], part.Position, portOut(part))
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

-- What a socket is, for the words over it. `from`: the held port, if there is one.
function tipFor(studioId: string, ref: PortRef, from: PortRef?): any?
	local mirror = mirrorOf(studioId)
	local def, port = Graph.getDef(mirror, ref.deviceId), Graph.getPort(mirror, ref)
	if not (def and port) then
		return nil
	end
	local text = PortText.of(def, port)
	local style = portStyles.styles[port.connector]
	local c = style.color
	local tint = Color3.fromRGB(c[1], c[2], c[3])
	if port.connector == "POWER" or port.connector == "TRS_QUARTER" then
		tint = tint:Lerp(Color3.new(1, 1, 1), 0.45) -- on the dark plate
	end
	local note, good = nil, nil
	if from and not samePort(from, ref) then
		local check, cableId = predict(studioId, from, ref)
		if check and check.ok then
			note, good = "It fits. Let go to plug it in.", true
		else
			local code = if cableId and check then check.errors[1] else "CONNECTOR_MISMATCH"
			note = if code == "CONNECTOR_MISMATCH"
				then "This plug does not fit here."
				else messages.errors[code]
			good = false
		end
	elseif not from then
		local conn = Graph.connectionAt(mirror, ref)
		if conn then
			local other = if samePort(conn.from, ref) then conn.to else conn.from
			note, good = "Plugged into " .. describe(studioId, other) .. ".", true
		end
	end
	return { title = text.title, kind = text.kind, about = text.about, tint = tint, note = note, good = good }
end

-- The words over the socket the pointer is on.
local lastTip = 0
local function updateTip()
	if os.clock() - lastTip < TIP_SECONDS then
		return
	end
	lastTip = os.clock()
	local at, camera = pointer, Workspace.CurrentCamera
	if not (at and camera) or onGui or Modes.building or PlacementController.isPlacing() then
		SocketTip.show("pointer", nil, nil)
		return
	end
	local from, held = selected, selectedStudio
	local studioId, ref = portAt(at, if press then press.snap else SNAP_MOUSE, held, from)
	local part = if studioId and ref then portParts[key(studioId, ref)] else nil
	if part and not from then
		-- Only what can be seen from here, not what lies behind a wall.
		local hit = hitAt(at)
		local near = closeUp or (part.Position - camera.CFrame.Position).Magnitude < TIP_REACH
		if not (hit and near) or (hit.Position - part.Position).Magnitude > 3 then
			part = nil
		end
	end
	if part and studioId and ref then
		SocketTip.show("pointer", part, tipFor(studioId, ref, if studioId == held then from else nil))
	else
		SocketTip.show("pointer", nil, nil)
	end
end

-- The HUD follows the studio the player walks into, and walking ends the close-up.
-- The player's studio at this place.
local function studioAt(position: Vector3): string?
	local state = StateController.get()
	for _, studioId in if state then state.studios else {} do
		local floor = studioFloor(studioId)
		if floor then
			local p = floor.CFrame:PointToObjectSpace(position)
			if math.abs(p.X) <= floor.Size.X / 2 and math.abs(p.Z) <= floor.Size.Z / 2 then
				return studioId
			end
		end
	end
	return nil
end

local function followPlayer()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if Modes.building or not (humanoid and root and root:IsA("BasePart")) then
		return
	end
	if closeUp then
		if humanoid.MoveDirection.Magnitude > 0 and not PlacementController.isPlacing() then
			setCloseUp(false)
		end
		return
	end
	local studioId = studioAt(root.Position)
	HudController.setAtStudio(studioId ~= nil)
	if studioId then
		setActive(studioId)
	end
end

-- Signal score of a studio and the goal of whoever plays there; 0 and 100 before anything is known.
function WiringController.signalOf(studioId: string): (number, number)
	local snap = snaps[studioId]
	local archetype = guestOf(studioId)
	if not archetype then
		return 0, 100
	end
	return snap.signalScore, archetype.targetSignal
end

-- Brings the player to one of their studios, inside its door. The close-up stays open and moves along.
local visiting = false
function WiringController.visit(studioId: string)
	local function root(): BasePart?
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return if r and r:IsA("BasePart") then r else nil
	end
	local function isThere(): boolean
		local r = root()
		return r ~= nil and studioAt(r.Position) == studioId
	end
	if visiting or (studioId == activeStudio and isThere()) then
		return
	elseif selected then
		HudController.showMessage("Finish or drop the cable first.", "info")
		return
	elseif PlacementController.isPlacing() then
		HudController.showMessage("Put that down first.", "info")
		return
	end
	visiting = true
	local travel = remotes:WaitForChild("RequestTravel") :: RemoteEvent
	travel:FireServer(studioId)
	local deadline = os.clock() + VISIT_SECONDS
	while os.clock() < deadline and not isThere() do
		task.wait(0.05)
	end
	local there = root()
	if there and isThere() then
		setActive(studioId)
		if not closeUp then
			task.wait(0.1) -- let the move settle, then look the way the character does
			CameraAim.behind(there, 4)
		end
	end
	visiting = false
end

-- For the tutorial (GuideController) -------------------------------------------------

function WiringController.isCloseUp(): boolean
	return closeUp
end

-- The port the cable in the player's hand is plugged into.
function WiringController.held(): PortRef?
	return selected
end

-- Where a port of the active studio is.
function WiringController.socketOf(ref: PortRef): Vector3?
	local part = portParts[key(activeStudio, ref)]
	return if part then part.Position else nil
end

-- The next cable the client in the active studio needs, with the names of both devices
-- (tutorial/Guide NextCable). Worked out again only when the wiring changed.
local worked: { snap: any, cables: any, hint: any }? = nil
function WiringController.nextCable(): any?
	local snap, archetype, state = snaps[activeStudio], guestOf(activeStudio), StateController.get()
	if not (snap and archetype and state) then
		return nil
	end
	if not (worked and worked.snap == snap and worked.cables == state.cables) then
		local mirror = mirrorOf(activeStudio)
		local need = { id = archetype.id, displayName = archetype.displayName, items = archetype.items }
		local hint = Hints.next(mirror, need, state.cables)
		local function nameOf(ref: PortRef?): string?
			local def = if ref then Graph.getDef(mirror, ref.deviceId) else nil
			return if def then def.displayName else nil
		end
		worked = {
			snap = snap,
			cables = state.cables,
			hint = {
				kind = hint.kind,
				from = hint.from,
				to = hint.to,
				fromName = nameOf(hint.from),
				toName = nameOf(hint.to),
			},
		}
	end
	return (worked :: any).hint
end

-- The player has a cable in hand.
function WiringController.isHolding(): boolean
	return selected ~= nil
end

-- Opens the close-up of the active studio. Returns whether it was open before; nil without a studio to look into.
function WiringController.openCloseUp(): boolean?
	if not studioFloor(activeStudio) or Modes.building then
		return nil
	end
	deselect()
	return setCloseUp(true)
end

-- Something is about to change in the studio: looks into it from above first. Takes as long as the camera needs.
function WiringController.watch()
	if WiringController.openCloseUp() == false then
		task.wait(WATCH_SECONDS)
	end
end

-- Runs when the close-up opens or closes.
function WiringController.onCloseUp(callback: (on: boolean) -> ())
	table.insert(viewListeners, callback)
end

-- The studio the player is in, or was in last.
function WiringController.studio(): string
	return activeStudio
end

function WiringController.leaveCloseUp()
	if closeUp then
		setCloseUp(false)
	end
end

function WiringController.init()
	catalog = Catalog.default()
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
	StateController.onChanged(function(state)
		for studioId in snaps do
			if not table.find(state.studios, studioId) then -- sold, or the player moved to another city
				snaps[studioId], mirrors[studioId] = nil, nil
			end
		end
		if not table.find(state.studios, activeStudio) then
			setActive(state.studios[1] or "")
		end
		local owns = ownsPremium()
		HudController.setPremiumOwned(owns)
		if owns and not hadPremium then -- bought just now, or before: nobody has to ask for the better ones
			premium = true
			HudController.setPremium(true)
		end
		hadPremium = owns
		showHud(activeStudio)
		redrawCables() -- round where the gear stands now
	end)

	local hintRequest = remotes:WaitForChild("RequestHint") :: RemoteEvent
	HudController.onSuggest(function()
		hintRequest:FireServer(activeStudio)
	end)
	HudController.onCablePick(function(wantPremium: boolean)
		if wantPremium and not ownsPremium() then
			HudController.showMessage("Premium cables are sold in the Music Store.", "info")
			return
		end
		premium = wantPremium
		HudController.setPremium(premium)
		if selected and selectedStudio then
			showCandidates(selectedStudio, selected)
		end
	end)
	HudController.onViewToggle(function()
		if Modes.building then
			return
		end
		PlacementController.cancel()
		setCloseUp(not closeUp)
	end)

	local lastDraw = 0
	PlacementController.setHost({
		studio = function()
			return activeStudio
		end,
		floor = function(studioId: string): BasePart?
			return studioFloor(studioId)
		end,
		itemModel = function(studioId: string, itemId: string): Model?
			local floor = studioFloor(studioId)
			local items = floor and (floor.Parent :: Instance):FindFirstChild("Items")
			local model = items and items:FindFirstChild(itemId)
			return if model and model:IsA("Model") then model else nil
		end,
		setCloseUp = function(on: boolean): boolean
			deselect()
			return setCloseUp(on)
		end,
		moved = function()
			if not PlacementController.isPlacing() or os.clock() - lastDraw > REDRAW_SECONDS then
				lastDraw = os.clock()
				redrawCables()
			end
		end,
	})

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
	Assemble.onLanded(redrawCables)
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
	UserInputService.TouchPinch:Connect(onPinch)
	RunService.RenderStepped:Connect(function(dt: number)
		WireCamera.update(dt)
		drawHand()
		updateTip()
	end)
	while true do
		task.wait(FOLLOW_SECONDS)
		followPlayer()
	end
end

return WiringController
