--!strict
-- Things in the Music Store that have no imported model (D37): coiled premium cables, the cases that
-- stand in for gear not sold yet, a drum kit and a keyboard, and the store itself in miniature for its
-- key on the HUD. Built from a few parts, for the store in the world and for the pictures on cards.
-- Pivot at the bottom centre, front towards -Z, like the models.
local hex = Color3.fromHex
local CHARCOAL, GRAPHITE, SILVER = hex("#2B2A2E"), hex("#45434A"), hex("#BDB8B1")
local AMBER, CREAM, BRICK = hex("#F2A33A"), hex("#F3E7D1"), hex("#A55642")
local GLASS = hex("#A9D3DC")

local StoreProps = {}

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function box(
	parent: Instance,
	name: string,
	color: Color3,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number
): Part
	local size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
	return part(parent, name, size, CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color)
end

-- A drum: `at` is the middle of one end, `along` the direction and length.
local function drum(
	parent: Instance,
	name: string,
	color: Color3,
	at: Vector3,
	along: Vector3,
	radius: number
)
	local up = if math.abs(along.Unit.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local cf = CFrame.lookAlong(at + along / 2, along, up) * CFrame.Angles(0, math.pi / 2, 0)
	local p = part(parent, name, Vector3.new(along.Magnitude, radius * 2, radius * 2), cf, color)
	p.Shape = Enum.PartType.Cylinder
end

local function beam(parent: Instance, name: string, color: Color3, a: Vector3, b: Vector3, thick: number)
	local size = Vector3.new(thick, thick, (b - a).Magnitude)
	part(parent, name, size, CFrame.lookAt((a + b) / 2, b), color)
end

local function model(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	return m
end

-- A road case, for gear that is not sold yet.
local function case(): Model
	local m = model("Case")
	for _, y in { 0, 1.1, 1.75 } do
		box(m, "CaseFrame", SILVER, -1.3, y, -0.8, 1.3, y + 0.15, 0.8)
	end
	box(m, "Case", CHARCOAL, -1.25, 0.15, -0.75, 1.25, 1.1, 0.75)
	box(m, "Case", CHARCOAL, -1.25, 1.25, -0.75, 1.25, 1.75, 0.75)
	for _, x in { -0.65, 0.65 } do
		box(m, "CaseLock", AMBER, x - 0.15, 0.95, -0.92, x + 0.15, 1.42, -0.8)
	end
	return m
end

-- A coiled cable with its tie. The plug model stands in the middle (added by the caller).
local function coil(): Model
	local m = model("Coil")
	local n, r = 10, 0.62
	for i = 0, n - 1 do
		local a, b = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
		beam(
			m,
			"Coil",
			GRAPHITE,
			Vector3.new(r * math.cos(a), 0.12, r * math.sin(a)),
			Vector3.new(r * math.cos(b), 0.12, r * math.sin(b)),
			0.22
		)
	end
	box(m, "CoilTie", AMBER, -0.14, 0.02, -0.78, 0.14, 0.27, -0.48)
	return m
end

local function drums(): Model
	local m = model("Drums")
	local y, c = Vector3.yAxis, GRAPHITE
	drum(m, "Kick", c, Vector3.new(0, 1.3, -0.7), Vector3.new(0, 0, 1.4), 1.25)
	drum(m, "Tom", c, Vector3.new(-0.8, 2.7, 0.2), y * 0.8, 0.6)
	drum(m, "Tom", c, Vector3.new(0.8, 2.7, 0.2), y * 0.8, 0.6)
	drum(m, "Snare", c, Vector3.new(-1.9, 1.3, -0.3), y * 0.6, 0.7)
	drum(m, "FloorTom", c, Vector3.new(2, 0.3, -0.1), y * 1.6, 0.8)
	drum(m, "Stand", SILVER, Vector3.new(-2.3, 0, 0.8), y * 4, 0.07)
	drum(m, "Cymbal", c, Vector3.new(-2.3, 4, 0.8), y * 0.1, 1)
	drum(m, "Stand", SILVER, Vector3.new(2.4, 0, 1.1), y * 4.3, 0.07)
	drum(m, "Cymbal", c, Vector3.new(2.4, 4.3, 1.1), y * 0.1, 1)
	return m
end

local function keys(): Model
	local m = model("Keys")
	beam(m, "Leg", SILVER, Vector3.new(-1.4, 0, 0), Vector3.new(1.4, 2.5, 0), 0.16)
	beam(m, "Leg", SILVER, Vector3.new(1.4, 0, 0.18), Vector3.new(-1.4, 2.5, 0.18), 0.16)
	box(m, "Keyboard", GRAPHITE, -2.2, 2.55, -0.7, 2.2, 2.95, 0.6)
	box(m, "White", CREAM, -2, 2.95, -0.65, 2, 3, 0)
	return m
end

-- The store in miniature, about 5.6 wide.
local function store(): Model
	local m = model("Store")
	box(m, "Ground", hex("#9A948C"), -3.2, -0.1, -3.6, 3.2, 0, 2.6)
	box(m, "Walls", BRICK, -2.8, 0, -1.8, 2.8, 1.6, 2.4)
	box(m, "Roof", CHARCOAL, -2.8, 1.6, -1.6, 2.8, 1.7, 2.4)
	box(m, "Glass", GLASS, -2.3, 1.7, -1.2, 2.3, 1.95, 2)
	box(m, "Front", CHARCOAL, -2.8, 0, -2, 2.8, 2, -1.8)
	for _, x in { -1.6, 1.6 } do
		box(m, "Window", GLASS, x - 0.75, 0.25, -2.04, x + 0.75, 1.1, -2)
		box(m, "Ledge", AMBER, x - 0.8, 0.18, -2.08, x + 0.8, 0.25, -2)
	end
	box(m, "Door", hex("#B9844F"), -0.55, 0, -2.04, 0.55, 1.1, -2)
	box(m, "Trim", AMBER, -2.8, 1.18, -2.05, 2.8, 1.23, -2)
	box(m, "Frame", AMBER, -2.45, 1.32, -2.05, 2.45, 1.92, -2)
	box(m, "Sign", CREAM, -2.4, 1.37, -2.08, 2.4, 1.87, -2.04)
	box(m, "Name", CHARCOAL, -1.2, 1.52, -2.11, 1.3, 1.72, -2.08)
	for _, x in { -2, -1.6, 1.7 } do
		drum(m, "Knob", CHARCOAL, Vector3.new(x, 1.62, -2.08), Vector3.new(0, 0, -0.08), 0.14)
	end
	box(m, "Handle", hex("#6F4429"), -0.8, 2.2, -1.95, 0.8, 2.3, -1.85)
	return m
end

local BUILD: { [string]: () -> Model } =
	{ case = case, coil = coil, drums = drums, keys = keys, store = store }

function StoreProps.build(name: string): Model
	local m = BUILD[name]()
	m.WorldPivot = CFrame.identity
	return m
end

return StoreProps
