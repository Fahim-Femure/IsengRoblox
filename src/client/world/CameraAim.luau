--!strict
-- Puts the follow camera behind the character after it was moved somewhere else.
--
-- The touch camera turns towards where it was a frame ago and keeps that in its own memory, so after a
-- jump it would undo any new direction. Switching it off for a frame clears that memory.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BACK = 12
local HEAD = Vector3.new(0, 2, 0)

local CameraAim = {}

-- `raise`: how much higher than the head the camera sits. Yields for a frame.
function CameraAim.behind(root: BasePart, raise: number)
	local camera = Workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local head = root.Position + HEAD
	local view = CFrame.lookAt(head - root.CFrame.LookVector * BACK + Vector3.new(0, raise, 0), head)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = view
	RunService.RenderStepped:Wait()
	camera.CFrame = view
	camera.CameraType = Enum.CameraType.Custom
end

return CameraAim
