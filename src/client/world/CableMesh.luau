--!strict
-- A cable you can see: a tube of short cylinders along the points of shared/signal/CablePath, and the
-- 3D plugs on its ends (D35). Local parts only, never in the way of taps or feet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiModels = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript
) :: any

local PLUG_SCALE = 2.1
local PLUG_LENGTH = 0.6 * PLUG_SCALE -- from the tip to where the cable comes out
local PLUG_IN = 0.3 -- studs from a port's centre to the tip of a plug in it
local PLUG_DROOP = 0.35 -- plugs hang down a little

export type Tube = {
	draw: (points: { any }, color: Color3, radius: number) -> (),
	clear: () -> (),
}

local CableMesh = {}

local function plain(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

function CableMesh.toPoint(v: Vector3): any
	return { x = v.X, y = v.Y, z = v.Z }
end

-- A tube that can be redrawn every frame; its parts are reused.
function CableMesh.tube(parent: Instance): Tube
	local parts: { Part } = {}
	local shown = 0
	local function hideFrom(first: number)
		for i = first, shown do
			parts[i].Parent = nil
		end
		shown = math.min(shown, first - 1)
	end
	return {
		draw = function(points: { any }, color: Color3, radius: number)
			local n = #points - 1
			for i = 1, n do
				local p = parts[i]
				if not p then
					p = Instance.new("Part")
					p.Name = "Cable"
					p.Shape = Enum.PartType.Cylinder
					p.Material = Enum.Material.SmoothPlastic
					plain(p)
					parts[i] = p
				end
				local a = Vector3.new(points[i].x, points[i].y, points[i].z)
				local b = Vector3.new(points[i + 1].x, points[i + 1].y, points[i + 1].z)
				local length = (b - a).Magnitude
				if length > 1e-3 then
					-- A little longer than the gap, so the bends close.
					p.Size = Vector3.new(length + radius, radius * 2, radius * 2)
					p.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
				end
				p.Color = color
				if i > shown then
					p.Parent = parent
				end
			end
			shown = math.max(shown, n)
			hideFrom(n + 1)
		end,
		clear = function()
			hideFrom(1)
		end,
	}
end

-- A plug for this connector, or a plain dark one if the models are not imported.
function CableMesh.plug(connector: string, parent: Instance): PVInstance
	local folder = ReplicatedStorage:FindFirstChild(UiModels.FOLDER)
	local source = folder and folder:FindFirstChild(UiModels.plugs[connector] or "")
	if source and source:IsA("Model") then
		local model = source:Clone()
		model:ScaleTo(PLUG_SCALE)
		for _, inst in model:GetDescendants() do
			if inst:IsA("BasePart") then
				plain(inst)
			end
		end
		model.Parent = parent
		return model
	end
	local p = Instance.new("Part")
	p.Name = "Plug"
	p.Size = Vector3.new(0.3, PLUG_LENGTH, 0.3)
	p.PivotOffset = CFrame.new(0, -PLUG_LENGTH / 2, 0)
	p.Color = Color3.fromRGB(0x2B, 0x2A, 0x2E)
	p.Material = Enum.Material.SmoothPlastic
	plain(p)
	p.Parent = parent
	return p
end

-- Puts a plug with its tip at `tip` and its cable end towards `away`. Returns where the cable starts.
function CableMesh.placePlug(plug: PVInstance, tip: Vector3, away: Vector3): Vector3
	local up = away.Unit
	local side = up:Cross(if math.abs(up.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis).Unit
	plug:PivotTo(CFrame.fromMatrix(tip, side, up))
	return tip + up * PLUG_LENGTH
end

-- Puts a plug into a port that opens towards `out` (level, unit length).
function CableMesh.plugInto(plug: PVInstance, port: Vector3, out: Vector3): Vector3
	return CableMesh.placePlug(plug, port + out * PLUG_IN, out - Vector3.yAxis * PLUG_DROOP)
end

return CableMesh
