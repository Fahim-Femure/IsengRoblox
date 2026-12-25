--!strict
-- The sockets on a device (D54), after the real ones: XLR with three pins (out) or three holes (in), jacks with a
-- nut, the twist-lock socket of a speaker, a power inlet with three blades and a round wall socket. A thin ring in
-- the colour of the connector (config/portStyles) tells them apart from a distance (D17).
--
-- What the player taps is an unseen block around each of them: "Port_<id>", with the attributes StudioId, DeviceId
-- and PortId. Everything here looks along -Z, out of the device.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local portStyles = require(Shared:WaitForChild("config"):WaitForChild("portStyles") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any

local hex = Color3.fromHex
local M = Enum.Material
local BLACK, HOLE = hex("#2B2A2E"), hex("#0E0D10")
local NICKEL, BRASS, CREAM = hex("#C3C6CC"), hex("#E2B550"), hex("#EDE7DA")
local BACK = 0.1 -- where the plate of the device is, behind the middle of the block

local Sockets = {}

-- A piece that starts on the plate and reaches `out` studs from it. x to the right as the frame has it, y up.
local function finish(p: BasePart, name: string, color: Color3, material: Enum.Material?, parent: Instance)
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.Parent = parent
end

local function disc(
	cf: CFrame,
	x: number,
	y: number,
	r: number,
	out: number,
	color: Color3,
	parent: Instance,
	m: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(out, 2 * r, 2 * r)
	p.CFrame = cf * CFrame.new(x, y, BACK - out / 2) * CFrame.Angles(0, math.pi / 2, 0)
	finish(p, "Socket", color, m, parent)
	return p
end

local function block(
	cf: CFrame,
	x: number,
	y: number,
	w: number,
	h: number,
	out: number,
	color: Color3,
	parent: Instance,
	m: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Size = Vector3.new(w, h, out)
	p.CFrame = cf * CFrame.new(x, y, BACK - out / 2)
	finish(p, "Socket", color, m, parent)
	return p
end

local THREE = { { 0, 0.12 }, { -0.12, -0.08 }, { 0.12, -0.08 } } -- pins and holes of an XLR

local draw: { [string]: (cf: CFrame, out: boolean, ring: Color3, parent: Instance) -> () } = {}

function draw.XLR(cf, out, ring, parent)
	block(cf, 0, 0, 0.86, 0.9, 0.08, BLACK, parent, M.Metal)
	disc(cf, 0, 0, 0.38, 0.12, ring, parent)
	disc(cf, 0, 0, 0.31, 0.14, if out then NICKEL else BLACK, parent, if out then M.Metal else nil)
	if out then
		disc(cf, 0, 0, 0.26, 0.15, HOLE, parent)
	else
		block(cf, 0, 0.4, 0.2, 0.09, 0.15, NICKEL, parent, M.Metal) -- the latch
	end
	for _, at in THREE do
		disc(
			cf,
			at[1],
			at[2],
			if out then 0.05 else 0.06,
			if out then 0.24 else 0.155,
			if out then BRASS else HOLE,
			parent
		)
	end
end

local function jack(cf: CFrame, ring: Color3, bands: number, parent: Instance)
	block(cf, 0, 0, 0.72, 0.78, 0.07, BLACK, parent)
	disc(cf, 0, 0, 0.35, 0.1, ring, parent)
	if bands == 2 then
		disc(cf, 0, 0, 0.285, 0.115, CREAM, parent)
	end
	disc(cf, 0, 0, 0.24, 0.17, NICKEL, parent, M.Metal)
	disc(cf, 0, 0, 0.13, 0.18, HOLE, parent)
end

function draw.TS_QUARTER(cf, _, ring, parent)
	jack(cf, ring, 1, parent)
end

function draw.TRS_QUARTER(cf, _, ring, parent)
	jack(cf, ring, 2, parent)
end

function draw.SPEAKER(cf, _, ring, parent)
	block(cf, 0, 0, 0.86, 0.9, 0.08, BLACK, parent, M.Metal)
	disc(cf, 0, 0, 0.38, 0.12, ring, parent)
	disc(cf, 0, 0, 0.31, 0.15, HOLE, parent)
	disc(cf, 0, 0, 0.17, 0.17, BLACK, parent)
	for _, y in { -0.27, 0.27 } do
		block(cf, 0, y, 0.12, 0.12, 0.17, NICKEL, parent, M.Metal)
	end
end

function draw.POWER(cf, out, ring, parent)
	if out then
		block(cf, 0, 0, 0.88, 0.94, 0.08, CREAM, parent)
		disc(cf, 0, 0, 0.38, 0.12, hex("#CFC7B6"), parent)
		disc(cf, 0, 0, 0.33, 0.13, CREAM, parent)
		for _, x in { -0.15, 0.15 } do
			disc(cf, x, 0, 0.065, 0.14, HOLE, parent)
		end
		for _, y in { -0.32, 0.32 } do
			block(cf, 0, y, 0.12, 0.06, 0.15, NICKEL, parent, M.Metal)
		end
		return
	end
	block(cf, 0, 0, 0.92, 0.72, 0.08, ring:Lerp(NICKEL, 0.25), parent)
	block(cf, 0, 0, 0.7, 0.5, 0.11, HOLE, parent)
	for _, at in { { 0, 0.1 }, { -0.17, -0.06 }, { 0.17, -0.06 } } do
		block(cf, at[1], at[2], 0.05, 0.17, 0.19, BRASS, parent, M.Metal)
	end
end

-- The socket of `port` (config/devices), and the block around it that is tapped. `cf`: its middle.
function Sockets.build(port: any, cf: CFrame, parent: Instance): BasePart
	local style = portStyles.styles[port.connector]
	local c = style.color
	local make = draw[port.connector]
	if make then
		make(cf, port.direction == "out", Color3.fromRGB(c[1], c[2], c[3]), parent)
	end
	local p = Instance.new("Part")
	p.Size = Vector3.new(Layout.PORT_SIZE, Layout.PORT_SIZE, Layout.PORT_SIZE)
	p.CFrame = cf
	finish(p, "Port_" .. port.id, Color3.fromRGB(c[1], c[2], c[3]), nil, parent)
	p.Transparency = 1
	p.CanQuery = true
	return p
end

return Sockets
