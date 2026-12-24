--!strict
-- Things that have no imported model: coiled premium cables, the cases that stand in for gear not sold
-- yet, the store itself in miniature for its key on the HUD (D37), and the Band Room gear until its
-- models are imported (D42, deviceVisuals `prop`). Built from a few parts.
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
	local y, c = Vector3.yAxis, hex("#DE5A3E")
	local function at(px: number, py: number, pz: number): Vector3
		return Vector3.new(px, py, pz - 0.55)
	end
	drum(m, "Kick", c, at(0, 1.3, -0.7), Vector3.new(0, 0, 1.4), 1.25)
	drum(m, "KickSkin", CREAM, at(0, 1.3, -0.76), Vector3.new(0, 0, 0.08), 1.1)
	for _, x in { -0.8, 0.8 } do
		drum(m, "Tom", c, at(x, 2.7, 0.2), y * 0.8, 0.6)
		drum(m, "Skin", CREAM, at(x, 3.48, 0.2), y * 0.06, 0.55)
	end
	drum(m, "Stand", SILVER, at(-1.9, 0, -0.3), y * 1.3, 0.1)
	drum(m, "Snare", SILVER, at(-1.9, 1.3, -0.3), y * 0.6, 0.7)
	drum(m, "Skin", CREAM, at(-1.9, 1.88, -0.3), y * 0.06, 0.65)
	drum(m, "FloorTom", c, at(2, 0.3, -0.1), y * 1.6, 0.8)
	drum(m, "Skin", CREAM, at(2, 1.88, -0.1), y * 0.06, 0.75)
	drum(m, "Stand", SILVER, at(-2.3, 0, 0.8), y * 4, 0.07)
	drum(m, "Cymbal", AMBER, at(-2.3, 4, 0.8), y * 0.1, 1)
	drum(m, "Stand", SILVER, at(2.4, 0, 1.1), y * 4.3, 0.07)
	drum(m, "Cymbal", AMBER, at(2.4, 4.3, 1.1), y * 0.1, 1)
	return m
end

local function keys(): Model
	local m = model("Keys")
	beam(m, "Leg", SILVER, Vector3.new(-1.4, 0, 0), Vector3.new(1.4, 2.5, 0), 0.16)
	beam(m, "Leg", SILVER, Vector3.new(1.4, 0, 0.18), Vector3.new(-1.4, 2.5, 0.18), 0.16)
	box(m, "Keyboard", GRAPHITE, -2.2, 2.55, -0.7, 2.2, 2.95, 0.6)
	box(m, "White", CREAM, -2, 2.95, 0, 2, 3, 0.55)
	for i = 0, 9 do
		if i % 7 ~= 2 and i % 7 ~= 6 then
			local x = -1.8 + i * 0.4
			box(m, "Black", CHARCOAL, x - 0.08, 3, 0, x + 0.08, 3.06, 0.32)
		end
	end
	box(m, "Screen", AMBER, -0.5, 2.95, -0.5, 0.5, 2.99, -0.2)
	return m
end

-- A bass guitar on its stand: longer than the guitars, with four big tuners.
local function bass(): Model
	local m = model("Bass")
	local teal = hex("#2E8C86")
	beam(m, "Leg", SILVER, Vector3.new(-0.6, 0, -0.3), Vector3.new(0, 1.3, 0.25), 0.1)
	beam(m, "Leg", SILVER, Vector3.new(0.6, 0, -0.3), Vector3.new(0, 1.3, 0.25), 0.1)
	box(m, "Body", teal, -0.75, 0.45, -0.18, 0.75, 1.75, 0.18)
	box(m, "Horn", teal, -0.75, 1.75, -0.18, -0.35, 2.35, 0.18)
	box(m, "Horn", teal, 0.35, 1.75, -0.18, 0.75, 2.1, 0.18)
	box(m, "Plate", CREAM, -0.5, 0.75, -0.22, 0.5, 1.75, -0.18)
	box(m, "Pickup", CHARCOAL, -0.3, 1.1, -0.28, 0.3, 1.35, -0.22)
	box(m, "Bridge", SILVER, -0.25, 0.6, -0.28, 0.25, 0.72, -0.18)
	box(m, "Neck", hex("#6F4429"), -0.15, 1.6, -0.24, 0.15, 4.5, 0)
	box(m, "Head", teal, -0.22, 4.5, -0.22, 0.22, 5.2, 0.02)
	for i = 0, 3 do
		box(m, "Tuner", SILVER, 0.22, 4.58 + i * 0.16, -0.16, 0.42, 4.68 + i * 0.16, -0.06)
	end
	return m
