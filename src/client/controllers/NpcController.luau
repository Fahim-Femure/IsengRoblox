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
local Pose = require(script.Parent.Parent:WaitForChild("world"):WaitForChild("Pose") :: ModuleScript) :: any
local WireCamera =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("WireCamera") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local VIEW_DISTANCE = 220
local SPEED = plotConfig.visitors.speed
local TURN = 9 -- how quickly a figure turns
local GHOST = 0.65
local PART_COUNT = 15
local SIT_SPEED = 5 -- per second

type Figure = {
	parts: { BasePart },
	names: { string }, -- R15 name of each part, same order
	rest: { CFrame }, -- of each part from the feet
	frames: { CFrame },
	hip: number, -- height of a plain rig's pivot; it is moved as a whole
	walk: any?, -- Walk in world coordinates
	startsAt: number, -- server time
	look: Vector3, -- the way it looks when it has arrived
	sits: boolean, -- and whether it sits down there
	seated: number, -- 0..1, how far it sat down
	facing: Vector3?, -- the way it looks now
	phase: number, -- so two NPCs never move in step
	ghost: boolean, -- see-through, so it does not hide the ports in the close-up
}

local NpcController = {}

local figures: { [Model]: Figure } = {}

-- Takes over the way the server sent.
local function follow(model: Model, f: Figure)
	local path, startsAt = model:GetAttribute("Path"), model:GetAttribute("StartsAt")
	local look = model:GetAttribute("Look")
	if typeof(path) == "string" and typeof(startsAt) == "number" and typeof(look) == "Vector3" then
		f.walk, f.startsAt, f.look = Walk.decode(path), startsAt, look
		f.sits = model:GetAttribute("Sits") == true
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
		sits = false,
		seated = 0,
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
				-- Down onto the seat once they have turned round, and up again before the first step.
				local turned = not walking and facing:Dot(goal) > 0.96
				local wish = if f.sits and turned then 1 else 0
				f.seated += math.clamp(wish - f.seated, -2 * SIT_SPEED * dt, SIT_SPEED * dt)
				if f.hip > 0 then
					model:PivotTo(root + Vector3.new(0, f.hip, 0))
				else
					local stride = if walking then distance else nil
					local joints = Pose.at(
						f.phase,
						f.seated,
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
				f.facing, f.seated = nil, 0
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
