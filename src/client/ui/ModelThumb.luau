--!strict
-- A small still picture of a 3D model (ViewportFrame). Models come from ReplicatedStorage.UiModels;
-- if one is missing (Assets not imported) the frame just stays empty.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiModels = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript
) :: any

local StoreProps = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ui"):WaitForChild("StoreProps") :: ModuleScript
) :: any

local BandArt = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ui"):WaitForChild("BandArt") :: ModuleScript
) :: any

local FOV = 20
local DEVICE_VIEW = Vector3.new(-0.62, 0.36, -0.7).Unit -- from the front (-Z), a little above
local NPC_VIEW = Vector3.new(-0.42, 0.16, -0.9).Unit
local SILHOUETTE = Color3.fromRGB(0x2B, 0x2A, 0x2E)
local BUST_ZOOM = 1.15 -- frame height in head heights
local HAT_ZOOM = 1.62 -- of somebody in a band out of plain parts: what is on the head is half of who they are

local ModelThumb = {}

local made: { [string]: Model } = {}

-- The model with this name: a copy the server put there, or one that is made here (shared/ui/Instruments, BandArt). To
-- be cloned, not used.
function ModelThumb.source(name: string): Model?
	local folder = ReplicatedStorage:FindFirstChild(UiModels.FOLDER)
	local model = folder and folder:FindFirstChild(name)
	if model and model:IsA("Model") then
		return model
	end
	if not made[name] then
		local prop = UiModels.propOf(name)
		if prop then
			made[name] = StoreProps.build(prop)
		elseif BandArt.has(name) then
			made[name] = BandArt.model(name, if UiModels.isNpc(name) then "bust" else "whole")
		end
	end
	return made[name]
end
local source = ModelThumb.source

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

local function lit(parent: Instance): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = "Picture"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(190, 184, 176)
	view.LightColor = Color3.fromRGB(255, 246, 232)
	view.LightDirection = Vector3.new(0.5, -1, 0.8)
	view.Parent = parent
	return view
end

-- Models that turn on their card, all moved by one connection.
local TURN_SPEED = 0.7 -- radians per second
local turning: { [ViewportFrame]: { model: Model, home: CFrame } } = {}
local connection: RBXScriptConnection? = nil

local function turnAll()
	local angle = CFrame.Angles(0, os.clock() * TURN_SPEED, 0)
	for view, t in turning do
		if view:IsDescendantOf(game) then
			t.model:PivotTo(angle * t.home)
		else
			turning[view] = nil
		end
	end
	if next(turning) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- Shows a model of the caller's own, seen from its front; with `spin` it turns slowly.
function ModelThumb.show(parent: Instance, model: Model, spin: boolean): ViewportFrame
	local view = lit(parent)
	model.Parent = view
	local box, size = model:GetBoundingBox()
	-- The middle of the model at the origin, so it turns on the spot.
	local home = CFrame.new(-box.Position) * model:GetPivot()
	model:PivotTo(home)
	local rotation = CFrame.lookAt(DEVICE_VIEW, Vector3.zero).Rotation
	local half = extents(box.Rotation, size, rotation)
	if spin then
		local across = math.sqrt(size.X ^ 2 + size.Z ^ 2) / 2
		half = Vector3.new(across, math.max(half.Y, size.Y / 2 + across * DEVICE_VIEW.Y), across)
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	local ratio = 1 -- height of the view per width; corrected once the frame has its size
	local function aim()
		local s = view.AbsoluteSize
		if s.X > 1 and s.Y > 1 then
			ratio = s.X / s.Y
		end
		local reach = math.max(half.X / ratio, half.Y) / math.tan(math.rad(FOV / 2)) * 1.08
		camera.CFrame = CFrame.lookAt(DEVICE_VIEW * (reach + half.Z), Vector3.zero)
	end
	aim()
	view:GetPropertyChangedSignal("AbsoluteSize"):Connect(aim)
	camera.Parent = view
	view.CurrentCamera = camera
	if spin then
		turning[view] = { model = model, home = home }
		connection = connection or RunService.RenderStepped:Connect(turnAll)
	end
	return view
end

-- `silhouette` shows the model as a dark shape (gear the player does not own yet).
function ModelThumb.new(parent: Instance, name: string?, silhouette: boolean?): ViewportFrame
	local view = lit(parent)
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
				if original:GetAttribute(BandArt.TOP) then
					box, size = head.CFrame * CFrame.new(0, head.Size.Y * 0.16, 0), head.Size * HAT_ZOOM
				else
					box, size = head.CFrame * CFrame.new(0, -head.Size.Y * 0.12, 0), head.Size * BUST_ZOOM
				end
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
	return view
end

return ModelThumb
