--!strict
-- A cable you can see: a tube of short cylinders along the points of shared/signal/CablePath, and the
-- 3D plugs on its ends (D35). Local parts only, never in the way of taps or feet.
--
-- The plugs are the other halves of the sockets in server/lib/Sockets: a nickel XLR barrel, a jack with its tip, the
-- blue twist-lock of a speaker cable, a round mains plug and the flat one at the device. A ring on each has the
-- colour of its connector.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local portStyles = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config"):WaitForChild("portStyles") :: ModuleScript
) :: any

local PLUG_LENGTH = 1.26 -- from the tip to where the cable comes out
local FACE = 0.03 -- studs from the middle of a port to the front of its socket
local PLUG_DROOP = 0.22 -- plugs hang down a little

local NICKEL, BRASS = Color3.fromHex("#C3C6CC"), Color3.fromHex("#E2B550")
local RUBBER, BLACK = Color3.fromHex("#1B1A1D"), Color3.fromHex("#2B2A2E")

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

-- A piece of a plug: round, `r` thick, or `w` x `d` if it is flat; from `y0` to `y1` studs behind the tip.
type Bit = {
	y0: number,
	y1: number,
	r: number?,
	w: number?,
	d: number?,
	x: number?,
	color: any,
	metal: boolean?,
}

-- How far the tip goes into the socket, and what it is made of. "ring" is the colour of the connector.
local BOOT: { Bit } = {
	{ y0 = 0.72, y1 = 1, r = 0.2, color = RUBBER },
	{ y0 = 0.98, y1 = 1.28, r = 0.145, color = RUBBER },
}
local PLUGS: { [string]: { deep: number, bits: { Bit } } } = {
	XLR = {
		deep = 0.08,
		bits = {
			{ y0 = 0, y1 = 0.56, r = 0.3, color = NICKEL, metal = true },
			{ y0 = 0.12, y1 = 0.17, r = 0.31, color = BLACK },
			{ y0 = 0.54, y1 = 0.64, r = 0.315, color = "ring" },
			{ y0 = 0.62, y1 = 0.8, r = 0.27, color = RUBBER },
		},
	},
	TS_QUARTER = {
		deep = 0.42,
		bits = {
			{ y0 = 0, y1 = 0.1, r = 0.085, color = BRASS, metal = true },
			{ y0 = 0.09, y1 = 0.13, r = 0.075, color = BLACK },
			{ y0 = 0.12, y1 = 0.44, r = 0.095, color = BRASS, metal = true },
			{ y0 = 0.42, y1 = 0.8, r = 0.21, color = NICKEL, metal = true },
			{ y0 = 0.5, y1 = 0.6, r = 0.22, color = "ring" },
		},
	},
	TRS_QUARTER = {
		deep = 0.42,
		bits = {
			{ y0 = 0, y1 = 0.1, r = 0.085, color = NICKEL, metal = true },
			{ y0 = 0.09, y1 = 0.12, r = 0.075, color = BLACK },
			{ y0 = 0.12, y1 = 0.2, r = 0.09, color = NICKEL, metal = true },
			{ y0 = 0.19, y1 = 0.22, r = 0.075, color = BLACK },
			{ y0 = 0.22, y1 = 0.44, r = 0.095, color = NICKEL, metal = true },
			{ y0 = 0.42, y1 = 0.8, r = 0.21, color = BLACK },
			{ y0 = 0.5, y1 = 0.6, r = 0.22, color = "ring" },
		},
	},
	SPEAKER = {
		deep = 0.1,
		bits = {
			{ y0 = 0, y1 = 0.3, r = 0.29, color = BLACK },
			{ y0 = 0.28, y1 = 0.58, r = 0.33, color = Color3.fromHex("#2F5FA8") },
			{ y0 = 0.56, y1 = 0.66, r = 0.31, color = "ring" },
			{ y0 = 0.64, y1 = 0.8, r = 0.26, color = RUBBER },
		},
	},
	POWER_out = { -- the end in the wall socket
		deep = 0.26,
		bits = {
			{ y0 = 0, y1 = 0.3, r = 0.055, x = -0.15, color = BRASS, metal = true },
			{ y0 = 0, y1 = 0.3, r = 0.055, x = 0.15, color = BRASS, metal = true },
			{ y0 = 0.26, y1 = 0.6, r = 0.32, color = BLACK },
			{ y0 = 0.58, y1 = 0.82, r = 0.25, color = RUBBER },
		},
	},
	POWER_in = { -- the end in the device
		deep = 0.1,
		bits = {
			{ y0 = 0, y1 = 0.46, w = 0.62, d = 0.42, color = BLACK },
			{ y0 = 0.44, y1 = 0.82, w = 0.42, d = 0.34, color = RUBBER },
		},
	},
}

-- `side`: of the port it goes into, "in" or "out".
local function shapeOf(connector: string, side: string): any
	return PLUGS[connector .. "_" .. side] or PLUGS[connector] or PLUGS.XLR
end

-- A plug for a port with this connector. Its pivot is the tip, +Y runs towards the cable.
function CableMesh.plug(connector: string, side: string, parent: Instance): PVInstance
	local style = portStyles.styles[connector]
	local c = if style then style.color else { 60, 60, 60 }
	local ring = Color3.fromRGB(c[1], c[2], c[3])
	local shape = shapeOf(connector, side)
	local model = Instance.new("Model")
	model.Name = "Plug"
	for _, list in { shape.bits, BOOT } do
		for _, bit in list do
			local p = Instance.new("Part")
			local long = bit.y1 - bit.y0
			local at = CFrame.new(bit.x or 0, bit.y0 + long / 2, 0)
			if bit.r then
				p.Shape = Enum.PartType.Cylinder
				p.Size = Vector3.new(long, 2 * bit.r, 2 * bit.r)
				p.CFrame = at * CFrame.Angles(0, 0, math.pi / 2)
			else
				p.Size = Vector3.new(bit.w, long, bit.d)
				p.CFrame = at
			end
			p.Name = "Plug"
			p.Color = if bit.color == "ring" then ring else bit.color
			p.Material = if bit.metal then Enum.Material.Metal else Enum.Material.SmoothPlastic
			plain(p)
			p.Parent = model
		end
	end
	model.WorldPivot = CFrame.identity
	model:SetAttribute("Deep", shape.deep)
	model.Parent = parent
	return model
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
	local deep = plug:GetAttribute("Deep")
	local tip = port + out * (FACE - (if typeof(deep) == "number" then deep else 0))
	return CableMesh.placePlug(plug, tip, out - Vector3.yAxis * PLUG_DROOP)
end

return CableMesh
