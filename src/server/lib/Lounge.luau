--!strict
-- The Green Room (D53): where clients wait for a studio, sitting down like anybody would. A deck between the lobby
-- and the Practice Room with seats along its walls: a sofa, a table and two drum stools for each place in the line
-- (config/plot `lounge`). shared/clients/Route knows where the seats are.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local Trees = require(script.Parent:WaitForChild("Trees") :: ModuleScript) :: any

local hex = Color3.fromHex
local WALNUT, OAK, CHARCOAL = hex("#6F4429"), hex("#B9844F"), hex("#2B2A2E")
local CREAM, CHROME, LIT = hex("#F3E7D1"), hex("#C9C6CE"), hex("#FFE3B0")
local GREEN, DARK_GREEN = hex("#3F6B4F"), hex("#2C4C39")
local GOLD, TOMATO, TEAL = hex("#F2A33A"), hex("#DE5A3E"), hex("#2E8C86")
local PLUM = hex("#6B4A8A")
local SOFAS = { hex("#C4553B"), hex("#2F8079"), hex("#D89A35"), hex("#8A4B34"), PLUM }
local LABELS = { TOMATO, GOLD, TEAL, GOLD, PLUM }
local M = Enum.Material

local Lounge = {}

type Box = (
	name: string,
	w: number,
	h: number,
	d: number,
	x: number,
	y: number,
	z: number,
	color: Color3,
	material: Enum.Material,
	solid: boolean?
) -> Part

-- Makes parts around `at`: x to the right, y up from the ground, z to the back; y is the underside.
local function boxes(at: CFrame, folder: Instance): Box
	return function(name, w, h, d, x, y, z, color, material, solid)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanTouch = false
		p.CanQuery = solid == true
		p.Size = Vector3.new(w, h, d)
		p.CFrame = at * CFrame.new(x, y + h / 2, z)
		p.Color = color
		p.Material = material
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = folder
		return p
	end
end

-- The same part as an upright cylinder, `w` wide and `h` high.
local function round(p: Part): Part
	local size = p.Size
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(size.Y, size.X, size.X)
	p.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	return p
end

-- A sofa for two whose sitters look along -Z; they sit half a seat to the left and right of its middle, at z = 0.
local function sofa(box: Box, color: Color3, vip: boolean)
	local light, dark = color:Lerp(CREAM, 0.16), color:Lerp(CHARCOAL, 0.25)
	local seat = plotConfig.lounge.seat
	local w = 2 * seat + 0.7
	box("SofaFoot", w - 0.4, 0.16, 1.5, 0, 0, 0.05, if vip then GOLD else CHARCOAL, M.SmoothPlastic)
	box("SofaBase", w, 0.34, 2, 0, 0.16, 0.08, dark, M.Fabric, true)
	for _, x in { -seat / 2, seat / 2 } do
		box("SofaCushion", seat - 0.06, 0.26, 1.55, x, 0.5, -0.12, light, M.Fabric)
		local back = box("SofaPillow", seat - 0.12, 1.25, 0.42, x, 0.74, 0.66, light, M.Fabric)
		back.CFrame *= CFrame.Angles(math.rad(8), 0, 0)
	end
	box("SofaBack", w, 1.65, 0.36, 0, 0.5, 1.02, color, M.Fabric, true)
	for _, x in { -w / 2 - 0.1, w / 2 + 0.1 } do
		box("SofaArm", 0.42, 0.75, 1.95, x, 0.3, 0.08, color, M.Fabric)
		local top = box("SofaArmTop", 0.54, 0.54, 1.95, x, 0.85, 0.08, color, M.Fabric)
		top.Shape = Enum.PartType.Cylinder
		top.Size = Vector3.new(1.95, 0.54, 0.54)
		top.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	if vip then
		box("SofaTrim", w + 0.06, 0.1, 0.42, 0, 2.15, 1.02, GOLD, M.Metal)
	end
end

