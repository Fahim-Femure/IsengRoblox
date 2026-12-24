--!strict
-- Brings client NPCs to life (D31): they walk in through the door, idle, play along during the
-- session and walk out. The server only places anchored CH_* figures and sets two attributes
-- (Playing, Leaving); all motion is local, so it costs no network traffic and decides nothing.
--
-- Figures are 15 separate meshes named after the R15 parts, with the feet at the pivot and the
-- front at -Z. Each frame every part is placed from its rest offset and the joints above it.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VIEW_DISTANCE = 140
local WALK_SECONDS = 1.6 -- also ClientService.LEAVE_SECONDS
local TURN_SECONDS = 0.35
local DOOR_OFFSET = 10 -- studs from the spot to just outside the door
local PART_COUNT = 15

-- Joint positions in the figure (art/concept: R15 proportions, 5 studs tall).
local NECK = Vector3.new(0, 4.02, 0)
local WAIST = Vector3.new(0, 2.35, 0)
local SHOULDER, ELBOW = Vector3.new(1.5, 3.85, 0), Vector3.new(1.5, 3.02, 0)
local HIP, KNEE = Vector3.new(0.5, 1.98, 0), Vector3.new(0.5, 0.97, 0)

type Figure = {
	home: CFrame,
	parts: { BasePart },
	names: { string }, -- R15 name of each part, same order
	rest: { CFrame },
	frames: { CFrame },
	born: number,
	leaving: number?,
	phase: number, -- so two NPCs never move in step
}

local NpcController = {}

local figures: { [Model]: Figure } = {}

local function around(joint: Vector3, x: number, y: number, z: number): CFrame
	return CFrame.new(joint) * CFrame.Angles(x, y, z) * CFrame.new(-joint)
end

local function mirrored(joint: Vector3, side: number): Vector3
	return Vector3.new(joint.X * side, joint.Y, joint.Z)
end

-- Joint transforms for one moment. Positive X rotation swings a limb forward (-Z).
local function pose(f: Figure, now: number, playing: boolean, walking: boolean): { [string]: CFrame }
	local t = now + f.phase
	local armL, armR, elbowL, elbowR, legL, legR, kneeL, kneeR = 0, 0, 0.05, 0.05, 0, 0, 0, 0
	local spread = 0.04
	local body = CFrame.new(0, math.sin(t * 1.8) * 0.02, 0)
	local head = around(NECK, 0, math.sin(t * 0.55) * 0.25, 0)
	if walking then
		local s = math.sin(t * 9)
		legL, legR, armL, armR = s * 0.55, -s * 0.55, -s * 0.45, s * 0.45
		kneeL, kneeR = -math.max(0, -s) * 0.6, -math.max(0, s) * 0.6
		body = CFrame.new(0, math.abs(s) * 0.08, 0)
		head = CFrame.identity
	elseif playing then
		local beat = t * 4.2
		armL, elbowL = 0.65 + math.sin(beat * 0.5) * 0.06, 1.15
		armR, elbowR = 0.45, 1.05 + math.sin(beat * 2) * 0.28
		body = CFrame.new(0, math.abs(math.sin(beat)) * 0.05, 0)
			* around(WAIST, 0, math.sin(beat * 0.5) * 0.08, 0)
		head = around(NECK, -0.08 + math.sin(beat) * 0.1, 0, 0)
	else
		armL, armR = math.sin(t * 1.8) * 0.04, -math.sin(t * 1.8) * 0.04
	end
	-- The figure's left is -X (it faces -Z).
	local upperL = body * around(mirrored(SHOULDER, -1), armL, 0, -spread)
	local upperR = body * around(SHOULDER, armR, 0, spread)
	local lowerL = upperL * around(mirrored(ELBOW, -1), elbowL, 0, 0)
	local lowerR = upperR * around(ELBOW, elbowR, 0, 0)
	local thighL = around(mirrored(HIP, -1), legL, 0, 0)
	local thighR = around(HIP, legR, 0, 0)
	local shinL = thighL * around(mirrored(KNEE, -1), kneeL, 0, 0)
	local shinR = thighR * around(KNEE, kneeR, 0, 0)
	return {
		Head = body * head,
		UpperTorso = body,
		LowerTorso = body,
		LeftUpperArm = upperL,
		LeftLowerArm = lowerL,
		LeftHand = lowerL,
		RightUpperArm = upperR,
		RightLowerArm = lowerR,
		RightHand = lowerR,
		LeftUpperLeg = thighL,
		LeftLowerLeg = shinL,
		LeftFoot = shinL,
		RightUpperLeg = thighR,
		RightLowerLeg = shinR,
		RightFoot = shinR,
	}
end

-- Where the figure stands and which way it looks: in through the door, turn, stay, walk out.
local function rootAt(f: Figure, now: number): (CFrame, boolean)
	if f.leaving then
		local a = math.clamp((now - f.leaving) / WALK_SECONDS, 0, 1)
		return f.home * CFrame.new(0, 0, -DOOR_OFFSET * a), true
	end
	local age = now - f.born
	if age < WALK_SECONDS then
		local a = age / WALK_SECONDS
		return f.home * CFrame.new(0, 0, -DOOR_OFFSET * (1 - a)) * CFrame.Angles(0, math.pi, 0), true
	end
	local turn = math.clamp((age - WALK_SECONDS) / TURN_SECONDS, 0, 1)
	return f.home * CFrame.Angles(0, math.pi * (1 - turn), 0), false
end

local function add(model: Instance)
	if not model:IsA("Model") or not string.find(model.Name, "^CH_") then
		return -- the plain Roblox rig used without the Assets folder stands still
	end
	-- The model streams in as a whole, but its children may arrive a moment after it.
	local deadline = os.clock() + 5
	while #model:GetChildren() < PART_COUNT and os.clock() < deadline do
		task.wait()
	end
	if not model:IsDescendantOf(Workspace) then
		return
	end
	local home = model:GetPivot()
	local f: Figure = {
		home = home,
		parts = {},
		names = {},
		rest = {},
		frames = {},
		born = os.clock(),
		leaving = nil,
		phase = math.random() * 10,
	}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(f.parts, part)
			table.insert(f.names, string.sub(part.Name, #model.Name + 2))
			table.insert(f.rest, home:ToObjectSpace(part.CFrame))
			table.insert(f.frames, part.CFrame)
		end
	end
	figures[model] = f
	model:GetAttributeChangedSignal("Leaving"):Connect(function()
		f.leaving = os.clock()
	end)
end

local function step()
	local camera = Workspace.CurrentCamera
	local now = os.clock()
	for model, f in figures do
		if (f.home.Position - camera.CFrame.Position).Magnitude < VIEW_DISTANCE then
			local root, walking = rootAt(f, now)
			local joints = pose(f, now, model:GetAttribute("Playing") == true, walking)
			for i, name in f.names do
				f.frames[i] = root * (joints[name] or CFrame.identity) * f.rest[i]
			end
			Workspace:BulkMoveTo(f.parts, f.frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

function NpcController.start()
	local folder = Workspace:WaitForChild("Npcs")
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(function(model)
		figures[model :: Model] = nil
	end)
	for _, model in folder:GetChildren() do
		task.spawn(add, model)
	end
	RunService.RenderStepped:Connect(step)
end

return NpcController
