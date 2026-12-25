--!strict
-- The studio in the player's hand (D54): see-through, on the spot where it would stand, with its floor in green or
-- red and an arrow to its door. Also marks the parts of the plot where nothing can stand.
--
-- The lawn of a plot gives its place: plot coordinates (config/plot) are to it what room coordinates are to the
-- floor of a studio (world/Room).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local Room = require(script.Parent:WaitForChild("Room") :: ModuleScript) :: any

local FITS = Color3.fromRGB(0x5C, 0xC0, 0x6A)
local BLOCKED = Color3.fromRGB(0xE0, 0x45, 0x3A)
local DOOR = Color3.fromRGB(0xFA, 0xF6, 0xEF)
local FOLLOW = 18 -- how quickly the model reaches a new spot
local CLOSE = 0.01 -- studs; near enough
local GHOST = 0.35 -- how much can be seen through it

export type Ghost = {
	setSpot: (spot: any, ok: boolean) -> (),
	update: (dt: number) -> (),
	remove: () -> (),
}

local StudioGhost = {}

local function plain(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

local function slab(name: string, size: Vector3, color: Color3, clear: number, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Transparency = clear
	p.Material = Enum.Material.Neon
	plain(p)
	p.Parent = parent
	return p
end

-- Where the middle of the studio is in the world; its door looks along -Z (plot/Site).
function StudioGhost.frame(lawn: BasePart, spot: any): CFrame
	local at = Room.toWorld(lawn, { x = spot.x, y = 0, z = spot.z })
	return CFrame.new(at) * lawn.CFrame.Rotation * CFrame.Angles(0, math.rad(spot.r), 0)
end

local function build(def: any): Model
	local folder = ReplicatedStorage:FindFirstChild(UiModels.FOLDER)
	local source = folder and folder:FindFirstChild(UiModels.studio(def.typeId))
	local model: Model
	if source and source:IsA("Model") then
		model = source:Clone()
		for _, inst in model:GetDescendants() do
			if inst:IsA("BasePart") then
				plain(inst)
				inst.Transparency = GHOST + (1 - GHOST) * inst.Transparency
			elseif inst:IsA("LayerCollector") then
				inst:Destroy()
			end
		end
	else
		model = Instance.new("Model")
		local block = slab("Block", Vector3.new(def.size[1], 10, def.size[2]), DOOR, 0.6, model)
		block.Material = Enum.Material.SmoothPlastic
		block.CFrame = CFrame.new(0, 5, 0)
	end
	model.Name = "StudioGhost"
	return model
end

-- Areas nobody may build on, while something is in hand.
local function closed(lawn: BasePart, parent: Instance)
	for _, r in plotConfig.reserved do
		if r[3] - r[1] < lawn.Size.X then
			local plate = slab("Closed", Vector3.new(r[3] - r[1], 0.05, r[4] - r[2]), BLOCKED, 0.8, parent)
			local at = Room.toWorld(lawn, { x = (r[1] + r[3]) / 2, y = 0.25, z = (r[2] + r[4]) / 2 })
			plate.CFrame = CFrame.new(at) * lawn.CFrame.Rotation
		end
	end
end

-- `studioId`: of the studio it is, or will be.
function StudioGhost.new(lawn: BasePart, studioId: string, spot: any): Ghost
	local def = Studios.def(studioId)
	local folder = Instance.new("Folder")
	folder.Name = "StudioInHand"
	folder.Parent = Workspace
	closed(lawn, folder)

	local model = build(def)
	model.WorldPivot = CFrame.identity
	model.Parent = folder
	local light = Instance.new("Highlight")
	light.FillTransparency = 0.8
	light.OutlineTransparency = 0
	light.DepthMode = Enum.HighlightDepthMode.Occluded
	light.Adornee = model
	light.Parent = folder

	local w, d = def.size[1], def.size[2]
	local plate = slab("Plate", Vector3.new(w + 1, 0.1, d + 1), FITS, 0.55, folder)
	-- Three chevrons on the way to the door.
	local arrows: { { part: Part, at: CFrame } } = {}
	for i = 0, 2 do
		for _, side in { -1, 1 } do
			local bar = slab("Door", Vector3.new(2.6, 0.12, 0.6), DOOR, 0.1, folder)
			local at = CFrame.new(side * 0.95, 0.2, -d / 2 - 1.6 - i * 1.7) * CFrame.Angles(0, side * 0.75, 0)
			table.insert(arrows, { part = bar, at = at })
		end
	end

	local target = StudioGhost.frame(lawn, spot)
	local shown = target
	local function put(at: CFrame)
		model:PivotTo(at)
		plate.CFrame = at * CFrame.new(0, 0.15, 0)
		for _, arrow in arrows do
			arrow.part.CFrame = at * arrow.at
		end
	end
	local function paint(ok: boolean)
		local color = if ok then FITS else BLOCKED
		plate.Color, light.FillColor, light.OutlineColor = color, color, color
	end
	put(target)
	paint(true)

	return {
		setSpot = function(next: any, ok: boolean)
			target = StudioGhost.frame(lawn, next)
			paint(ok)
		end,
		update = function(dt: number)
			if shown == target then
				return
			end
			local near = (target.Position - shown.Position).Magnitude < CLOSE
				and target.LookVector:Dot(shown.LookVector) > 0.9999
			shown = if near then target else shown:Lerp(target, 1 - math.exp(-FOLLOW * dt))
			put(shown)
		end,
		remove = function()
			folder:Destroy()
		end,
	}
end

return StudioGhost
