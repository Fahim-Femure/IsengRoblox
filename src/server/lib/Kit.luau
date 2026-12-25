--!strict
-- Plain parts for everything in the town that is only there to be looked at: no collisions, no taps, until
-- `Kit.solid` makes one of them stand in the way.
local M = Enum.Material

local Kit = {}

export type Kit = {
	world: (x: number, y: number, z: number) -> Vector3,
	-- x, z: middle; y: underside. Turns are in degrees, around the middle of the piece; `rz` clockwise.
	box: (
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		color: Color3,
		material: Enum.Material?,
		rx: number?,
		ry: number?,
		rz: number?
	) -> Part,
	drum: (
		x: number,
		y: number,
		z: number,
		r: number,
		h: number,
		color: Color3,
		material: Enum.Material?
	) -> Part,
	-- A disc that stands upright and looks at the street; z: its front.
	disc: (
		x: number,
		y: number,
		z: number,
		r: number,
		d: number,
		color: Color3,
		material: Enum.Material?
	) -> Part,
	ball: (x: number, y: number, z: number, r: number, color: Color3, material: Enum.Material?) -> Part,
	-- A round bar from one point to another.
	bar: (
		a: { number },
		b: { number },
		thick: number,
		color: Color3,
		material: Enum.Material?
	) -> Part,
	-- A piece at `cf`, in the frame of the kit: its own X runs to the left.
	put: (
		shape: "Block" | "Cylinder" | "Ball" | "Wedge",
		cf: CFrame,
		size: Vector3,
		color: Color3,
		material: Enum.Material?
	) -> BasePart,
	wedge: (
		cf: CFrame,
		w: number,
		h: number,
		d: number,
		color: Color3,
		material: Enum.Material?,
		corner: boolean?
	) -> BasePart,
}

-- Players cannot walk through this one.
function Kit.solid(p: BasePart): BasePart
	p.CanCollide = true
	p.CanQuery = true
	return p
end

-- Pieces called `name` in `folder`, around `at`.
function Kit.at(at: CFrame, folder: Instance, name: string): Kit
	local function finish(p: BasePart, cf: CFrame, color: Color3, material: Enum.Material?)
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CFrame = at * cf
		p.Color = color
		p.Material = material or M.SmoothPlastic
		-- The shadow of something small costs as much as that of a house, and nobody sees that of a stripe of paint.
		local size = p.Size
		p.CastShadow = p.Material ~= M.Neon and size.Magnitude > 4 and math.min(size.X, size.Y, size.Z) > 0.1
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = folder
	end
	local function round(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Size = size
		finish(p, cf, color, material)
		return p
	end
	-- Seen from the street the frame's own X runs to the left.
	return {
		world = function(x, y, z)
			return at * Vector3.new(-x, y, z)
		end,
		box = function(x, y, z, w, h, d, color, material, rx, ry, rz)
			local p = Instance.new("Part")
			p.Size = Vector3.new(w, h, d)
			local turn = CFrame.Angles(math.rad(rx or 0), math.rad(-(ry or 0)), math.rad(rz or 0))
			finish(p, CFrame.new(-x, y + h / 2, z) * turn, color, material)
			return p
		end,
		drum = function(x, y, z, r, h, color, material)
			local cf = CFrame.new(-x, y + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2)
			return round(Vector3.new(h, 2 * r, 2 * r), cf, color, material)
		end,
		disc = function(x, y, z, r, d, color, material)
			local cf = CFrame.new(-x, y, z + d / 2) * CFrame.Angles(0, math.pi / 2, 0)
			return round(Vector3.new(d, 2 * r, 2 * r), cf, color, material)
		end,
		ball = function(x, y, z, r, color, material)
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Size = Vector3.new(2 * r, 2 * r, 2 * r)
			finish(p, CFrame.new(-x, y, z), color, material)
			return p
		end,
		bar = function(a, b, thick, color, material)
			local from, to = Vector3.new(-a[1], a[2], a[3]), Vector3.new(-b[1], b[2], b[3])
			local length = (to - from).Magnitude
			local up = if math.abs((to - from).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
			local cf = CFrame.lookAt((from + to) / 2, to, up) * CFrame.Angles(0, math.pi / 2, 0)
			return round(Vector3.new(length, thick, thick), cf, color, material)
		end,
		put = function(shape, cf, size, color, material)
			local p: BasePart = if shape == "Wedge" then Instance.new("WedgePart") else Instance.new("Part")
			if shape ~= "Wedge" then
				(p :: Part).Shape = (Enum.PartType :: any)[shape]
			end
			p.Size = size
			finish(p, cf, color, material)
			return p
		end,
		wedge = function(cf, w, h, d, color, material, corner)
			local p: BasePart = if corner then Instance.new("CornerWedgePart") else Instance.new("WedgePart")
			p.Size = Vector3.new(w, h, d)
			finish(p, cf, color, material)
			return p
		end,
	}
end

return Kit
