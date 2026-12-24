--!strict
-- Brings client NPCs to life (D31, D36): they walk where the server sends them, idle, and play along
-- during the session. The server only says which way a figure goes and since when (attributes, see
-- ClientFigures); all motion is local, so it costs no network traffic and decides nothing.
--
-- Figures are 15 separate meshes named after the R15 parts, with the feet at the pivot and the
-- front at -Z. Each frame every part is placed from its rest offset and the joints above it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Walk = require(Shared:WaitForChild("clients"):WaitForChild("Walk") :: ModuleScript) :: any
local WireCamera =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("WireCamera") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local VIEW_DISTANCE = 220
local SPEED = plotConfig.visitors.speed
local STEPS = 0.72 -- swing of the legs per stud
local TURN = 9 -- how quickly a figure turns
local GHOST = 0.65
local PART_COUNT = 15

-- Joint positions in the figure (art/concept: R15 proportions, 5 studs tall).
local NECK = Vector3.new(0, 4.02, 0)
local WAIST = Vector3.new(0, 2.35, 0)
local SHOULDER, ELBOW = Vector3.new(1.5, 3.85, 0), Vector3.new(1.5, 3.02, 0)
local HIP, KNEE = Vector3.new(0.5, 1.98, 0), Vector3.new(0.5, 0.97, 0)

type Figure = {
	parts: { BasePart },
	names: { string }, -- R15 name of each part, same order
	rest: { CFrame }, -- of each part from the feet
	frames: { CFrame },
	hip: number, -- height of a plain rig's pivot; it is moved as a whole
	walk: any?, -- Walk in world coordinates
	startsAt: number, -- server time
	look: Vector3, -- the way it looks when it has arrived
	facing: Vector3?, -- the way it looks now
	phase: number, -- so two NPCs never move in step
	ghost: boolean, -- see-through, so it does not hide the ports in the close-up
}

local NpcController = {}

local figures: { [Model]: Figure } = {}

local function around(joint: Vector3, x: number, y: number, z: number): CFrame
	return CFrame.new(joint) * CFrame.Angles(x, y, z) * CFrame.new(-joint)
end

local function mirrored(joint: Vector3, side: number): Vector3
	return Vector3.new(joint.X * side, joint.Y, joint.Z)
end

-- Joint transforms for one moment. Positive X rotation swings a limb forward (-Z). `stride`: studs
-- walked so far, nil while standing.
local function pose(
	f: Figure,
	now: number,
	playing: boolean,
	plays: string?,
	stride: number?
): { [string]: CFrame }
	local t = now + f.phase
	local armL, armR, elbowL, elbowR, legL, legR, kneeL, kneeR = 0, 0, 0.05, 0.05, 0, 0, 0, 0
	local spread = 0.04
	local body = CFrame.new(0, math.sin(t * 1.8) * 0.02, 0)
	local head = around(NECK, 0, math.sin(t * 0.55) * 0.25, 0)
	if stride then
		local s = math.sin(stride * STEPS)
		legL, legR, armL, armR = s * 0.55, -s * 0.55, -s * 0.45, s * 0.45
		kneeL, kneeR = -math.max(0, -s) * 0.6, -math.max(0, s) * 0.6
		body = CFrame.new(0, math.abs(s) * 0.08, 0)
		head = CFrame.identity
	elseif playing and plays == "drum_kit" then
		local beat = t * 8.4
		armL, elbowL = 0.75 + math.sin(beat) * 0.3, 0.9 + math.sin(beat) * 0.35
		armR, elbowR = 0.75 - math.sin(beat) * 0.3, 0.9 - math.sin(beat) * 0.35
		body = CFrame.new(0, math.abs(math.sin(beat / 2)) * 0.04, 0)
		head = around(NECK, -0.05 + math.sin(beat / 2) * 0.12, 0, 0)
	elseif playing and plays == "keyboard" then
		local beat = t * 4.2
		armL, elbowL = 0.7, 0.85 + math.sin(beat * 1.5) * 0.14
		armR, elbowR = 0.7, 0.85 + math.sin(beat * 2 + 1) * 0.14
		body = around(WAIST, 0, math.sin(beat * 0.5) * 0.1, 0)
		head = around(NECK, -0.12 + math.sin(beat) * 0.06, 0, 0)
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

