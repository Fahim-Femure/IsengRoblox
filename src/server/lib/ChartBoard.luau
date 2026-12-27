--!strict
-- The charts of the town (GDD 16.4, MAP.md): a cassette for giants, standing in the park on the other side of the Encore
-- Hall from the Trading Post. Side A looks at one row of plots and lists the best collections, side B looks at
-- the other and lists who finished the most sessions this week (collection/Charts). LeaderboardService fills them in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Charts = require(Shared:WaitForChild("collection"):WaitForChild("Charts") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local town = require(Shared:WaitForChild("config"):WaitForChild("town") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any

local C: { [string]: Color3 } = {}
for name, value in town.colors do
	C[name] = Color3.fromHex(value)
end

local X, HALF = plotConfig.street.charts.x, plotConfig.street.charts.half
local GROUND = Blocks.GROUND
local FOOT = 0.8 -- height of what it stands on
local W, H, D = 2 * HALF - 2, 15.6, 2.4 -- of the cassette
local LABEL_W, LABEL_H, LABEL_Y = W - 2.4, 9.6, 5.3 -- of the paper on it; LABEL_Y: its lower edge
local PIXELS = 40 -- per stud
local HEAD = 1.7 -- studs: the line with the title

local ChartBoard = {}
ChartBoard.NAME = "Charts"

local rows: { [string]: { { place: TextLabel, name: TextLabel, value: TextLabel } } } = {} -- by chart

local function text(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	tint: Color3
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(x * PIXELS, y * PIXELS)
	label.Size = UDim2.fromOffset(w * PIXELS, h * PIXELS)
	label.FontFace = Blocks.SIGN_FONT
	label.TextScaled = true
	label.TextColor3 = tint
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = ""
	label.Parent = parent
	return label
end

local function buildSide(folder: Instance, turn: number, letter: string, chart: any, accent: Color3)
	local k = Kit.at(CFrame.new(X, GROUND, 0) * CFrame.Angles(0, turn, 0), folder, "Charts")
	local face = -D / 2 -- this side looks at -Z of the kit
	-- The paper, with three stripes in the colours of the town under the title.
	local paper = k.box(0, FOOT + LABEL_Y, face - 0.05, LABEL_W, LABEL_H, 0.1, C.cream)
	paper.Name = "Paper"
	for i, tint in { accent, C.amber, C.graphite } do
		k.box(0, FOOT + LABEL_Y + LABEL_H - HEAD - 0.1 - i * 0.16, face - 0.09, LABEL_W, 0.12, 0.06, tint)
	end
	-- The window with the two reels, below it.
	k.box(0, FOOT + 1.5, face - 0.03, 12.4, 3.2, 0.1, C.graphite)
	for _, side in { -1, 1 } do
		k.disc(side * 3.9, FOOT + 3.1, face - 0.2, 1.35, 0.14, C.cream)
		k.disc(side * 3.9, FOOT + 3.1, face - 0.26, 0.62, 0.1, C.charcoal)
		for i = 0, 5 do
			local a = math.pi * i / 3
			k.box(
				side * 3.9 + 0.98 * math.sin(a),
				FOOT + 3.1 + 0.98 * math.cos(a) - 0.14,
				face - 0.23,
				0.16,
				0.28,
				0.1,
				C.graphite,
				nil,
				0,
				0,
				math.deg(a)
			)
		end
	end
	k.box(0, FOOT + 2.2, face - 0.12, 3.6, 1.8, 0.1, C.charcoal)
	k.box(-0.9, FOOT + 2.2, face - 0.16, 1.4, 1.8, 0.06, C.walnut)
	-- The thick lower edge where the tape runs, and a screw in every corner.
	k.box(0, FOOT, face - 0.16, W - 7, 1.1, 0.34, C.graphite)
	for _, sx in { -1, 1 } do
		for _, y in { 0.55, H - 0.55 } do
			k.disc(sx * (W / 2 - 0.6), FOOT + y, face - 0.08, 0.26, 0.1, C.aluminium)
		end
	end

	local gui = Instance.new("SurfaceGui")
	gui.Name = "List"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS
	gui.LightInfluence = 0
	local head = text(gui, "Side", 0.5, 0.3, 1.2, HEAD - 0.5, accent)
	head.Text = letter
	local title = text(gui, "Title", 2, 0.42, LABEL_W - 2.6, HEAD - 0.8, C.charcoal)
	title.Text = chart.title
	local top = HEAD + 0.85
	local each = (LABEL_H - top - 0.25) / Charts.PLACES
	rows[chart.id] = {}
	for i = 1, Charts.PLACES do
		local y = top + (i - 1) * each
		local place = text(gui, "Place" .. i, 0.5, y, 1.2, each * 0.88, accent)
		place.Text = tostring(i)
		local value = text(gui, "Value" .. i, LABEL_W - 5.1, y, 4.6, each * 0.88, C.charcoal)
		value.TextXAlignment = Enum.TextXAlignment.Right
		table.insert(rows[chart.id], {
			place = place,
			name = text(gui, "Name" .. i, 2, y, LABEL_W - 7.4, each * 0.88, C.charcoal),
			value = value,
		})
	end
	gui.Parent = paper
end

function ChartBoard.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = ChartBoard.NAME
	local k = Kit.at(CFrame.new(X, GROUND, 0), folder, "Charts")
	Kit.solid(k.box(0, 0, 0, 2 * HALF, FOOT, D + 2.4, C.walnut))
	k.box(0, FOOT - 0.06, 0, 2 * HALF - 0.6, 0.08, D + 1.8, C.cream)
	Kit.solid(k.box(0, FOOT, 0, W, H, D, C.charcoal))
	buildSide(folder, 0, "A", Charts.list[1], C.tomato)
	buildSide(folder, math.pi, "B", Charts.list[2], C.teal)
	folder.Parent = parent
	for _, chart in Charts.list do
		ChartBoard.show(chart.id, {})
	end
end

-- Fills one side in, the best first: names and numbers as they are to be read.
function ChartBoard.show(chartId: string, list: { { name: string, value: string } })
	for i, row in rows[chartId] or {} do
		local entry = list[i]
		row.name.Text = if entry then entry.name elseif i == 1 then "Nobody yet" else ""
		row.value.Text = if entry then entry.value else ""
		row.place.Visible = entry ~= nil
	end
end

return ChartBoard
