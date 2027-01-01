--!strict
-- Look of the HUD: colours (from T_Palette_512, D9), fonts and the few building blocks every part of
-- it uses. Sizes are written in design pixels (the 844 x 390 phone frame in Figma, page "HUD game
-- (UI)") and go through `px`, so one number scales the whole HUD to the screen.
local TextService = game:GetService("TextService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Lang = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("lang"):WaitForChild("Lang") :: ModuleScript
) :: any

local Theme = {}

local function rgb(hex: string): Color3
	return Color3.fromHex(hex)
end

Theme.color = {
	panel = rgb("#2B2A2E"),
	raised = rgb("#3A383E"),
	well = rgb("#1F1E21"),
	line = rgb("#4C4A52"),
	face = rgb("#F3E7D1"),
	faceShade = rgb("#E3D3B6"),
	faceLine = rgb("#C9B48F"),
	banner = rgb("#F3E7D1"), -- behind the name of a place
	text = rgb("#FAF6EF"),
	textMuted = rgb("#C4BEB6"),
	ink = rgb("#2B2A2E"),
	inkMuted = rgb("#64594B"),
	accent = rgb("#F2A33A"),
	accentShade = rgb("#C87A1C"),
	good = rgb("#7FCB8B"),
	goodInk = rgb("#2F6B3D"),
	bad = rgb("#F58A6E"),
	badInk = rgb("#A83A24"),
	warn = rgb("#E9C24A"),
}

-- Font sizes in design pixels.
Theme.size = {
	small = 12,
	body = 13,
	item = 15,
	title = 18,
	number = 18,
	big = 30,
	badge = 11,
	note = 11.5,
	name = 13.5,
	banner = 34,
}

local UI_FAMILY = "rbxasset://fonts/families/TitilliumWeb.json"
Theme.font = {
	semibold = Font.new(UI_FAMILY, Enum.FontWeight.SemiBold),
	bold = Font.new(UI_FAMILY, Enum.FontWeight.Bold),
}

-- TextSize is a line height, not the font size design tools use, and the ratio differs per font.
-- Measure a known string once: its width at 100 px in Figma is EM_WIDTH.
local SAMPLE = "Acoustic Guitar"
local EM_WIDTH = 634
local FONT = Enum.Font.TitilliumWeb
local known: number? = nil

local function ratioOf(): number
	if known then
		return known
	end
	local width = TextService:GetTextSize(SAMPLE, 100, FONT, Vector2.new(10000, 1000)).X
	if width <= 0 then
		return 1.5 -- font not ready yet: use the typical ratio and measure again next time
	end
	local ratio = math.clamp(EM_WIDTH / width, 1, 1.8)
	known = ratio
	return ratio
end

local scale = 1

function Theme.setScale(k: number)
	scale = k
end

function Theme.scale(): number
	return scale
end

function Theme.px(n: number): number
	return math.floor(n * scale + 0.5)
end
local px = Theme.px

function Theme.corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px(radius))
	c.Parent = parent
end

function Theme.stroke(parent: Instance, color: Color3)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

