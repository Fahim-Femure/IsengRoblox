--!strict
-- What the builders of a plot (PlotBuilder, Yard, Shells, Gear) are made with: boxes in plot and studio
-- coordinates, labels, painted boards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local hex = Color3.fromHex
local CREAM, CHARCOAL = hex("#FAF6EF"), hex("#2B2A2E")

local Blocks = {}

Blocks.GROUND = plotConfig.ground -- top of the plot's land
Blocks.FLOOR_TOP = 0.65 -- top of a studio floor

-- Everything that is written on a wall or a board.
Blocks.SIGN_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)

function Blocks.rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

function Blocks.part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Words over something in the world. They shine through walls, unless `AlwaysOnTop` is turned off.
function Blocks.label(
	adornee: BasePart,
	text: string,
	offsetY: number,
	scale: number,
	maxDistance: number
): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(4 * scale, 1 * scale)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
	t.TextColor3 = CREAM
	t.TextStrokeTransparency = 0.4
	t.Text = text
	t.Parent = gui
	gui.Parent = adornee
	return gui
end

-- Box spanning local [x0, x1] x [y0, y1] x [z0, z1] in the given frame.
function Blocks.boxIn(
	frame: CFrame,
	name: string,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	color: Color3,
	parent: Instance
): Part
	local size = Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
	local center = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	return Blocks.part(name, size, frame * CFrame.new(center), color, parent)
end

-- Plot coordinates --------------------------------------------------------------
-- Config x runs left to right as seen from the street. A plot frame looks away from the street
-- (+Z), so its own X runs the other way: every plot x is flipped here, once.
local PLOT_W = plotConfig.size[1]

function Blocks.plotBox(
	frame: CFrame,
	name: string,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	color: Color3,
	parent: Instance
): Part
	return Blocks.boxIn(frame, name, PLOT_W - x1, y0, z0, PLOT_W - x0, y1, z1, color, parent)
end

function Blocks.plotPoint(frame: CFrame, x: number, y: number, z: number): CFrame
	return frame * CFrame.new(PLOT_W - x, y, z)
end

-- Turns a block into a pure collider once a model stands in its place.
function Blocks.hide(p: BasePart, tappable: boolean?)
	p.Transparency = 1
	p.CastShadow = false
	p.CanQuery = tappable == true
end

function Blocks.hideIf(model: Model?, blocks: { BasePart })
	if model then
		for _, p in blocks do
			Blocks.hide(p)
		end
	end
end

function Blocks.disc(
	frame: CFrame,
	x: number,
	y: number,
	z: number,
	radius: number,
	color: Color3,
	parent: Instance
)
	local p = Blocks.part(
		"SpawnRing",
		Vector3.new(0.1, radius * 2, radius * 2),
		Blocks.plotPoint(frame, x, y, z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		parent
	)
	p.Shape = Enum.PartType.Cylinder
	p.CanCollide = false
end

function Blocks.boardText(board: BasePart, value: string, tint: Color3?): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "BoardText"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(0.94, 0.9)
	text.Position = UDim2.fromScale(0.03, 0.05)
	text.FontFace = Blocks.SIGN_FONT
	text.TextScaled = true
	text.TextColor3 = tint or CHARCOAL
	text.Text = value
	text.Parent = gui
	gui.Parent = board
	return gui
end

return Blocks
