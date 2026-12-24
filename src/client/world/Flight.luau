--!strict
-- Flying for an admin: the character floats, goes where the camera looks, and passes through walls. Steered like
-- walking (keys, stick or thumb), Space goes up, Q or Ctrl goes down.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local config = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config"):WaitForChild("admin") :: ModuleScript
) :: any

local EASE = 9 -- per second, how quickly the speed follows the keys
local TURN = 18

local Flight = {}

local parts: { Instance } = {}
local touched: { [BasePart]: boolean } = {} -- made passable, to be solid again
local connections: { RBXScriptConnection } = {}
local flying: Humanoid? = nil

local function down(...: Enum.KeyCode): boolean
	if UserInputService:GetFocusedTextBox() then
		return false
	end
	for _, key in { ... } do
		if UserInputService:IsKeyDown(key) then
			return true
		end
	end
	return false
end

-- Where to, as fast as it should be there.
local function wish(humanoid: Humanoid, camera: Camera): Vector3
	local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	-- MoveDirection lies on the ground, along the camera: read "forward" and "right" back out of it.
	local move = humanoid.MoveDirection
	local direction = look * move:Dot(flat) + right * move:Dot(right)
	if down(Enum.KeyCode.Space) then
		direction += Vector3.yAxis
	end
	if down(Enum.KeyCode.Q, Enum.KeyCode.LeftControl) then
		direction -= Vector3.yAxis
	end
	if direction.Magnitude < 0.05 then
		return Vector3.zero
	end
	local fast = down(Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift)
	return direction.Unit
		* math.min(1, direction.Magnitude)
		* (if fast then config.fly.fast else config.fly.speed)
end

function Flight.isOn(): boolean
	return flying ~= nil
end

function Flight.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	for _, part in parts do
		part:Destroy()
	end
	for part in touched do
		part.CanCollide = true
	end
	connections, parts, touched = {}, {}, {}
	local humanoid = flying
	flying = nil
	if humanoid and humanoid.Parent then
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

-- False if there is nobody to fly.
function Flight.start(character: Model?): boolean
	Flight.stop()
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (character and humanoid and root and root:IsA("BasePart")) or humanoid.Health <= 0 then
		return false
	end
	flying = humanoid
	humanoid.Sit = false
	humanoid.PlatformStand = true

	local at = Instance.new("Attachment")
	at.Name = "Flight"
	at.Parent = root
	local move = Instance.new("LinearVelocity")
	move.Attachment0 = at
	move.MaxForce = math.huge
	move.VectorVelocity = Vector3.zero
	move.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = at
	turn.MaxTorque = math.huge
	turn.Responsiveness = TURN
	turn.CFrame = root.CFrame.Rotation
	turn.Parent = root
	parts = { move, turn, at }

	table.insert(
		connections,
		RunService.PreSimulation:Connect(function(dt)
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			local speed = wish(humanoid, camera)
			move.VectorVelocity = move.VectorVelocity:Lerp(speed, 1 - math.exp(-EASE * dt))
			local look = camera.CFrame.LookVector
			if math.abs(look.Y) < 0.99 then
				turn.CFrame = CFrame.lookAlong(Vector3.zero, Vector3.new(look.X, 0, look.Z))
			end
			-- The humanoid makes its parts solid again every step.
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") and part.CanCollide then
					touched[part] = true
					part.CanCollide = false
				end
			end
		end)
	)
	table.insert(connections, humanoid.Died:Connect(Flight.stop))
	table.insert(
		connections,
		character.AncestryChanged:Connect(function(_, parent)
			if not parent then
				Flight.stop()
			end
		end)
	)
	return true
end

return Flight
