--!strict
-- Tap a port, then tap another port to connect (GDD 3.5, PLAN.md step 9).
-- Renders server state and sends intents. A local mirror graph only predicts which ports fit;
-- the server decides every connection.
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
local layout = require(config:WaitForChild("m0Room") :: ModuleScript) :: any
local messages = require(config:WaitForChild("messages") :: ModuleScript) :: any
local portStyles = require(config:WaitForChild("portStyles") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any

local TAP_MAX_MOVE = 12 -- px; more is a camera drag, not a tap
local TAP_MAX_TIME = 0.35 -- s

local SELECTED = Color3.fromRGB(0xFA, 0xF6, 0xEF)
local FITS = Color3.fromRGB(0x5C, 0xC0, 0x6A)
local FITS_WARN = Color3.fromRGB(0xE8, 0xB0, 0x3A)

type PortRef = { deviceId: string, portId: string }

local WiringController = {}

local player = Players.LocalPlayer
local catalog: any
local mirror: any
local remotes: Folder
local roomFolder: Folder?
local cableFolder: Folder
local selected: PortRef? = nil
local premium = false
local lastSnapshot: any = nil

local function portKey(ref: PortRef): string
	return ref.deviceId .. "/" .. ref.portId
end

-- Port parts of this player's room, by key. Kept current as parts stream in and out
-- (StreamingEnabled), so it never relies on a one-time scan.
local portParts: { [string]: BasePart } = {}
local onRoomChanged: (() -> ())? = nil

local function portKeyOf(inst: Instance): string?
	if not inst:IsA("BasePart") then
		return nil
	end
	local d, p = inst:GetAttribute("DeviceId"), inst:GetAttribute("PortId")
	if typeof(d) == "string" and typeof(p) == "string" then
		return d .. "/" .. p
	end
	return nil
end

local function addPort(inst: Instance)
	local key = portKeyOf(inst)
	if key then
		portParts[key] = inst :: BasePart
		if onRoomChanged then
			onRoomChanged()
		end
	end
end

local function indexRoom(folder: Folder)
	roomFolder = folder
	table.clear(portParts)
	for _, inst in folder:GetDescendants() do
		addPort(inst)
	end
	folder.DescendantAdded:Connect(addPort)
	folder.DescendantRemoving:Connect(function(inst)
		local key = portKeyOf(inst)
		if key and portParts[key] == inst then
			portParts[key] = nil
		end
	end)
end

local function defOf(deviceId: string): any
	return Graph.getDef(mirror, deviceId)
end

local function portDef(ref: PortRef): any
	return Graph.getPort(mirror, ref)
end

local function describe(ref: PortRef): string
	local def = defOf(ref.deviceId)
	local port = portDef(ref)
	if def and port then
		return def.displayName .. " " .. port.label
	end
	return ref.deviceId .. " " .. ref.portId
end

-- The cable for a pair of ports: matching connectors, preferring the chosen tier.
local function cableFor(a: PortRef, b: PortRef): string?
	local pa, pb = portDef(a), portDef(b)
	if not (pa and pb) then
		return nil
	end
	local wantTier = if premium then 2 else 1
	local fallback: string? = nil
	for _, id in layout.availableCables do
		local cable = catalog.cables[id]
		local fits = (cable.connectorA == pa.connector and cable.connectorB == pb.connector)
			or (cable.connectorB == pa.connector and cable.connectorA == pb.connector)
		if fits then
			if cable.tier == wantTier then
				return id
			end
			fallback = fallback or id
		end
	end
	return fallback
end

-- Local prediction with the shared rules. Returns (check, cableId).
local function predict(a: PortRef, b: PortRef): (any?, string?)
	local cableId = cableFor(a, b)
	if not cableId then
		return nil, nil
	end
	local from, to = Rules.orient(mirror, a, b)
	return Rules.check(mirror, from, to, cableId), cableId
end

-- Candidate boxes ---------------------------------------------------------------

local function setBox(part: BasePart, name: string, color: Color3?)
	-- A port's name label shows only while the port is highlighted.
	local label = part:FindFirstChild("PortLabel")
	if label and label:IsA("BillboardGui") then
		label.Enabled = color ~= nil
	end
	local box = part:FindFirstChild(name)
	if color == nil then
		if box then
			box:Destroy()
		end
		return
	end
	if not box then
		local newBox = Instance.new("SelectionBox")
		newBox.Name = name
		newBox.Adornee = part
		newBox.LineThickness = 0.09
		newBox.SurfaceTransparency = 0.75
		newBox.Parent = part
		box = newBox
	end
	local sel = box :: SelectionBox
	sel.Color3 = color
	sel.SurfaceColor3 = color
end

local function clearCandidates()
	for _, part in portParts do
		setBox(part, "Candidate", nil)
	end
end

local function showCandidates(from: PortRef)
	clearCandidates()
	local fromPart = portParts[portKey(from)]
	if fromPart then
		setBox(fromPart, "Candidate", SELECTED)
	end
	for key, part in portParts do
		if key ~= portKey(from) then
			local d, p = part:GetAttribute("DeviceId") :: string, part:GetAttribute("PortId") :: string
			local check = predict(from, { deviceId = d, portId = p })
			if check and check.ok then
				setBox(part, "Candidate", if #check.warnings > 0 then FITS_WARN else FITS)
			end
		end
	end
end

-- Cables ------------------------------------------------------------------------

local function redrawCables()
	cableFolder:ClearAllChildren()
	for _, conn in mirror.connections do
		local a, b = portParts[portKey(conn.from)], portParts[portKey(conn.to)]
		local a0 = a and a:FindFirstChild("CableAttachment")
		local a1 = b and b:FindFirstChild("CableAttachment")
		if a0 and a1 then
			local port = portDef(conn.from)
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
			beam.LightEmission = if catalog.cables[conn.cableId].tier >= 2 then 0.4 else 0
			beam.Parent = cableFolder
		end
	end
end

-- State ------------------------------------------------------------------------

local function applySnapshot(snap: any)
	lastSnapshot = snap
	mirror = Graph.new(catalog)
	for _, device in snap.devices do
		Graph.addDevice(mirror, device.id, device.defId)
	end
	for _, conn in snap.connections do
		Graph.addConnection(mirror, conn)
	end

	local lines = {}
	for _, item in snap.items do
		local def = catalog.devices[item.defId]
		local name = if def then def.displayName else item.defId
		local text: string
		if item.deviceId == nil then
			text = name .. ": missing"
		elseif item.complete then
			text = string.format("%s: %d", name, math.floor(item.score + 0.5))
		else
			local template = messages.breaks[item.breakReason or "DISCONNECTED"] or "not connected yet"
			local at = item.breakAt
			local atDef = at and defOf(at.deviceId)
			text = name .. ": " .. string.format(template, if atDef then atDef.displayName else "a device")
		end
		table.insert(lines, { text = text, ok = item.complete })
	end
	HudController.setState(snap.clientName, snap.signalScore, lines)

	if roomFolder then
		redrawCables()
	end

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

local function hintText(hint: any): (string, PortRef?, PortRef?)
	if hint.kind == "CONNECT" then
		-- Name the cable the player's current tier will actually use.
		local cable = catalog.cables[cableFor(hint.from, hint.to) or hint.cableId]
		return string.format(
			"Connect %s to %s (%s)",
			describe(hint.from),
			describe(hint.to),
			if cable then cable.displayName else hint.cableId
		),
			hint.from,
			hint.to
	elseif hint.kind == "POWER" then
		local def = defOf(hint.deviceId)
		return "Plug " .. (if def then def.displayName else "it") .. " into the power strip",
			hint.from,
			hint.to
	elseif hint.kind == "MISSING_DEVICE" then
		local def = catalog.devices[hint.defId]
		return "You need a " .. (if def then def.displayName else hint.defId), nil, nil
	elseif hint.kind == "NO_TARGET" then
		return "No free input fits " .. describe(hint.from) .. ". Unplug something first.", hint.from, nil
	elseif hint.kind == "NO_POWER_SOCKET" then
		return "No free power socket.", nil, nil
	end
	return "All set! The client can start playing.", nil, nil
end

local function onHint(hint: any)
	if typeof(hint) ~= "table" then
		return
	end
	local text, from, to = hintText(hint)
	HudController.showMessage(text, if hint.kind == "DONE" then "success" else "info")
	selected = nil
	clearCandidates()
	for _, ref in { from, to } do
		local part = ref and portParts[portKey(ref)]
		if part then
			setBox(part, "Candidate", SELECTED)
		end
	end
end

-- Input ------------------------------------------------------------------------

local function portAt(screenPos: Vector2): PortRef?
	local folder = roomFolder
	local camera = Workspace.CurrentCamera
	if not folder or not camera then
		return nil
	end
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 200, params)
	if not hit then
		return nil
	end
	local d, p = hit.Instance:GetAttribute("DeviceId"), hit.Instance:GetAttribute("PortId")
	if typeof(d) == "string" and typeof(p) == "string" then
		return { deviceId = d, portId = p }
	end
	return nil
end

local function onTap(screenPos: Vector2)
	if not mirror then
		return
	end
	local ref = portAt(screenPos)
	if not ref then
		selected = nil
		clearCandidates()
		return
	end
	local current = selected
	if current == nil then
		selected = ref
		showCandidates(ref)
		if Graph.connectionAt(mirror, ref) then
			HudController.showMessage("Tap " .. describe(ref) .. " again to unplug it.", "info")
		end
		return
	end

	selected = nil
	clearCandidates()
	if portKey(current) == portKey(ref) then
		if Graph.connectionAt(mirror, ref) then
			remotes:WaitForChild("RequestDisconnect"):FireServer(ref.deviceId, ref.portId)
		end
		return
	end

	local check, cableId = predict(current, ref)
	if not cableId then
		HudController.showMessage(messages.errors.CONNECTOR_MISMATCH, "error")
		return
	end
	if check and not check.ok then
		HudController.showMessage(messages.errors[check.errors[1]] or "Can't connect that.", "error")
		return
	end
	remotes
		:WaitForChild("RequestConnect")
		:FireServer(current.deviceId, current.portId, ref.deviceId, ref.portId, cableId)
end

-- Views -------------------------------------------------------------------------
-- Rack view: a fixed camera in front of the rack (GDD 10.2), character see-through so it never
-- hides ports. Free view: the default follow camera.

local RACK_OFFSET = Vector3.new(4, 12, -16)
local RACK_TARGET = Vector3.new(4, 1.5, 1)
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

local function applyView()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local floor = roomFolder and roomFolder:FindFirstChild("Floor")
	if rackView and floor and floor:IsA("BasePart") then
		local origin = floor.Position + Vector3.new(0, floor.Size.Y / 2, 0)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(origin + RACK_OFFSET, origin + RACK_TARGET)
	else
		camera.CameraType = Enum.CameraType.Custom
	end
	setCharacterGhost(rackView)
	HudController.setView(if rackView then "Rack" else "Free")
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
	mirror = Graph.new(catalog)
	cableFolder = Instance.new("Folder")
	cableFolder.Name = "LocalCables"
	cableFolder.Parent = Workspace
end

function WiringController.start()
	remotes = ReplicatedStorage:WaitForChild("Remotes") :: Folder

	local hintRequest = remotes:WaitForChild("RequestHint") :: RemoteEvent
	HudController.onSuggest(function()
		hintRequest:FireServer()
	end)
	HudController.onCableToggle(function()
		premium = not premium
		HudController.setCableTier(if premium then "Premium" else "Basic")
		if selected then
			showCandidates(selected)
		end
	end)

	HudController.onViewToggle(function()
		rackView = not rackView
		applyView()
	end)

	local rooms = Workspace:WaitForChild("Rooms")
	task.spawn(function()
		local folder = rooms:WaitForChild(tostring(player.UserId)) :: Folder
		-- Redraw cables once per frame at most when ports stream in.
		local pending = false
		onRoomChanged = function()
			if pending or not lastSnapshot then
				return
			end
			pending = true
			task.defer(function()
				pending = false
				redrawCables()
			end)
		end
		indexRoom(folder)
		if lastSnapshot then
			redrawCables()
		end
		-- The server moves the character to the room after spawning; wait, then frame the rack.
		task.wait(0.5)
		applyView()
	end)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		applyView()
	end)

	local stateRemote = remotes:WaitForChild("SignalState") :: RemoteEvent
	local hintRemote = remotes:WaitForChild("HintResult") :: RemoteEvent
	stateRemote.OnClientEvent:Connect(applySnapshot)
	hintRemote.OnClientEvent:Connect(onHint)

	bindInput()
end

return WiringController
