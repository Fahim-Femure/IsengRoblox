--!strict
-- Walking and running: Shift (or the pressed stick of a gamepad) runs, on a phone the thumbstick held at its edge
-- does. Shift Lock is off, it would take the same key.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared:WaitForChild("config"):WaitForChild("movement") :: ModuleScript) :: any
local Sprint = require(Shared:WaitForChild("move"):WaitForChild("Sprint") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local MoveController = {}

local state = Sprint.new()
local boost = 1 -- an admin may be faster (AdminController)
local walked, told = 0, false
local viewSet = false

local function runKey(): boolean
	if UserInputService:GetFocusedTextBox() then
		return false
	end
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL3)
end

-- Walks and runs this many times faster.
function MoveController.setBoost(times: number)
	boost = times
end

local function hint(moving: boolean, dt: number)
	if told or not UserInputService.KeyboardEnabled then
		return
	elseif state.share > 0.5 then
		told = true
	elseif moving then
		walked += dt
		if walked >= config.hintSeconds then
			told = true
			HudController.showMessage("Hold Shift to run.", "info")
		end
	end
end

local function step(dt: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local push = humanoid.MoveDirection.Magnitude
	local moving = push > 0.05
	Sprint.step(state, {
		moving = moving,
		key = runKey(),
		touch = UserInputService:GetLastInputType() == Enum.UserInputType.Touch,
		push = push,
		allowed = not (humanoid.Sit or WiringController.isCloseUp() or PlacementController.isPlacing()),
	}, dt)
	humanoid.WalkSpeed = Sprint.speed(state) * boost
	hint(moving, dt)
	-- The view is only touched during a run and put back once after it: the close-up has its own camera.
	local camera = Workspace.CurrentCamera
	if camera and (state.share > 0 or viewSet) then
		camera.FieldOfView = Sprint.view(state)
		viewSet = state.share > 0
	end
end

function MoveController.start()
	Players.LocalPlayer.DevEnableMouseLock = false
	RunService:BindToRenderStep("Sprint", Enum.RenderPriority.Input.Value + 1, step)
end

return MoveController
