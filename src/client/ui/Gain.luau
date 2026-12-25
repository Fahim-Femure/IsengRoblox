--!strict
-- The good news of something one can buy (D57): "+20% Cash", "Clients pay x40", "2x faster", as a bright plate with large
-- letters. Every card, list and offer uses this one, so what an upgrade brings is always the first thing to read. Also
-- the level of an instrument as five bars, like on a mixer. Sizes are design pixels (ui/Theme).
local Icons = require(script.Parent:WaitForChild("Icons") :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme") :: ModuleScript) :: any

local color, px = Theme.color, Theme.px
local hex = Color3.fromHex

export type Look = { face: Color3, rim: Color3, text: Color3, icon: string? }
local CASH: Look = { face = hex("#4A3617"), rim = hex("#F2A33A"), text = hex("#FFD27A"), icon = "cash" }
local FAME: Look = { face = hex("#3F3550"), rim = hex("#A48BD6"), text = hex("#DCCBFF"), icon = "reputation" }
local GOOD: Look = { face = hex("#234A33"), rim = hex("#5CC06A"), text = hex("#A9F0B4") }

local Gain = {}

-- Cash is gold, reputation violet, everything else green.
function Gain.look(text: string): Look
	if string.find(text, "Cash") or string.find(text, "pay") then
		return CASH
	elseif string.find(text, "Reputation") then
		return FAME
	end
	return GOOD
end

local SIZES = {
	small = { h = 21, style = "item", icon = 14, side = 7 },
	normal = { h = 27, style = "number", icon = 18, side = 9 },
	large = { h = 36, style = "title", icon = 23, side = 12 },
}

local function widthOf(text: string, style: string): number
	return Theme.textWidth(text, style) / Theme.scale()
end

-- How wide the plate for this text is.
function Gain.width(text: string, size: string): number
	local s = (SIZES :: any)[size]
	local icon = if Gain.look(text).icon then s.icon + 5 else 0
	return widthOf(text, s.style) + 2 * s.side + icon + 4
end

function Gain.height(size: string): number
	return (SIZES :: any)[size].h
end

-- Draws the plate, at most `room` wide: a longer text gets smaller. Returns the plate and its width.
function Gain.plate(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	size: string,
	room: number
): (Frame, number)
	local s, look = (SIZES :: any)[size], Gain.look(text)
	local w = math.min(room, Gain.width(text, size))
	local plate = Theme.box(parent, "Gain", x, y, w, s.h, look.face, s.h / 2)
	Theme.stroke(plate, look.rim)
	local at = s.side
	if look.icon then
		Icons.draw(plate, look.icon, at, (s.h - s.icon) / 2, s.icon, nil, look.face)
		at += s.icon + 5
	end
	local label = Theme.textAt(plate, text, s.style, look.text, at, 0, w - at - s.side + 2, s.h)
	label.FontFace = Theme.font.bold
	Theme.fit(label, s.style, w - at - s.side + 2)
	return plate, w
end

local BARS, STEP = 5, 6

-- Five bars, `level` of them lit, and the name of the level if there is one. Returns how wide it is.
function Gain.meter(parent: Instance, level: number, name: string?, x: number, y: number): number
	local holder = Theme.box(parent, "Level", x, y, BARS * STEP, 15)
	for i = 1, BARS do
		local h = 3 + i * 2.4
		Theme.box(
			holder,
			"Bar",
			(i - 1) * STEP,
			15 - h,
			4.4,
			h,
			if i <= level then color.text else color.line,
			1
		)
	end
	if not name then
		return BARS * STEP
	end
	local w = widthOf(name, "small") * 1.06
	local label = Theme.textAt(parent, name, "small", color.text, x + BARS * STEP + 5, y - 2, w + 4, 19)
	label.FontFace = Theme.font.bold
	return BARS * STEP + 5 + w
end

Gain.px = px

return Gain
