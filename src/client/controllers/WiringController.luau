--!strict
-- Tap a port, then tap another port to connect (GDD 3.5), per studio on the player's plot (M1).
-- Also routes taps on slot pads and placed items to PlacementController. Renders server state and
-- sends intents; a local mirror graph per studio only predicts which ports fit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local signal = Shared:WaitForChild("signal")
local config = Shared:WaitForChild("config")

local Catalog = require(signal:WaitForChild("Catalog") :: ModuleScript) :: any
local Graph = require(signal:WaitForChild("Graph") :: ModuleScript) :: any
local Rules = require(signal:WaitForChild("Rules") :: ModuleScript) :: any
local archetypeList = require(config:WaitForChild("archetypes") :: ModuleScript) :: any
local messages = require(config:WaitForChild("messages") :: ModuleScript) :: any
local portStyles = require(config:WaitForChild("portStyles") :: ModuleScript) :: any
local studioList = require(config:WaitForChild("studios") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local TAP_MAX_MOVE = 12 -- px; more is a camera drag, not a tap
local TAP_MAX_TIME = 0.35 -- s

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

local function redrawCables()
	cableFolder:ClearAllChildren()
	for studioId, mirror in mirrors do
		for _, conn in mirror.connections do
			local a, b = portParts[key(studioId, conn.from)], portParts[key(studioId, conn.to)]
			local a0 = a and a:FindFirstChild("CableAttachment")
			local a1 = b and b:FindFirstChild("CableAttachment")
			if a0 and a1 then
				local port = Graph.getPort(mirror, conn.from)
				local style = port and portStyles.styles[port.connector]
				local c = if style then style.color else { 255, 255, 255 }
				local beam = Instance.new("Beam")
				beam.Attachment0 = a0 :: Attachment
				beam.Attachment1 = a1 :: Attachment
				beam.Color = ColorSequence.new(Color3.fromRGB(c[1], c[2], c[3]))
				beam.Width0 = 0.22
				beam.Width1 = 0.22
				beam.FaceCamera = true
				beam.Segments = 12
				local cable = catalog.cables[conn.cableId]
				beam.LightEmission = if cable and cable.tier >= 2 then 0.4 else 0
				beam.Parent = cableFolder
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
-- Rack view: a fixed camera outside the active studio's open front (GDD 10.2), character
-- see-through. Free view: the default follow camera.

local rackView = true

local function setCharacterGhost(ghost: boolean)
	local character = player.Character
	if not character then
		return
	end
	for _, inst in character:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.LocalTransparencyModifier = if ghost then 0.75 else 0
		end
	end
end

local function studioFloor(studioId: string): BasePart?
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
	HudController.setView(if rackView then "Rack" else "Walk")
end

local function setActive(studioId: string)
	if studioId ~= activeStudio then
		activeStudio = studioId
		showHud(studioId)
		applyView()
	end
end

-- Input ------------------------------------------------------------------------

local function hitAt(screenPos: Vector2): Instance?
	local folder = plotFolder
	local camera = Workspace.CurrentCamera
	if not folder or not camera then
		return nil
	end
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	return if hit then hit.Instance else nil
end

local function onPortTap(studioId: string, ref: PortRef)
	setActive(studioId)
	local mirror = mirrorOf(studioId)
	local current = selected
	if current == nil or selectedStudio ~= studioId then
		selected, selectedStudio = ref, studioId
		showCandidates(studioId, ref)
		if Graph.connectionAt(mirror, ref) then
			HudController.showMessage("Tap " .. describe(studioId, ref) .. " again to unplug it.", "info")
		end
		return
	end
	selected, selectedStudio = nil, nil
	clearCandidates()
	if current.deviceId == ref.deviceId and current.portId == ref.portId then
		if Graph.connectionAt(mirror, ref) then
			(remotes:WaitForChild("RequestDisconnect") :: RemoteEvent):FireServer(
				studioId,
				ref.deviceId,
				ref.portId
			)
		end
		return
	end
	local check, cableId = predict(studioId, current, ref)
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
		current.deviceId,
		current.portId,
		ref.deviceId,
		ref.portId,
		cableId
	)
end

local function onTap(screenPos: Vector2)
	local inst = hitAt(screenPos)
	if not inst then
		selected, selectedStudio = nil, nil
		clearCandidates()
		return
	end
	local studioId = inst:GetAttribute("StudioId")
	if typeof(studioId) ~= "string" then
		selected, selectedStudio = nil, nil
		clearCandidates()
		return
	end
	local d, p = inst:GetAttribute("DeviceId"), inst:GetAttribute("PortId")
	if typeof(d) == "string" and typeof(p) == "string" then
		onPortTap(studioId, { deviceId = d, portId = p })
		return
	end
	selected, selectedStudio = nil, nil
	clearCandidates()
	local slotId, slotKind, itemId =
		inst:GetAttribute("SlotId"), inst:GetAttribute("SlotKind"), inst:GetAttribute("ItemId")
	if typeof(slotId) ~= "string" then
		return
	end
	setActive(studioId)
	if typeof(slotKind) == "string" then
		PlacementController.onSlotTapped(studioId, slotId, slotKind)
	elseif typeof(itemId) == "string" then
		PlacementController.onItemTapped(studioId, slotId, itemId)
	end
end

local function bindInput()
	local starts: { [InputObject]: { pos: Vector3, t: number } } = {}
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			starts[input] = { pos = input.Position, t = os.clock() }
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local start = starts[input]
		if not start then
			return
		end
		starts[input] = nil
		local moved = (input.Position - start.pos).Magnitude
		if moved <= TAP_MAX_MOVE and os.clock() - start.t <= TAP_MAX_TIME then
			onTap(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
end

function WiringController.init()
	catalog = Catalog.default()
	for _, archetype in archetypeList do
		archetypes[archetype.id] = archetype
	end
	cableFolder = Instance.new("Folder")
	cableFolder.Name = "LocalCables"
	cableFolder.Parent = Workspace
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
		rackView = not rackView
		applyView()
	end)

	local plots = Workspace:WaitForChild("Plots")
	task.spawn(function()
		local folder = plots:WaitForChild(tostring(player.UserId)) :: Folder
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
		indexPlot(folder)
		redrawCables()
		task.wait(0.5)
		applyView()
	end)
	-- The server rebuilds the plot folder after placing or buying; re-index the new one.
	plots.ChildAdded:Connect(function(child)
		if child.Name == tostring(player.UserId) and child:IsA("Folder") then
			indexPlot(child)
			redrawCables()
			task.defer(applyView)
		end
	end)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		applyView()
	end)

	local stateRemote = remotes:WaitForChild("SignalState") :: RemoteEvent
	stateRemote.OnClientEvent:Connect(applySnapshot)
	local hintRemote = remotes:WaitForChild("HintResult") :: RemoteEvent
	hintRemote.OnClientEvent:Connect(onHint)

	bindInput()
end

return WiringController