end

-- The big mixer: eight faders in front, the knobs behind them.
local function mixer8(): Model
	local m = model("Mixer8")
	box(m, "Case", CHARCOAL, -2.9, 0, -1.2, 2.9, 0.5, 1.2)
	box(m, "Face", hex("#5C626B"), -2.75, 0.5, -1.1, 2.75, 0.56, 1.1)
	box(m, "Meter", CHARCOAL, -2.75, 0.5, 0.85, 2.75, 0.9, 1.2)
	for i = 0, 7 do
		local x = 2.4 - i * 0.6
		box(m, "Slot", CHARCOAL, x - 0.04, 0.56, -0.95, x + 0.04, 0.58, -0.05)
		local z = -0.75 + (i * 3 % 5) * 0.13
		box(m, "Fader", CREAM, x - 0.16, 0.56, z - 0.1, x + 0.16, 0.74, z + 0.1)
		drum(
			m,
			"Knob",
			if i < 5 then hex("#2E8C86") else AMBER,
			Vector3.new(x, 0.56, 0.2),
			Vector3.yAxis * 0.16,
			0.13
		)
		drum(m, "Knob", SILVER, Vector3.new(x, 0.56, 0.58), Vector3.yAxis * 0.16, 0.13)
	end
	box(m, "Slot", CHARCOAL, -2.55, 0.56, -0.95, -2.47, 0.58, -0.05)
	box(m, "Master", hex("#DE5A3E"), -2.69, 0.56, -0.5, -2.33, 0.76, -0.26)
	return m
end

local function strip6(): Model
	local m = model("Strip6")
	box(m, "Strip", hex("#E8E4DA"), -2.8, 0, -0.45, 2.8, 0.4, 0.45)
	for i = 0, 5 do
		local x = 2 - i * 0.84
		box(m, "Socket", CHARCOAL, x - 0.3, 0.4, -0.3, x + 0.3, 0.44, 0.3)
	end
	box(m, "Switch", hex("#DE5A3E"), -2.68, 0.4, -0.2, -2.5, 0.5, 0.2)
	return m
end

local function micStand(m: Model, height: number)
	drum(m, "Foot", CHARCOAL, Vector3.zero, Vector3.new(0, 0.12, 0), 0.65)
	drum(m, "Pole", SILVER, Vector3.new(0, 0.12, 0), Vector3.new(0, height, 0), 0.07)
end

-- A broadcast mic: a fat body lying level, with a ring round its middle.
local function broadcast(): Model
	local m = model("Broadcast")
	micStand(m, 4.5)
	box(m, "Yoke", SILVER, -0.36, 4.5, -0.06, 0.36, 4.62, 0.06)
	drum(m, "Body", CHARCOAL, Vector3.new(0, 4.95, -0.55), Vector3.new(0, 0, 1.15), 0.33)
	drum(m, "Grille", GRAPHITE, Vector3.new(0, 4.95, -0.7), Vector3.new(0, 0, 0.3), 0.36)
	drum(m, "Ring", AMBER, Vector3.new(0, 4.95, -0.08), Vector3.new(0, 0, 0.12), 0.36)
	return m
end

-- A condenser mic: a tall silver body in a square cradle, with a round pop shield in front.
local function condenser(): Model
	local m = model("Condenser")
	micStand(m, 4.1)
	for _, x in { -0.42, 0.42 } do
		box(m, "Cradle", CHARCOAL, x - 0.05, 4.3, -0.05, x + 0.05, 5.3, 0.05)
	end
	for _, y in { 4.25, 5.25 } do
		box(m, "Cradle", CHARCOAL, -0.47, y, -0.05, 0.47, y + 0.1, 0.05)
	end
	drum(m, "Body", SILVER, Vector3.new(0, 4.35, 0), Vector3.yAxis * 0.75, 0.27)
	drum(m, "Grille", hex("#D8C09C"), Vector3.new(0, 5.1, 0), Vector3.yAxis * 0.65, 0.3)
	beam(m, "Arm", SILVER, Vector3.new(0, 4.1, 0), Vector3.new(0, 4.6, -0.62), 0.06)
	drum(m, "Shield", CHARCOAL, Vector3.new(0, 5, -0.66), Vector3.new(0, 0, 0.06), 0.45)
	return m
