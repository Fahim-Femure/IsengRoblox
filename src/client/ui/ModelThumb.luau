--!strict
-- A small still picture of a 3D model (ViewportFrame). Models come from ReplicatedStorage.UiModels;
-- if one is missing (Assets not imported) the frame just stays empty.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiModels = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript
) :: any

local FOV = 20
local DEVICE_VIEW = Vector3.new(-0.62, 0.36, -0.7).Unit -- from the front (-Z), a little above
local NPC_VIEW = Vector3.new(-0.42, 0.16, -0.9).Unit
local SILHOUETTE = Color3.fromRGB(0x2B, 0x2A, 0x2E)
local BUST_ZOOM = 1.15 -- frame height in head heights

local ModelThumb = {}

local function source(name: string): Model?
	local folder = ReplicatedStorage:FindFirstChild(UiModels.FOLDER)
	local model = folder and folder:FindFirstChild(name)
	return if model and model:IsA("Model") then model else nil
end

-- Half of the box as seen from `rotation`: across, up and towards the camera.
local function extents(box: CFrame, size: Vector3, rotation: CFrame): Vector3
	local axes = { box.XVector * size.X, box.YVector * size.Y, box.ZVector * size.Z }
	local x, y, z = 0, 0, 0
	for _, axis in axes do
		x += math.abs(axis:Dot(rotation.XVector)) / 2
		y += math.abs(axis:Dot(rotation.YVector)) / 2
		z += math.abs(axis:Dot(rotation.ZVector)) / 2
	end
	return Vector3.new(x, y, z)
end

-- `silhouette` shows the model as a dark shape (gear the player does not own yet).
function ModelThumb.new(parent: Instance, name: string?, silhouette: boolean?): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = "Picture"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(190, 184, 176)
	view.LightColor = Color3.fromRGB(255, 246, 232)
	view.LightDirection = Vector3.new(0.5, -1, 0.8)
	if silhouette then
		view.ImageColor3 = SILHOUETTE
	end
	local original = name and source(name)
	if original then
		local model = original:Clone()
		model.Parent = view
		local npc = UiModels.isNpc(original.Name)
		local box, size = model:GetBoundingBox()
		if npc then
			local head = model:FindFirstChild(original.Name .. "_Head")
			if head and head:IsA("BasePart") then
				box, size = head.CFrame * CFrame.new(0, -head.Size.Y * 0.12, 0), head.Size * BUST_ZOOM
			end
		end
		local direction = if npc then NPC_VIEW else DEVICE_VIEW
		local center = box.Position
		local rotation = CFrame.lookAt(center + direction, center).Rotation
		local half = extents(box, size, rotation)
		local reach = math.max(half.X, half.Y) / math.tan(math.rad(FOV / 2)) * 1.06
		local camera = Instance.new("Camera")
		camera.FieldOfView = FOV
		camera.CFrame = CFrame.lookAt(center + direction * (reach + half.Z), center)
		camera.Parent = view
		view.CurrentCamera = camera
	end
	view.Parent = parent
	return view
end

return ModelThumb
