--!strict
-- What one sees of a session (audit B2): notes rise from whoever plays and from the speakers of their studio, in the
-- colour of the cable that instrument takes. The better the signal, the more of them; a weak one only sends up a few
-- grey ones. Small solid notes and no light at all: lamps that flash were too much in here before (D61, D62). Only on this
-- screen, only near the camera, and not for players who want less movement.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("signal"):WaitForChild("Catalog") :: ModuleScript) :: any
local portStyles = (require(Shared:WaitForChild("config"):WaitForChild("portStyles") :: ModuleScript) :: any).styles

local NEAR = 70 -- studs from the camera
local LOOK_SECONDS = 0.4 -- how often it is looked up who plays
local LIFE = 1.9 -- seconds a note is there
local RISE, SWAY = 3.6, 0.45 -- studs
local MOST = 18 -- notes at a time
local LEAST_RATE, MOST_RATE = 0.35, 1.3 -- notes per second from one person
local GREY = Color3.fromHex("#8B868F")
local CREAM = Color3.fromHex("#F4EAD6")

type Note = { model: Model, parts: { BasePart }, rest: { CFrame }, from: Vector3, at: number, side: number }
type Source = { at: () -> Vector3?, color: Color3, rate: number, next_: number }

local Show = {}

local catalog = Catalog.default()

-- Notes per second from one person when their studio has this signal.
function Show.rate(score: number, goal: number): number
	local share = if goal > 0 then math.clamp(score / goal, 0, 1) else 1
	return LEAST_RATE + (MOST_RATE - LEAST_RATE) * share * share
end

-- The colour of what a device sends out: that of its plug (config/portStyles).
function Show.colorOf(defId: string?): Color3
	local def = catalog.devices[defId or ""]
	for _, port in if def then def.ports else {} do
		local style = portStyles[port.connector]
		if port.direction == "out" and style then
			local c = style.color
			-- A little towards cream: the plugs are made to be told apart, not to look at.
			return Color3.fromRGB(c[1], c[2], c[3]):Lerp(CREAM, 0.25)
		end
	end
	return CREAM
end

-- Where a note is after this share of its life, from where it began, and how large.
function Show.path(share: number, side: number): (Vector3, number)
	local grown = math.min(1, share / 0.15)
	local gone = math.clamp((share - 0.7) / 0.3, 0, 1)
	local up = 1 - (1 - share) ^ 1.6
	return Vector3.new(math.sin(share * 5 + side) * SWAY + side * 0.5 * share, RISE * up, 0),
		grown * (1 - gone)
end

local function piece(name: string, shape: Enum.PartType, size: Vector3, color: Color3, model: Model): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = model
	return p
end

-- A quaver around the origin, seen from the front (-Z): a head that leans, a stem and its flag.
function Show.note(color: Color3): Model
	local model = Instance.new("Model")
	model.Name = "Note"
	local head = piece("Head", Enum.PartType.Ball, Vector3.new(0.42, 0.42, 0.42), color, model)
	head.CFrame = CFrame.new(-0.17, -0.4, 0)
	local stem = piece("Stem", Enum.PartType.Block, Vector3.new(0.09, 0.95, 0.09), color, model)
	stem.CFrame = CFrame.new(0, 0.07, 0)
	local flag = piece("Flag", Enum.PartType.Block, Vector3.new(0.36, 0.11, 0.09), color, model)
	flag.CFrame = CFrame.new(0.15, 0.42, 0) * CFrame.Angles(0, 0, -0.6)
	return model
end

local folder: Folder? = nil
local notes: { Note } = {}
local idle: { Note } = {} -- out of sight, to be sent up again
local sources: { [Instance]: Source } = {}
local lastLook = 0
local count = 0

local function send(source: Source, now: number)
	local from = source.at()
	if not from or #notes >= MOST then
		return
	end
	local home = folder
	if not (home and home.Parent) then
		home = Instance.new("Folder")
		home.Name = "SessionNotes"
		home.Parent = Workspace
		folder = home
	end
	count += 1
	local note = table.remove(idle)
	if not note then
		local model = Show.note(source.color)
		local parts: { BasePart }, rest: { CFrame } = {}, {}
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(parts, part)
				table.insert(rest, part.CFrame)
				part.Transparency = 1
			end
		end
		model.Parent = home
		note = { model = model, parts = parts, rest = rest, from = from, at = now, side = 1 }
	end
	local sent = note :: Note
	for _, part in sent.parts do
		part.Color = source.color
	end
	sent.from, sent.at, sent.side = from, now, if count % 2 == 0 then 1 else -1
	table.insert(notes, sent)
end

