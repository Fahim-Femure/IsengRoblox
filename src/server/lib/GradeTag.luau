--!strict
-- The plate over a special band, and over its gear on a pedestal: the grade as a colour and as a word (D17),
-- a name, and one more line if there is something to add.
local CREAM = Color3.fromRGB(0xFA, 0xF6, 0xEF)
local LINE = 0.95 -- studs per line

local GradeTag = {}

local function line(gui: BillboardGui, name: string, text: string, from: number, share: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = UDim2.fromScale(0, from)
	label.Size = UDim2.fromScale(1, share)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
	label.TextScaled = true
	label.TextColor3 = CREAM
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	return label
end

-- `grade`: config/bands Grade. `height`: studs from the middle of `parent` to the middle of the plate.
function GradeTag.add(
	parent: BasePart,
	grade: any,
	title: string,
	more: string?,
	height: number,
	maxDistance: number
): BillboardGui
	local lines = if more then 3 else 2
	local gui = Instance.new("BillboardGui")
	gui.Name = "GradeTag"
	gui.Size = UDim2.fromScale(7, LINE * lines)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0
	local share = 1 / lines
	local pill = line(gui, "Grade", grade.displayName, 0, share * 0.86)
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.fromScale(0.5, 0)
	pill.Size = UDim2.fromScale(0.56, share * 0.86)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = Color3.fromHex(grade.color)
	pill.TextColor3 = Color3.fromHex(grade.ink)
	pill.TextStrokeTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pill
	line(gui, "Title", title, share, share)
	if more then
		line(gui, "More", more, share * 2, share * 0.9)
	end
	gui.Parent = parent
	return gui
end

return GradeTag
