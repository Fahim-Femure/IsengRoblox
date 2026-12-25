--!strict
-- The item being placed or moved (D36): its model on the spot it would stand on, and a plate under it
-- that shows how much floor it takes, where its ports face, and whether it fits (green) or not (red).
-- An item that already stands in the room is moved itself, on this screen only, so its cables follow.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local visuals = require(Shared:WaitForChild("config"):WaitForChild("deviceVisuals") :: ModuleScript) :: any
local ModelThumb =
	require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("ModelThumb") :: ModuleScript) :: any
local Room = require(script.Parent:WaitForChild("Room") :: ModuleScript) :: any

local FITS = Color3.fromRGB(0x5C, 0xC0, 0x6A)
local BLOCKED = Color3.fromRGB(0xE0, 0x45, 0x3A)
local FRONT = Color3.fromRGB(0xFA, 0xF6, 0xEF)
local FOLLOW = 26 -- how quickly the model reaches a new spot
local CLOSE = 0.004 -- studs; near enough

export type Preview = {
	setSpot: (spot: any, ok: boolean) -> (),
	update: (dt: number) -> boolean, -- true while it is moving
	alive: () -> boolean,
	remove: (placed: boolean) -> (),
}

local GearPreview = {}

local function plain(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

local function slab(name: string, size: Vector3, color: Color3, transparency: number, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Transparency = transparency
	p.Material = Enum.Material.SmoothPlastic
	plain(p)
	p.Parent = parent
	return p
end

-- The look of an item that is not in the world yet, with its pivot where `Room.itemFrame` puts it.
local function build(defId: string): Model
	local v = visuals[defId]
	local model = Instance.new("Model")
	model.Name = "Preview"
	local function add(name: string?, at: CFrame, scale: number): boolean
		local source = if name then ModelThumb.source(name) else nil
		if not source then
			return false
		end
		local copy = source:Clone()
		copy:ScaleTo(scale)
		copy:PivotTo(at)
		for _, inst in copy:GetDescendants() do
			if inst:IsA("BasePart") then
				plain(inst)
			end
		end
		copy.Parent = model
		return true
	end
	local lift = if v.stand then v.standHeight * v.scale else 0
	local turn = CFrame.Angles(0, if v.turned then math.pi else 0, 0)
	local found = add(UiModels.device(defId), CFrame.new(0, lift, 0) * turn, v.scale)
	if v.stand then
		add(UiModels.stand(defId), CFrame.identity, v.scale)
	end
	if v.elevation > 0 and not v.wall then
		for _, x in UiModels.desks(v.size[1]) do
			add(UiModels.DESK, CFrame.new(x, -v.elevation, 0), v.elevation / UiModels.DESK_HEIGHT)
		end
	end
	if not found then
		local c = v.color
		local size = Vector3.new(v.size[1], v.size[2], v.size[3])
		local block = slab("Block", size, Color3.fromRGB(c[1], c[2], c[3]), 0, model)
		block.CFrame = CFrame.new(0, size.Y / 2, 0)
	end
	model.WorldPivot = CFrame.identity
	return model
end

-- `standing`: the item's model in the world, if it is placed already.
function GearPreview.new(floor: BasePart, defId: string, spot: any, standing: Model?): Preview
	local v = visuals[defId]
	local folder = Instance.new("Folder")
	folder.Name = "GearPreview"
	folder.Parent = Workspace

	local model = standing or build(defId)
	if not standing then
		model.Parent = folder
	end
	local target = Room.itemFrame(floor, spot, v.elevation)
	local shown = target
	local home = model:GetPivot()
	local offset = if standing then target:ToObjectSpace(home) else CFrame.identity

	-- The plate: under gear on the floor, behind a poster on the wall.
	local half, front, back = Layout.footprint(defId)
	local plate: Part
	local plateAt: CFrame
	local edge: Part? = nil
	local edgeAt = CFrame.identity
	if v.wall then
		plate = slab("Plate", Vector3.new(v.size[1] + 0.5, v.size[2] + 0.5, 0.06), FITS, 0.4, folder)
		plateAt = CFrame.new(0, v.size[2] / 2, 0.05)
	else
		local down = -v.elevation + 0.05
		plate = slab("Plate", Vector3.new(half * 2, 0.06, front + back), FITS, 0.45, folder)
		plateAt = CFrame.new(0, down, (back - front) / 2)
		if not Layout.isFlat(defId) then
			local strip = slab("Front", Vector3.new(half * 2, 0.08, 0.3), FRONT, 0, folder)
			strip.Material = Enum.Material.Neon
			edge = strip
			edgeAt = CFrame.new(0, down, -front + 0.15)
		end
	end

	local function put(at: CFrame)
		model:PivotTo(at * offset)
		plate.CFrame = at * plateAt
		if edge then
			edge.CFrame = at * edgeAt
		end
	end
	put(target)

	return {
		setSpot = function(next: any, ok: boolean)
			target = Room.itemFrame(floor, next, v.elevation)
			plate.Color = if ok then FITS else BLOCKED
		end,
		update = function(dt: number): boolean
			local near = (target.Position - shown.Position).Magnitude < CLOSE
				and target.LookVector:Dot(shown.LookVector) > 0.99999
			if shown == target then
				return false
			end
			shown = if near then target else shown:Lerp(target, 1 - math.exp(-FOLLOW * dt))
			put(shown)
			return true
		end,
		alive = function(): boolean
			return model:IsDescendantOf(Workspace)
		end,
		remove = function(placed: boolean)
			if standing and not placed and model.Parent then
				model:PivotTo(home)
			end
			folder:Destroy() -- with the model, if it was only a preview
		end,
	}
end

return GearPreview