-- A plain box. Position and size in design pixels.
function Theme.box(
	parent: Instance?,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3?,
	radius: number?
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = UDim2.fromOffset(px(x), px(y))
	f.Size = UDim2.fromOffset(px(w), px(h))
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	if radius then
		Theme.corner(f, radius)
	end
	f.Parent = parent
	return f
end

type TextStyle = "small" | "body" | "item" | "title" | "number" | "big" | "badge" | "note" | "name" | "banner"

local LIGHT = { small = true, body = true, note = true }

function Theme.textSize(style: TextStyle): number
	return math.floor((Theme.size :: any)[style] * scale * ratioOf() + 0.5)
end

-- Width of a text in screen pixels. Measured in the regular weight; the bold faces are a few percent
-- wider (measured in Figma), which WIDER covers.
local WIDER = 1.05

-- The words in the language of the player (D74). `text`, `textAt`, `textWidth`, `paragraph` and `title` do this by
-- themselves; whoever sets the Text of a label later on asks for it here.
function Theme.say(value: string, context: string?): string
	return Lang.text(value, context)
end

function Theme.textWidth(value: string, style: TextStyle): number
	local width =
		TextService:GetTextSize(Theme.say(value), Theme.textSize(style), FONT, Vector2.new(10000, 1000)).X
	return math.ceil(width * WIDER) + 2
end

function Theme.text(parent: Instance?, value: string, style: TextStyle, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = if (LIGHT :: any)[style] then Theme.font.semibold else Theme.font.bold
	t.TextSize = Theme.textSize(style)
	t.TextColor3 = color
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Center
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Text = Theme.say(value)
	t.Parent = parent
	return t
end

local ONE_LINE = 24 -- design pixels; a higher box may hold several lines, unless it is the face of a key

-- Text in a box given in design pixels.
function Theme.textAt(
	parent: Instance?,
	value: string,
	style: TextStyle,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number
): TextLabel
	local t = Theme.text(parent, value, style, color)
	t.Position = UDim2.fromOffset(px(x), px(y))
	t.Size = UDim2.fromOffset(px(w), px(h))
	-- The boxes are made for the English words; longer ones get smaller instead of being cut off.
	if t.Text ~= value and w > 0 and (h <= ONE_LINE or (parent ~= nil and parent.Name == "Face")) then
		Theme.fit(t, style, w)
	end
	return t
end

-- Makes one line of text smaller until it fits `w` design pixels.
function Theme.fit(label: TextLabel, style: TextStyle, w: number)
	local room = px(w)
	local wide = Theme.textWidth(label.Text, style) * label.TextSize / Theme.textSize(style)
	if wide > room then
		label.TextSize = math.max(8, math.floor(label.TextSize * room / wide))
	end
end

-- Text over several lines that gets smaller until it fits its box, so nothing of it is cut off.
function Theme.paragraph(
	parent: Instance,
	value: string,
	style: TextStyle,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number
): TextLabel
	local t = Theme.textAt(parent, value, style, color, x, y, w, h)
	t.TextWrapped = true
	t.TextTruncate = Enum.TextTruncate.None
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.LineHeight = 0.86
	t.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = Theme.textSize(style)
	limit.MinTextSize = math.min(8, limit.MaxTextSize)
	limit.Parent = t
	return t
end

-- The title of a window: clean letters behind a bar in the accent colour. Returns how wide it is.
function Theme.title(parent: Instance, value: string, x: number, y: number, maxW: number): number
	Theme.box(parent, "TitleBar", x, y + 2, 4, 20, Theme.color.accent, 2)
	local w = math.min(Theme.textWidth(value, "title") / scale + 4, maxW - 12)
	local label = Theme.textAt(parent, value, "title", Theme.color.text, x + 12, y - 1, w, 26)
	Theme.fit(label, "title", w)
	return w + 12
end

-- A hardware-style key: a face on a darker lip. The face sinks while it is held.
local LIP = 3

function Theme.key(
	parent: Instance?,
	name: string,
	face: Color3,
	lip: Color3,
	radius: number
): (TextButton, Frame)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.BackgroundColor3 = lip
	Theme.corner(b, radius)
	local f = Instance.new("Frame")
	f.Name = "Face"
	f.BorderSizePixel = 0
	f.BackgroundColor3 = face
	f.Size = UDim2.new(1, 0, 1, -px(LIP))
	Theme.corner(f, radius)
	f.Parent = b
	local function rest()
		f.Position = UDim2.new()
	end
	b.MouseButton1Down:Connect(function()
		f.Position = UDim2.fromOffset(0, px(LIP) - 1)
	end)
	b.MouseButton1Up:Connect(rest)
	b.MouseEnter:Connect(function()
		f.BackgroundColor3 = face:Lerp(Color3.new(1, 1, 1), 0.08)
	end)
	b.MouseLeave:Connect(function()
		f.BackgroundColor3 = face
		rest()
	end)
	b.Parent = parent
	return b, f
end

local POP = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function Theme.pop(target: GuiObject)
	local s = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Parent = target
	s.Scale = 1.05
	TweenService:Create(s, POP, { Scale = 1 }):Play()
end

return Theme