local function middleOf(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return inst.Position
	end
	local body = if inst:IsA("Model") then inst.PrimaryPart else nil
	return if body then body.Position else nil
end

-- Who plays near the camera, and the speakers of their studios. `signalOf`: of one of the player's own studios.
local function look(signalOf: (studioId: string) -> (number, number), now: number)
	local camera = Workspace.CurrentCamera
	local npcs, plots = Workspace:FindFirstChild("Npcs"), Workspace:FindFirstChild("Plots")
	if not (camera and npcs and plots) then
		return
	end
	local eye = camera.CFrame.Position
	local seen: { [Instance]: boolean } = {}
	local function add(key: Instance, at: () -> Vector3?, color: Color3, rate: number)
		seen[key] = true
		local known = sources[key]
		if known then
			known.color, known.rate = color, rate
		else
			sources[key] = { at = at, color = color, rate = rate, next_ = now + math.random() / rate }
		end
	end
	local playing: { { figure: Instance, at: Vector3 } } = {}
	for _, figure in npcs:GetChildren() do
		local body = figure:FindFirstChild(figure.Name .. "_Head") or figure:FindFirstChild("Head")
		if figure:GetAttribute("Playing") == true and body and body:IsA("BasePart") then
			if (body.Position - eye).Magnitude < NEAR then
				table.insert(playing, { figure = body, at = body.Position })
			end
		end
	end
	for _, plot in if #playing > 0 then plots:GetChildren() else {} do
		local studios = plot:FindFirstChild("Studios")
		for _, studio in if studios then studios:GetChildren() else {} do
			local floor = studio:FindFirstChild("StudioFloor")
			if not (floor and floor:IsA("BasePart")) then
				continue
			end
			local score, goal = signalOf(studio.Name)
			if score == 0 and goal == 100 then
				score = 80 -- somebody else's studio: nothing is known about it here
			end
			local rate, good = Show.rate(score, goal), score >= goal * 0.9
			local busy = false
			for _, one in playing do
				local p = floor.CFrame:PointToObjectSpace(one.at)
				if math.abs(p.X) < floor.Size.X / 2 and math.abs(p.Z) < floor.Size.Z / 2 then
					busy = true
					local head = one.figure
					local plays = (head.Parent :: Instance):GetAttribute("Plays")
					local color = Show.colorOf(if typeof(plays) == "string" then plays else "mic_dynamic")
					add(head, function()
						local at = if head:IsDescendantOf(Workspace) then middleOf(head) else nil
						return if at then at + Vector3.new(0, 0.9, 0) else nil
					end, if good then color else GREY, rate)
				end
			end
			local items = studio:FindFirstChild("Items")
			for _, model in if busy and items and score > 0 then items:GetChildren() else {} do
				local def = catalog.devices[model:GetAttribute("DefId") or ""]
				if def and def.kind == "output" then
					add(model, function()
						local at = middleOf(model)
						return if at then at + Vector3.new(0, 1.2, 0) else nil
					end, if good then CREAM else GREY, rate)
				end
			end
		end
	end
	for key in sources do
		if not seen[key] then
			sources[key] = nil
		end
	end
end

local function step(signalOf: (studioId: string) -> (number, number))
	local now, camera = os.clock(), Workspace.CurrentCamera
	if GuiService.ReducedMotionEnabled then
		table.clear(sources)
	elseif now - lastLook > LOOK_SECONDS then
		lastLook = now
		look(signalOf, now)
	end
	for _, source in sources do
		if now >= source.next_ then
			source.next_ = now + 1 / source.rate
			send(source, now)
		end
	end
	if #notes == 0 or not camera then
		return
	end
	-- Notes face the camera, upright.
	local flat = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	local turn = if flat.Magnitude > 0.05 then CFrame.lookAlong(Vector3.zero, flat.Unit) else CFrame.identity
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for i = #notes, 1, -1 do
		local note = notes[i]
		local share = (now - note.at) / LIFE
		if share >= 1 then
			table.remove(notes, i)
			table.insert(idle, note)
			for _, part in note.parts do
				part.Transparency = 1
			end
		else
			local offset, size = Show.path(share, note.side)
			local at = CFrame.new(note.from) * turn * CFrame.new(offset)
			for n, part in note.parts do
				part.Transparency = 1 - size
				table.insert(parts, part)
				table.insert(frames, at * note.rest[n])
			end
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- `signalOf`: signal and goal of one of the player's own studios (WiringController); 0 and 100 for any other.
function Show.start(signalOf: (studioId: string) -> (number, number))
	RunService.RenderStepped:Connect(function()
		step(signalOf)
	end)
end

return Show