end

local function crossLegs(m: Model, half: number, height: number)
	beam(m, "Leg", SILVER, Vector3.new(-half, 0, 0), Vector3.new(half, height, 0), 0.14)
	beam(m, "Leg", SILVER, Vector3.new(half, 0, 0.16), Vector3.new(-half, height, 0.16), 0.14)
end

-- A synth: shorter than the keyboard, with a raised panel full of knobs.
local function synth(): Model
	local m = model("Synth")
	local violet = hex("#3D3A5A")
	crossLegs(m, 1.1, 2.5)
	box(m, "Case", violet, -1.8, 2.5, -0.75, 1.8, 2.85, 0.7)
	box(m, "Panel", violet, -1.8, 2.85, -0.75, 1.8, 3.2, -0.1)
	box(m, "Edge", hex("#6F4429"), -1.9, 2.45, -0.75, -1.8, 3.25, 0.7)
	box(m, "Edge", hex("#6F4429"), 1.8, 2.45, -0.75, 1.9, 3.25, 0.7)
	box(m, "White", CREAM, -1.7, 2.85, 0, 1.7, 2.9, 0.65)
	for i = 0, 8 do
		if i % 7 ~= 2 and i % 7 ~= 6 then
			local x = -1.52 + i * 0.38
			box(m, "Black", CHARCOAL, x - 0.07, 2.9, 0, x + 0.07, 2.96, 0.36)
		end
	end
	for i = 0, 5 do
		local tint = if i % 2 == 0 then AMBER else hex("#2E8C86")
		drum(m, "Knob", tint, Vector3.new(-1.4 + i * 0.56, 3.2, -0.42), Vector3.yAxis * 0.12, 0.13)
	end
	return m
end

-- A beat controller: a square of coloured pads on a small stand.
local function pads(): Model
	local m = model("Pads")
	local tints = { hex("#DE5A3E"), AMBER, hex("#2E8C86"), hex("#E9C24A") }
	crossLegs(m, 0.8, 2.5)
	box(m, "Case", CHARCOAL, -1.2, 2.5, -0.75, 1.2, 2.85, 0.75)
	for i = 0, 3 do
		for j = 0, 2 do
			local x, z = -0.99 + i * 0.52, -0.35 + j * 0.37
			box(m, "Pad", tints[(i + j) % 4 + 1], x, 2.85, z, x + 0.42, 2.93, z + 0.29)
		end
	end
	for i = 0, 3 do
		drum(m, "Knob", SILVER, Vector3.new(-0.75 + i * 0.5, 2.85, -0.57), Vector3.yAxis * 0.13, 0.11)
	end
	return m
end

-- An upright piano, its back to the audience like the other instruments.
local function piano(): Model
	local m = model("Piano")
	local wood, dark = hex("#6F4429"), hex("#B9844F")
	box(m, "Body", wood, -2.5, 0.2, -1.1, 2.5, 3.9, -0.1)
	box(m, "Lid", dark, -2.6, 3.9, -1.15, 2.6, 4.1, 0)
	box(m, "Front", dark, -2.2, 0.6, -1.14, 2.2, 3.5, -1.1)
	box(m, "Bed", wood, -2.5, 2, -0.1, 2.5, 2.35, 1.05)
	for _, x in { -2.5, 2.25 } do
		box(m, "Leg", wood, x, 0, 0.75, x + 0.25, 2, 1)
		box(m, "Foot", wood, x, 0, -1.1, x + 0.25, 0.2, 1.1)
	end
	box(m, "White", CREAM, -2.3, 2.35, 0.15, 2.3, 2.4, 1)
	for i = 0, 11 do
		if i % 7 ~= 2 and i % 7 ~= 6 then
			local x = -2.1 + i * 0.38
			box(m, "Black", CHARCOAL, x - 0.07, 2.4, 0.15, x + 0.07, 2.47, 0.65)
		end
	end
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

local BUILD: { [string]: () -> Model } = {
	case = case,
	coil = coil,
	drums = drums,
	keys = keys,
	bass = bass,
	mixer8 = mixer8,
	strip6 = strip6,
	broadcast = broadcast,
	condenser = condenser,
	synth = synth,
	pads = pads,
	piano = piano,
	store = store,
}

function StoreProps.build(name: string): Model
	local m = BUILD[name]()
	m.WorldPivot = CFrame.identity
	return m
end

return StoreProps
