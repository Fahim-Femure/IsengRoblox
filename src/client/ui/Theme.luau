--!strict
-- Look of the HUD: colours (from T_Palette_512, D9), fonts and the few building blocks every part of
-- it uses. Sizes are written in design pixels (the 844 x 390 phone frame in Figma, page "HUD game
-- (UI)") and go through `px`, so one number scales the whole HUD to the screen.
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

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
	tape = rgb("#E8DCC0"),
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
	tape = 17,
	number = 18,
	big = 30,
	badge = 11,
	note = 11.5,
	name = 13.5,
	banner = 34, -- on tape
}

local UI_FAMILY = "rbxasset://fonts/families/TitilliumWeb.json"
local TAPE_FAMILY = "rbxasset://fonts/families/PermanentMarker.json"
Theme.font = {
	semibold = Font.new(UI_FAMILY, Enum.FontWeight.SemiBold),
	bold = Font.new(UI_FAMILY, Enum.FontWeight.Bold),
	tape = Font.new(TAPE_FAMILY),
}

-- TextSize is a line height, not the font size design tools use, and the ratio differs per font.
-- Measure a known string once: its width at 100 px in Figma is EM_WIDTH.
local SAMPLE = "Acoustic Guitar"
local EM_WIDTH = { ui = 634, tape = 781 }
local ratios: { [string]: number } = {}

local function ratioOf(kind: string): number
	local known = ratios[kind]
	if known then
		return known
	end
	local font = if kind == "tape" then Enum.Font.PermanentMarker else Enum.Font.TitilliumWeb
	local width = TextService:GetTextSize(SAMPLE, 100, font, Vector2.new(10000, 1000)).X
	if width <= 0 then
		return 1.5 -- font not ready yet: use the typical ratio and measure again next time
	end
	local ratio = math.clamp((EM_WIDTH :: any)[kind] / width, 1, 1.8)
	ratios[kind] = ratio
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

type TextStyle = "small" | "body" | "item" | "tape" | "number" | "big" | "badge" | "note" | "name" | "banner"

local ON_TAPE = { tape = true, banner = true }
local LIGHT = { small = true, body = true, note = true }

local function kindOf(style: TextStyle): string
	return if (ON_TAPE :: any)[style] then "tape" else "ui"
end

function Theme.textSize(style: TextStyle): number
	local kind = kindOf(style)
	return math.floor((Theme.size :: any)[style] * scale * ratioOf(kind) + 0.5)
end

-- Width of a text in screen pixels. Measured in the regular weight; the bold faces are a few percent
-- wider (measured in Figma), which WIDER covers.
local WIDER = { ui = 1.05, tape = 1 }

function Theme.textWidth(value: string, style: TextStyle): number
	local kind = kindOf(style)
	local font = if kind == "tape" then Enum.Font.PermanentMarker else Enum.Font.TitilliumWeb
	local width = TextService:GetTextSize(value, Theme.textSize(style), font, Vector2.new(10000, 1000)).X
	return math.ceil(width * (WIDER :: any)[kind]) + 2
end

function Theme.text(parent: Instance?, value: string, style: TextStyle, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = if (ON_TAPE :: any)[style]
		then Theme.font.tape
		elseif (LIGHT :: any)[style] then Theme.font.semibold
		else Theme.font.bold
	t.TextSize = Theme.textSize(style)
	t.TextColor3 = color
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Center
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Text = value
	t.Parent = parent
	return t
end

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
	return t
end

-- Makes one line of text smaller until it fits `w` design pixels.
function Theme.fit(label: TextLabel, style: TextStyle, w: number)
	local room, wide = px(w), Theme.textWidth(label.Text, style)
	if wide > room then
		label.TextSize = math.max(8, math.floor(label.TextSize * room / wide))
	end
end

-- A name in marker on a strip of tape, like the labels on a mixer. Returns how wide it is.
local TEETH = { 3, 1, 4, 2, 4, 1 }

function Theme.tape(parent: Instance, value: string, x: number, y: number, maxW: number): number
	local w = math.min(Theme.textWidth(value, "tape") / scale + 6, maxW - 8)
	local strip = Theme.box(parent, "Tape", x + 4, y, w, 24, Theme.color.tape)
	strip.Rotation = -1.5
	for i, out in TEETH do
		Theme.box(strip, "TornLeft", -out, (i - 1) * 4, out + 1, 4, Theme.color.tape)
		Theme.box(strip, "TornRight", w - 1, (i - 1) * 4, TEETH[7 - i] + 1, 4, Theme.color.tape)
	end
	local label = Theme.text(strip, value, "tape", Theme.color.ink)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.ZIndex = 2
	Theme.fit(label, "tape", w - 4)
	return w + 8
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