-- What stands in front of the sofa, a different one at each place.
local function coffeeTable(box: Box, index: number)
	local z = -2.7 -- past their knees
	local kind = (index - 1) % 3
	if kind == 0 then -- a record on a stand
		round(box("TableFoot", 1, 0.08, 1, 0, 0, z, CHARCOAL, M.Metal))
		round(box("TableStem", 0.22, 0.8, 0.22, 0, 0.08, z, CHROME, M.Metal))
		round(box("TableRecord", 2, 0.14, 2, 0, 0.88, z, hex("#1B1A1D"), M.SmoothPlastic))
		round(box("TableGroove", 1.45, 0.03, 1.45, 0, 1.01, z, hex("#34323A"), M.SmoothPlastic))
		round(box("TableLabel", 0.72, 0.03, 0.72, 0, 1.03, z, LABELS[index], M.SmoothPlastic))
	elseif kind == 1 then -- a flight case
		box("CaseBody", 1.9, 0.86, 1.15, 0, 0.1, z, hex("#34323A"), M.SmoothPlastic)
		for _, y in { 0.1, 0.86 } do
			box("CaseEdge", 1.98, 0.1, 1.23, 0, y, z, CHROME, M.Metal)
		end
		for _, x in { -0.93, 0.93 } do
			box("CaseEdge", 0.1, 0.86, 1.23, x, 0.1, z, CHROME, M.Metal)
		end
	else -- a cable drum
		round(box("DrumFoot", 1.9, 0.16, 1.9, 0, 0, z, OAK, M.Wood))
		round(box("DrumCore", 1.15, 0.74, 1.15, 0, 0.16, z, CHARCOAL, M.SmoothPlastic))
		round(box("DrumTop", 1.9, 0.16, 1.9, 0, 0.9, z, OAK, M.Wood))
	end
	local top = if kind == 0 then 1.05 elseif kind == 1 then 0.96 else 1.06
	round(box("Cup", 0.26, 0.32, 0.26, 0.5, top, z + 0.25, CREAM, M.SmoothPlastic))
	local page =
		box("Magazine", 0.55, 0.05, 0.72, -0.35, top, z - 0.1, LABELS[index % #LABELS + 1], M.SmoothPlastic)
	page.CFrame *= CFrame.Angles(0, math.rad(20 + 25 * index), 0)
end

-- A snare drum to sit on.
local function stool(box: Box, x: number, z: number, color: Color3)
	round(box("StoolShell", 1.36, 0.5, 1.36, x, 0.08, z, color, M.SmoothPlastic))
	round(box("StoolRim", 1.48, 0.1, 1.48, x, 0.04, z, CHROME, M.Metal))
	round(box("StoolRim", 1.48, 0.1, 1.48, x, 0.55, z, CHROME, M.Metal))
	round(box("StoolSkin", 1.32, 0.09, 1.32, x, 0.62, z, CREAM, M.SmoothPlastic))
end

local function sign(wall: Part, value: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "BoardText"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(0.94, 0.86)
	text.Position = UDim2.fromScale(0.03, 0.07)
	text.FontFace = Blocks.SIGN_FONT
	text.TextScaled = true
	text.TextColor3 = LIT
	text.Text = value
	text.Parent = gui
	gui.Parent = wall
end

-- The wall at the back: slats, the name in lights, records, and a jukebox under it.
local function backWall(box: Box, x0: number, x1: number, z: number, accent: Color3)
	local w, middle = x1 - x0, (x0 + x1) / 2
	box("LoungeWall", w, 7.6, 0.4, middle, 0, z, DARK_GREEN, M.SmoothPlastic, true)
	box("LoungeCap", w + 0.4, 0.3, 0.7, middle, 7.6, z, accent, M.SmoothPlastic)
	for i = 0, 11 do
		box("LoungeSlat", 0.34, 2.6, 0.16, x0 + 0.6 + (w - 1.2) * i / 11, 0, z - 0.28, OAK, M.Wood)
	end
	box("LoungeRail", w, 0.2, 0.3, middle, 2.6, z - 0.3, WALNUT, M.Wood)
	sign(box("LoungeSign", 8.6, 2.1, 0.12, middle, 4.5, z - 0.3, CHARCOAL, M.SmoothPlastic), "GREEN ROOM")
	for _, y in { 4.32, 6.66 } do
		local line = box("LoungeNeon", 9, 0.1, 0.12, middle, y, z - 0.34, LIT, M.Neon)
		line.CastShadow = false
	end
	for i, x in { x0 + 1.6, x1 - 1.6 } do
		local record = box("WallRecord", 1.9, 1.9, 0.08, x, 4.6, z - 0.26, hex("#1B1A1D"), M.SmoothPlastic)
		record.Shape = Enum.PartType.Cylinder
		record.Size = Vector3.new(0.08, 1.9, 1.9)
		record.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		local label = box("WallLabel", 0.7, 0.7, 0.1, x, 5.2, z - 0.28, LABELS[i], M.SmoothPlastic)
		label.Shape = Enum.PartType.Cylinder
		label.Size = Vector3.new(0.1, 0.7, 0.7)
		label.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
end

local function jukebox(box: Box, x: number, z: number)
	box("JukeboxBody", 2.2, 2.7, 1.3, x, 0, z, hex("#8A3326"), M.SmoothPlastic, true)
	local arch = box("JukeboxArch", 2.2, 2.2, 1.3, x, 1.6, z, hex("#8A3326"), M.SmoothPlastic)
	arch.Shape = Enum.PartType.Cylinder
	arch.Size = Vector3.new(1.3, 2.2, 2.2)
	arch.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	box("JukeboxGlass", 1.4, 0.95, 0.1, x, 1.9, z - 0.68, LIT, M.Neon).CastShadow = false
	box("JukeboxGrille", 1.4, 1.1, 0.1, x, 0.35, z - 0.68, GOLD, M.Metal)
	for _, side in { -0.92, 0.92 } do
		box("JukeboxLight", 0.16, 2.5, 0.12, x + side, 0.15, z - 0.68, TEAL, M.Neon).CastShadow = false
	end
end

-- Coffee for everybody who waits.
local function coffeeBar(box: Box, x: number, z: number)
	box("BarCounter", 1.7, 2.3, 3.2, x, 0, z, OAK, M.Wood, true)
	box("BarTop", 1.95, 0.18, 3.45, x, 2.3, z, WALNUT, M.Wood)
	box("BarMachine", 1, 1, 1.3, x, 2.48, z + 0.6, CHROME, M.Metal)
	box("BarSpout", 0.25, 0.3, 0.9, x - 0.5, 2.9, z + 0.6, CHARCOAL, M.SmoothPlastic)
	for i = 0, 2 do
		round(
			box(
				"BarCup",
				0.28,
				0.34,
				0.28,
				x - 0.3 + 0.25 * (i % 2),
				2.48,
				z - 0.4 - 0.4 * i,
				CREAM,
				M.SmoothPlastic
			)
		)
	end
end

-- Two rows of bulbs on poles, high above everybody's head.
local function lights(box: Box, x0: number, x1: number, z0: number, z1: number)
	for _, x in { x0, x1 } do
		for _, z in { z0, z1 } do
			box("LightPole", 0.25, 10.6, 0.25, x, 0, z, WALNUT, M.Wood)
		end
		for i = 1, 6 do
			local share = i / 7
			local sag = 1.3 * (1 - (2 * share - 1) ^ 2)
			local bulb = box("Bulb", 0.34, 0.34, 0.34, x, 10.2 - sag, z0 + (z1 - z0) * share, LIT, M.Neon)
			bulb.Shape = Enum.PartType.Ball
			bulb.CastShadow = false
		end
	end
end

-- `ground`: height of the plot's land; `places`: how many corners there are; `accent`: the city's colour.
function Lounge.build(
	frame: CFrame,
	ground: number,
	places: number,
	accent: Color3,
	vip: boolean,
	parent: Instance
)
	local l = plotConfig.lounge
	local width = plotConfig.size[1]
	local folder = Instance.new("Folder")
	folder.Name = "Lounge"
	-- Plot x runs from the left as seen from the street, the frame's own X from the right (PlotBuilder).
	local function at(x: number, z: number): CFrame
		return frame * CFrame.new(width - x, ground, z)
	end
	-- For everything that lies square on the plot. Seen from the street, so x runs as it does in the config.
	local flat = boxes(at(0, 0), folder)
	local function box(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		color: Color3,
		material: Enum.Material,
		solid: boolean?
	): Part
		return flat(name, w, h, d, -x, y, z, color, material, solid)
	end

	local x0, x1, z0, z1 = l.x[1], l.x[2], l.z[1], l.z[2]
	local middle, depth = (x0 + x1) / 2, z1 - z0
	box("LoungeDeck", x1 - x0, 0.06, depth, middle, 0, (z0 + z1) / 2, OAK, M.WoodPlanks, true)
	local rugZ, rug = (z0 + z1) / 2 - 2.5, depth - 7
	box("LoungeRug", 5, 0.04, rug, l.aisle, 0.06, rugZ, GREEN, M.Fabric)
	for _, side in { -2.1, 2.1 } do
		box("LoungeStripe", 0.22, 0.05, rug - 0.8, l.aisle + side, 0.06, rugZ, CREAM, M.Fabric)
	end
	box("LoungeStep", x1 - x0, 0.08, 0.3, middle, 0, z0, if vip then GOLD else accent, M.SmoothPlastic)

	for index = 1, places do
		local spot = l.places[index]
		local forward = frame:VectorToWorldSpace(Vector3.new(-spot.look[1], 0, spot.look[2]))
		local corner = boxes(CFrame.lookAlong(at(spot.x, spot.z).Position, forward), folder)
		sofa(corner, SOFAS[index], vip and index == #l.places)
		coffeeTable(corner, index)
		for _, x in { -1.5 * l.seat, 1.5 * l.seat } do
			stool(corner, x, 0, if index % 2 == 0 then TOMATO else TEAL)
		end
	end
	backWall(box, x0, x1, z1, if vip then GOLD else accent)
	if places < #l.places then
		-- The place at the back, until somebody has it.
		jukebox(box, l.aisle, z1 - 1.3)
		coffeeBar(box, x1 - 1.4, z1 - 3)
		box("LoungePlanter", 2.4, 1.3, 2.4, x0 + 1.8, 0, z1 - 1.9, WALNUT, M.Wood, true)
		local tree = at(x0 + 1.8, z1 - 1.9).Position + Vector3.new(0, 1.2, 0)
		Trees.bush(tree, 0.8, Random.new(5), folder)
	end
	for _, x in { x0 + 0.9, x1 - 0.9 } do
		box("LoungePlanter", 1.5, 1.2, 1.5, x, 0, z0 + 0.5, WALNUT, M.Wood)
		Trees.bush(at(x, z0 + 0.5).Position + Vector3.new(0, 1.3, 0), 0.5, Random.new(4), folder)
	end
	lights(box, x0 + 0.2, x1 - 0.2, z0 + 0.2, z1 - 0.4)
	folder.Parent = parent
end

return Lounge