-- Takes over the way the server sent.
local function follow(model: Model, f: Figure)
	local path, startsAt = model:GetAttribute("Path"), model:GetAttribute("StartsAt")
	local look = model:GetAttribute("Look")
	if typeof(path) == "string" and typeof(startsAt) == "number" and typeof(look) == "Vector3" then
		f.walk, f.startsAt, f.look = Walk.decode(path), startsAt, look
	end
end

local function add(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local hip = model:GetAttribute("Hip")
	if typeof(hip) ~= "number" then
		-- The model streams in as a whole, but its children may arrive a moment after it.
		local deadline = os.clock() + 5
		while #model:GetChildren() < PART_COUNT and os.clock() < deadline do
			task.wait()
		end
	end
	if not model:IsDescendantOf(Workspace) then
		return
	end
	local home = model:GetPivot()
	local f: Figure = {
		parts = {},
		names = {},
		rest = {},
		frames = {},
		hip = if typeof(hip) == "number" then hip else 0,
		walk = nil,
		startsAt = 0,
		look = home.LookVector,
		facing = nil,
		phase = math.random() * 10,
		ghost = false,
	}
	if f.hip == 0 then
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(f.parts, part)
				table.insert(f.names, string.sub(part.Name, #model.Name + 2))
				table.insert(f.rest, home:ToObjectSpace(part.CFrame))
				table.insert(f.frames, part.CFrame)
			end
		end
	end
	follow(model, f)
	figures[model] = f
	model:GetAttributeChangedSignal("PathId"):Connect(function()
		follow(model, f)
	end)
end

local function setGhost(f: Figure, ghost: boolean)
	if f.ghost ~= ghost then
		f.ghost = ghost
		for _, part in f.parts do
			part.LocalTransparencyModifier = if ghost then GHOST else 0
			-- A special band's light would tint the ports, which are told apart by colour (D17).
			for _, extra in part:GetChildren() do
				if extra:IsA("BillboardGui") or extra:IsA("Light") then
					extra.Enabled = not ghost
				end
			end
			if string.find(part.Name, "_Beam$") or string.find(part.Name, "_Ring$") then
				part.LocalTransparencyModifier = if ghost then 1 else 0
			end
		end
	end
end

local function step(dt: number)
	local closeUp = WireCamera.isOpen()
	local camera = Workspace.CurrentCamera
	local now, serverNow = os.clock(), Workspace:GetServerTimeNow()
	for model, f in figures do
		local walk = f.walk
		if walk then
			local distance = math.max(0, serverNow - f.startsAt) * SPEED
			local p, direction = Walk.at(walk, distance)
			local at = Vector3.new(p.x, p.y, p.z)
			setGhost(f, closeUp)
			if (at - camera.CFrame.Position).Magnitude < VIEW_DISTANCE then
				local walking = distance < walk.length and direction ~= nil
				local goal = if walking then Vector3.new(direction.x, 0, direction.z) else f.look
				local facing = f.facing or goal
				-- Turning right round goes by the side, not through zero.
				if facing:Dot(goal) < -0.98 then
					facing = (facing + Vector3.new(-facing.Z, 0, facing.X) * 0.3).Unit
				end
				facing = facing:Lerp(goal, 1 - math.exp(-TURN * dt)).Unit
				f.facing = facing
				local root = CFrame.lookAlong(at, facing)
				if f.hip > 0 then
					model:PivotTo(root + Vector3.new(0, f.hip, 0))
				else
					local stride = if walking then distance else nil
					local joints = pose(
						f,
						now,
						model:GetAttribute("Playing") == true,
						model:GetAttribute("Plays"),
						stride
					)
					for i, name in f.names do
						f.frames[i] = root * (joints[name] or CFrame.identity) * f.rest[i]
					end
					Workspace:BulkMoveTo(f.parts, f.frames, Enum.BulkMoveMode.FireCFrameChanged)
				end
			else
				f.facing = nil
			end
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
