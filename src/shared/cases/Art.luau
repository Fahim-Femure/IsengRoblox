--!strict
-- Builds the Encore models (D56) from plain parts: the cases, the twelve instruments, whoever plays them, and their
-- auras. The shapes come from art/blender/encore, written as text by to_parts.py into the folder "art" beside this
-- file, so nothing has to be uploaded to Roblox. The server builds what stands on a plot with it, every screen the
-- auras and the pictures in the shop.
local folder = script.Parent:WaitForChild("art")

-- `own`: this one takes the colour of the aura it belongs to.
export type Shape = {
	kind: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	clear: number,
	own: boolean,
}
-- What moves as one in an aura, by its name in the script it was made with.
export type Piece = { kind: string, shapes: { Shape } }

local Art = {}

local OWN = "00FF00" -- stands for the colour of an aura
local MATERIAL: { [string]: Enum.Material } = {
	n = Enum.Material.Neon,
	g = Enum.Material.Glass,
	m = Enum.Material.Metal,
	s = Enum.Material.SmoothPlastic,
	f = Enum.Material.Fabric,
}

type Paint = { material: Enum.Material, color: Color3, clear: number, own: boolean }
type Model = { palette: { Paint }, [string]: any }
local models: { [string]: Model } = {}
local read: { [string]: { Shape } } = {}
local pieces: { [string]: { Piece } } = {}

-- The table of a file the converter wrote, with its colours ready to use.
function Art.read(raw: any): Model
	local palette: { Paint } = {}
	for _, code in string.split(raw.palette, " ") do
		table.insert(palette, {
			material = MATERIAL[string.sub(code, 1, 1)],
			color = Color3.fromHex(string.sub(code, 2, 7)),
			clear = (tonumber(string.sub(code, 8, 9)) or 0) / 100,
			own = string.sub(code, 2, 7) == OWN,
		})
	end
	local known = table.clone(raw)
	known.palette = palette
	return known
end

local function model(name: string): Model
	local known = models[name]
	if not known then
		known = Art.read(require(folder:WaitForChild(name) :: ModuleScript) :: any)
		models[name] = known
	end
	return known
end

-- "B3 1.2 .4 1 0 2 0 0 0 0": the shape, its colour, its size, where it is and three quarters of a quaternion.
local function shape(line: string, palette: { Paint }): Shape
	local n: { number } = {}
	for word in string.gmatch(string.sub(line, 2), "%S+") do
		table.insert(n, tonumber(word) or 0)
	end
	local paint = palette[n[1]]
	local x, y, z = n[8], n[9], n[10]
	local w = math.sqrt(math.max(0, 1 - x * x - y * y - z * z))
	return {
		kind = string.sub(line, 1, 1),
		size = Vector3.new(n[2], n[3], n[4]),
		cf = CFrame.new(n[5], n[6], n[7], x, y, z, w),
		color = paint.color,
		material = paint.material,
		clear = paint.clear,
		own = paint.own,
	}
end

-- The shapes of one field of such a table.
function Art.shapesIn(m: any, field: string): { Shape }
	local list = {}
	for line in string.gmatch(m[field], "[^\n]+") do
		table.insert(list, shape(line, m.palette))
	end
	return list
end

-- All shapes of one model: "tool" or "player" of an instrument, "closed" or "open" of a case.
function Art.shapes(name: string, part: string): { Shape }
	local key = name .. "/" .. part
	if not read[key] then
		read[key] = Art.shapesIn(model(name), part)
	end
	return read[key]
end

-- The aura of an instrument, around whoever plays it.
function Art.aura(name: string): { Piece }
	if not pieces[name] then
		local m = model(name)
		local list = {}
		for line in string.gmatch(m.aura, "[^\n]+") do
			local kind, rest = string.match(line, "^(.-)|(.*)$")
			local shapes = {}
			for one in string.gmatch(rest or "", "[^;]+") do
				table.insert(shapes, shape(one, m.palette))
			end
			table.insert(list, { kind = kind or "", shapes = shapes })
		end
		pieces[name] = list
	end
	return pieces[name]
end

-- One shape as a part, `at` the origin of its model. `scale`: of the whole model.
function Art.part(s: Shape, at: CFrame, scale: number, parent: Instance, own: Color3?): BasePart
	local p: BasePart
	if s.kind == "W" then
		p = Instance.new("WedgePart")
	elseif s.kind == "K" then
		p = Instance.new("CornerWedgePart")
	else
		local round = Instance.new("Part")
		if s.kind == "C" then
			round.Shape = Enum.PartType.Cylinder
		elseif s.kind == "S" then
			round.Shape = Enum.PartType.Ball
		end
		p = round
	end
	p.Size = s.size * scale
	p.CFrame = at * CFrame.new(s.cf.Position * scale) * s.cf.Rotation
	p.Color = if s.own and own then own else s.color
	p.Material = s.material
	p.Transparency = s.clear
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = s.material ~= Enum.Material.Neon and s.size.Magnitude * scale > 1.6
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if s.kind == "E" then -- a ball of three different widths
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = parent
	return p
end

function Art.build(name: string, part: string, at: CFrame, scale: number, parent: Instance, own: Color3?)
	for _, s in Art.shapes(name, part) do
		Art.part(s, at, scale, parent, own)
	end
end

-- The same as a model of its own, for a picture (ui/ModelThumb).
function Art.model(name: string, part: string): Model
	local m = Instance.new("Model")
	m.Name = name .. "_" .. part
	Art.build(name, part, CFrame.identity, 1, m)
	return m :: any
end

return Art
