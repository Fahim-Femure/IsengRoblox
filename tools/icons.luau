-- All icons of the game on one page, to look at without Roblox:
--
--   lune run tools/icons icons.html
--
-- Each one large, and in the sizes the HUD uses, on the game's dark and light backgrounds. The drawing follows
-- client/ui/Icons.
local fs = require("@lune/fs")
local process = require("@lune/process")

local IconShapes = require("../src/shared/ui/IconShapes")
local art = require("../src/shared/ui/IconArt")

local INK = "#2B2A2E"

local function channel(hex: string, at: number): number
	return tonumber(string.sub(hex, at, at + 1), 16) :: number
end

local function mix(hex: string, with: string, share: number): string
	local out = "#"
	for at = 2, 6, 2 do
		local value = channel(hex, at) + (channel(with, at) - channel(hex, at)) * share
		out ..= string.format("%02X", math.floor(value + 0.5))
	end
	return out
end

local function colorOf(name: string, main: string): string
	if name == "main" then
		return main
	elseif name == "shade" then
		return mix(main, "#000000", 0.3)
	elseif name == "light" then
		return mix(main, "#FFFFFF", 0.35)
	elseif name == "hole" then
		local bright = channel(main, 2) + channel(main, 4) + channel(main, 6) > 330
		return if bright then INK else "#FAF6EF"
	end
	return name
end

local function draw(p: any, color: string): string
	if p.kind == "box" then
		return string.format(
			'<rect x="%g" y="%g" width="%g" height="%g" rx="%g" fill="%s"/>',
			p.x,
			p.y,
			p.w,
			p.h,
			p.r,
			color
		)
	elseif p.kind == "disc" then
		return string.format('<circle cx="%g" cy="%g" r="%g" fill="%s"/>', p.x, p.y, p.w, color)
	elseif p.kind == "ring" then
		return string.format(
			'<circle cx="%g" cy="%g" r="%g" fill="none" stroke="%s" stroke-width="%g"/>',
			p.x,
			p.y,
			p.w,
			color,
			p.weight
		)
	end
	local list = {}
	for i = 1, #p.points, 2 do
		table.insert(list, string.format("%.2f,%.2f", p.points[i], p.points[i + 1]))
	end
	return string.format(
		'<%s points="%s" fill="none" stroke="%s" stroke-width="%g" stroke-linecap="butt" stroke-linejoin="bevel"/>',
		if p.closed then "polygon" else "polyline",
		table.concat(list, " "),
		color,
		p.weight
	)
end

local function svg(name: string, main: string, size: number): string
	local bright = channel(main, 2) + channel(main, 4) + channel(main, 6) > 330
	local parts = {}
	for _, p in IconShapes.pieces(art[name], if bright then nil else INK) do
		table.insert(parts, draw(p, colorOf(p.color, main)))
	end
	return string.format(
		'<svg width="%d" height="%d" viewBox="0 0 48 48">%s</svg>',
		size,
		size,
		table.concat(parts)
	)
end

local names = {}
for name in art do
	table.insert(names, name)
end
table.sort(names)
local cells = {}
for _, name in names do
	table.insert(
		cells,
		string.format(
			'<div class="cell"><div class="dark">%s<i>%s%s%s</i></div><div class="light">%s<i>%s%s</i><u>%s</u></div><b>%s</b></div>',
			svg(name, "#FAF6EF", 96),
			svg(name, "#F2A33A", 32),
			svg(name, "#C4BEB6", 20),
			svg(name, "#7FCB8B", 14),
			svg(name, "#2B2A2E", 64),
			svg(name, "#2B2A2E", 24),
			svg(name, "#2B2A2E", 16),
			svg(name, "#2B2A2E", 19),
			name
		)
	)
end
fs.writeFile(
	process.args[1] or "icons.html",
	[[<!doctype html><meta charset="utf-8"><title>Icons</title><style>
body{margin:0;padding:16px;background:#1F1E21;font:600 13px sans-serif;color:#FAF6EF}
.grid{display:grid;grid-template-columns:repeat(6,1fr);gap:12px}
.cell{border-radius:12px;overflow:hidden;background:#3A383E;text-align:center;padding-bottom:6px}
.dark,.light{display:flex;align-items:center;justify-content:center;gap:12px;padding:10px}
.dark{background:#2B2A2E}.light{background:#F3E7D1}
i{display:flex;flex-direction:column;gap:6px;align-items:center}
u{background:#F2A33A;padding:8px 6px;border-radius:8px;line-height:0}
</style><div class="grid">]]
		.. table.concat(cells)
		.. "</div>"
)
print(#names .. " icons")
