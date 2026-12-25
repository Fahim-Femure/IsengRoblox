--!strict
-- The game's own icons, as shapes on a 48 x 48 grid (D53). client/ui/Icons draws them; `lune run tools/icons`
-- puts all of them on one page to look at. Everything is music gear or belongs to a studio: Cash is a gold
-- guitar pick, reputation a gold record, home a studio with a speaker in its wall.
--
-- Colours: "main" is the colour the caller asks for, "shade" and "light" are darker and lighter ones of it,
-- "hole" is what shows through it. Anything else is a colour of its own, so those icons look the same everywhere.
export type Shape =
	{ kind: "rect", x: number, y: number, w: number, h: number, r: number, color: string, turn: number? }
	| { kind: "circle", x: number, y: number, r: number, color: string }
	| { kind: "ring", x: number, y: number, r: number, weight: number, color: string }
	| { kind: "blob", points: { number }, color: string } -- a filled outline without dents
	| { kind: "star", points: { number }, color: string } -- a filled outline around its middle
	| { kind: "line", points: { number }, weight: number, color: string }
export type Art = { outline: number?, shapes: { Shape } } -- outline: a dark edge around everything

local INK, CREAM, GOLD, GOLD_DARK, GOLD_LIGHT = "#2B2A2E", "#FAF6EF", "#F2A33A", "#8A4F12", "#FFC865"
local TEAL, TEAL_LIGHT, TOMATO, TOMATO_DARK, WOOD = "#2E8C86", "#5CC4BA", "#DE5A3E", "#A83A24", "#B9844F"

local function rect(
	x: number,
	y: number,
	w: number,
	h: number,
	r: number,
	color: string,
	turn: number?
): Shape
	return { kind = "rect", x = x, y = y, w = w, h = h, r = r, color = color, turn = turn }
end
-- A bar with its middle at x, y.
local function bar(x: number, y: number, w: number, h: number, r: number, color: string, turn: number): Shape
	return rect(x - w / 2, y - h / 2, w, h, r, color, turn)
end
local function circle(x: number, y: number, r: number, color: string): Shape
	return { kind = "circle", x = x, y = y, r = r, color = color }
end
local function ring(x: number, y: number, r: number, weight: number, color: string): Shape
	return { kind = "ring", x = x, y = y, r = r, weight = weight, color = color }
end
local function blob(points: { number }, color: string): Shape
	return { kind = "blob", points = points, color = color }
end
local function line(points: { number }, weight: number, color: string): Shape
	return { kind = "line", points = points, weight = weight, color = color }
end

-- A line that runs smoothly through its points (Catmull-Rom, `steps` pieces between two points).
local function curve(points: { number }, weight: number, color: string, steps: number): Shape
	local n = #points / 2
	local function at(i: number): (number, number)
		local k = math.clamp(i, 1, n)
		return points[2 * k - 1], points[2 * k]
	end
	local out = { points[1], points[2] }
	for i = 1, n - 1 do
		local ax, ay = at(i - 1)
		local bx, by = at(i)
		local cx, cy = at(i + 1)
		local dx, dy = at(i + 2)
		for s = 1, steps do
			local t = s / steps
			local a, b = -0.5 * t ^ 3 + t ^ 2 - 0.5 * t, 1.5 * t ^ 3 - 2.5 * t ^ 2 + 1
			local c, d = -1.5 * t ^ 3 + 2 * t ^ 2 + 0.5 * t, 0.5 * t ^ 3 - 0.5 * t ^ 2
			table.insert(out, a * ax + b * bx + c * cx + d * dx)
			table.insert(out, a * ay + b * by + c * cy + d * dy)
		end
	end
	return line(out, weight, color)
end

-- A five-pointed star.
local function star(x: number, y: number, outer: number, inner: number, color: string): Shape
	local points = {}
	for i = 0, 9 do
		local r = if i % 2 == 0 then outer else inner
		local a = -math.pi / 2 + i * math.pi / 5
		table.insert(points, x + r * math.cos(a))
		table.insert(points, y + r * math.sin(a))
	end
	return { kind = "star", points = points, color = color }
end

-- Part of a circle as a line, angles in degrees, 0 to the right and 90 down.
local function arc(
	x: number,
	y: number,
	r: number,
	from: number,
	to: number,
	weight: number,
	color: string
): Shape
	local points = {}
	for i = 0, 14 do
		local a = math.rad(from + (to - from) * i / 14)
		table.insert(points, x + r * math.cos(a))
		table.insert(points, y + r * math.sin(a))
	end
	return line(points, weight, color)
end

-- A guitar pick around 24, 21.
local PICK = {
	24,
	45.5,
	19.5,
	42.6,
	13.8,
	35.6,
	8.2,
	26.2,
	4.2,
	17.4,
	3.6,
	12.4,
	4.6,
	9,
	7.6,
	6.2,
	13,
	4.2,
	24,
	3,
	35,
	4.2,
	40.4,
	6.2,
	43.4,
	9,
	44.4,
	12.4,
	43.8,
	17.4,
	39.8,
	26.2,
	34.2,
	35.6,
	28.5,
	42.6,
}
local function pick(scale: number, up: number, color: string): Shape
	local points = {}
	for i = 1, #PICK, 2 do
		table.insert(points, 24 + (PICK[i] - 24) * scale)
		table.insert(points, 21 + (PICK[i + 1] - 21) * scale - up)
	end
	return blob(points, color)
end

-- An eighth note with its head at x, y.
local function note(x: number, y: number, size: number, color: string): { Shape }
	return {
		circle(x, y, 4.6 * size, color),
		rect(x + 1.8 * size, y - 17 * size, 3 * size, 17.4 * size, 1.4 * size, color),
		line({
			x + 3.4 * size,
			y - 15.6 * size,
			x + 8.6 * size,
			y - 13.4 * size,
			x + 10 * size,
			y - 7.6 * size,
		}, 3.2 * size, color),
	}
end

local function with(first: { Shape }, more: { Shape }): { Shape }
	local all = table.clone(first)
	for _, shape in more do
		table.insert(all, shape)
	end
	return all
end

local art: { [string]: Art } = {
	-- Full colour --------------------------------------------------------------------
	cash = {
		shapes = with({
			pick(1, 0, GOLD_DARK),
			pick(0.87, 0.6, GOLD),
			pick(0.68, 1.2, GOLD_LIGHT),
			line({ 9.6, 14.5, 10.4, 10.8, 14.6, 8.2, 20, 7.2 }, 2.6, "#FFF3D6"),
		}, note(20, 27, 0.92, GOLD_DARK)),
	},
	reputation = {
		shapes = {
			circle(24, 24, 22.5, "#1B1A1D"),
			ring(24, 24, 21.4, 2, "#77727F"),
			ring(24, 24, 16.8, 1.2, "#55515C"),
			star(24, 24.6, 15.4, 7.2, GOLD),
			star(24, 24.2, 9, 4.6, GOLD_LIGHT),
			circle(24, 24.4, 1.9, GOLD_DARK),
		},
	},
	home = {
		outline = 2.4,
		shapes = {
			rect(33, 8, 5.6, 12, 1, TOMATO),
			rect(8.5, 21, 31, 21.5, 3, CREAM),
			blob({ 24, 5, 45, 21, 43, 25.4, 5, 25.4, 3, 21 }, TEAL),
			line({ 9.4, 20.6, 24, 9.4 }, 2.4, TEAL_LIGHT),
			circle(18, 33.6, 5.8, INK),
			circle(18, 33.6, 2.7, GOLD),
			rect(28, 29.6, 7.6, 12.9, 2, WOOD),
			circle(33.4, 36.6, 1.1, GOLD_LIGHT),
		},
	},
	train = { -- of the City Station, coming in
		outline = 2.4,
		shapes = {
			line({ 14, 38, 8.6, 45.4 }, 3.4, "#7A6F63"),
			line({ 34, 38, 39.4, 45.4 }, 3.4, "#7A6F63"),
			rect(8, 4, 32, 35.5, 8, TEAL),
			rect(8, 25.4, 32, 4.4, 0, CREAM),
			rect(14.6, 6.8, 18.8, 5, 1.6, GOLD_LIGHT),
			rect(12.4, 13.8, 10.6, 9.6, 2, INK),
			rect(25, 13.8, 10.6, 9.6, 2, INK),
			rect(14, 15.2, 3.4, 6.4, 1, "#8FC3D6"),
			rect(26.6, 15.2, 3.4, 6.4, 1, "#8FC3D6"),
			circle(15, 34.4, 2.7, GOLD_LIGHT),
			circle(33, 34.4, 2.7, GOLD_LIGHT),
			rect(20, 32.6, 8, 3.6, 1.6, INK),
		},
	},
	build = { -- the blueprint of a studio, and the pencil
		outline = 2.4,
		shapes = {
			rect(4, 7, 36, 33, 3, "#2F6FA8"),
			rect(4, 7, 5, 33, 2.5, "#24557F"),
			line({ 13, 21.5, 24, 12.5, 35, 21.5 }, 2.4, CREAM),
			line({ 15.5, 21, 15.5, 34, 32.5, 34, 32.5, 21 }, 2.4, CREAM),
			circle(24, 27.5, 4.2, CREAM),
			circle(24, 27.5, 1.8, "#2F6FA8"),
			bar(37, 33, 7, 20, 1.5, GOLD, -38),
			bar(43.2, 25, 7, 4, 1.5, TOMATO, -38),
			blob({ 27.6, 40.2, 33, 44.5, 25.8, 46.6 }, "#F3D9A8"),
		},
	},
	quest = { -- a set list, taped to the wall
		outline = 2.4,
		shapes = {
			rect(9, 7.5, 30, 36, 3, CREAM, -4),
			rect(16.5, 3.4, 15, 7.4, 1.4, GOLD, -7),
			line({ 13.6, 20.4, 16.2, 23, 20.8, 17.2 }, 3.2, TEAL),
			line({ 25, 20.4, 34, 19.8 }, 3, "#B7AC99"),
			line({ 14.2, 30, 16.8, 32.6, 21.4, 26.8 }, 3.2, TEAL),
			line({ 25.6, 30, 34.6, 29.4 }, 3, "#B7AC99"),
			circle(18, 38.4, 2.1, TOMATO),
			line({ 26, 38.6, 32, 38.2 }, 3, "#B7AC99"),
		},
	},
	shop = { -- a gig bag
		outline = 2.4,
		shapes = with({
			curve(
				{ 15.6, 18, 15.6, 11.6, 18.4, 6.8, 24, 4.8, 29.6, 6.8, 32.4, 11.6, 32.4, 18 },
				3.8,
				TOMATO_DARK,
				4
			),
			blob({ 8.6, 15, 39.4, 15, 43, 43, 5, 43 }, TOMATO),
			blob({ 6, 35.6, 42, 35.6, 43, 43, 5, 43 }, "#BF4A31"),
		}, note(20, 34.4, 0.88, CREAM)),
	},
	wire = { -- a jack plug on its cable
		outline = 1.8,
		shapes = {
			curve({ 4.4, 39.6, 10, 43.2, 16, 40.6, 16.6, 34.6, 20, 28.4 }, 4.4, TEAL_LIGHT, 6),
			bar(24, 24, 15, 11, 3, TOMATO, -45),
			bar(31.2, 16.8, 4.6, 8.8, 1.4, GOLD, -45),
			bar(36, 12, 9.4, 5, 1, "#D9D3C8", -45),
			circle(41, 7, 3.4, GOLD),
		},
	},
	walk = { -- a sneaker
		outline = 1.8,
		shapes = {
			blob({ 6, 14.6, 18.6, 13, 24.4, 20.4, 24.4, 35, 5, 35 }, CREAM),
			blob({ 22, 18, 34.6, 25, 42.6, 27.6, 44, 35, 22, 35 }, CREAM),
			rect(3.6, 33, 41.4, 6.6, 3.2, TOMATO),
			line({ 21.4, 23, 26.8, 19.6 }, 2.8, TEAL),
			line({ 26.6, 26, 32, 22.8 }, 2.8, TEAL),
			line({ 10.4, 19.4, 10.4, 28.6 }, 3.2, TEAL),
		},
	},
	crown = {
		outline = 1.8,
		shapes = {
			blob({ 8, 36, 3.6, 14, 17, 25, 17, 36 }, GOLD),
			blob({ 31, 36, 31, 25, 44.4, 14, 40, 36 }, GOLD),
			blob({ 13, 36, 24, 8, 35, 36 }, GOLD),
			rect(7.6, 33, 32.8, 9, 2.4, GOLD_DARK),
			circle(3.9, 12.6, 3.1, GOLD_LIGHT),
			circle(44.1, 12.6, 3.1, GOLD_LIGHT),
			circle(24, 7, 3.5, GOLD_LIGHT),
			circle(24, 37.4, 2.6, TEAL_LIGHT),
			circle(14.6, 37.4, 2, TOMATO),
			circle(33.4, 37.4, 2, TOMATO),
		},
	},
	bulb = {
		shapes = {
			line({ 5.4, 12, 9.4, 14.4 }, 3, GOLD),
			line({ 42.6, 12, 38.6, 14.4 }, 3, GOLD),
			circle(24, 20, 13, GOLD),
			blob({ 16.6, 27, 31.4, 27, 29.2, 36, 18.8, 36 }, GOLD),
			circle(24, 19, 9, GOLD_LIGHT),
			line({ 19.4, 21, 21.7, 25.2, 24, 21, 26.3, 25.2, 28.6, 21 }, 2.2, GOLD_DARK),
			rect(18, 35.6, 12, 3.8, 1.8, "#A9A3AE"),
			rect(19.8, 40.4, 8.4, 3.6, 1.8, "#7C7683"),
		},
	},

	-- What the shop sells (config/robux `art`) ------------------------------------------
	double = { -- two picks
		outline = 1.8,
		shapes = {
			blob({ 30, 44, 18, 30, 13, 17, 16, 10, 30, 7, 44, 10, 47, 17, 42, 30 }, GOLD_DARK),
			blob({ 18, 46, 6, 31, 1, 17, 4, 9, 18, 6, 32, 9, 35, 17, 30, 31 }, GOLD),
			blob({ 18, 38, 9.6, 27.4, 6.4, 18, 8.4, 13, 18, 11, 27.6, 13, 29.6, 18, 26.4, 27.4 }, GOLD_LIGHT),
			rect(16.4, 15, 3, 13.4, 1.2, GOLD_DARK),
			circle(14.8, 28, 3.9, GOLD_DARK),
			line({ 18, 16.4, 23.4, 18.8, 24.2, 23 }, 2.8, GOLD_DARK),
		},
	},
	robot = { -- a plug that finds its socket by itself
		outline = 1.8,
		shapes = {
			curve({ 3, 40, 9, 44, 15, 40, 15, 33, 18, 28 }, 4.2, TEAL_LIGHT, 6),
			bar(21.4, 24.6, 14, 11, 3, TOMATO, -45),
			bar(28, 18, 4.4, 8.6, 1.4, GOLD, -45),
			bar(32.4, 13.6, 8.4, 4.8, 1, "#D9D3C8", -45),
			ring(39, 9, 6.6, 3.2, CREAM),
			line({ 27, 38, 33, 38 }, 2.8, GOLD_LIGHT),
			line({ 30, 32, 35, 29 }, 2.8, GOLD_LIGHT),
			line({ 21, 41, 22, 46 }, 2.8, GOLD_LIGHT),
		},
	},
	sofa = {
		outline = 1.8,
		shapes = {
			rect(9, 10, 30, 22, 6, TOMATO_DARK),
			rect(11, 13, 12.4, 14, 3, TOMATO),
			rect(24.6, 13, 12.4, 14, 3, TOMATO),
			rect(3, 20, 9.4, 19, 4.4, TOMATO),
			rect(35.6, 20, 9.4, 19, 4.4, TOMATO),
			rect(10.4, 27, 27.2, 9.6, 2.4, "#F07A5E"),
			rect(6.4, 38, 4, 5, 1, WOOD),
			rect(37.6, 38, 4, 5, 1, WOOD),
		},
	},
	jar = { -- for tips
		outline = 1.8,
		shapes = {
			rect(9, 13, 30, 32, 8, "#CFE3E2"),
			rect(12, 22, 24, 20, 5, GOLD_DARK),
			circle(18, 35, 5.4, GOLD),
			circle(29.6, 36, 5.4, GOLD_LIGHT),
			circle(24, 28.6, 5.4, GOLD),
			circle(16.4, 26.6, 3.8, GOLD_LIGHT),
			circle(32, 27, 3.8, GOLD),
			rect(12, 7, 24, 7.4, 2.4, TEAL),
			rect(20, 3.4, 8, 6, 1.6, GOLD),
			line({ 13.6, 18.6, 13.6, 33 }, 2.4, CREAM),
		},
	},
	deal = { -- a gold record in its frame
		outline = 1.8,
		shapes = {
			rect(4, 3, 40, 42, 3, WOOD),
			rect(8, 7, 32, 34, 1.6, INK),
			circle(24, 22, 12.6, GOLD),
			ring(24, 22, 9.4, 1.2, GOLD_DARK),
			circle(24, 22, 4.4, TOMATO),
			circle(24, 22, 1.4, CREAM),
			rect(15, 36.4, 18, 3, 1, GOLD_LIGHT),
		},
	},
	tour = { -- the tour bus
		outline = 1.8,
		shapes = {
			rect(2, 11, 44, 27, 5, TEAL),
			rect(2, 27, 44, 4, 0.6, GOLD),
			rect(5.6, 15, 8.6, 9, 1.8, "#CFE3E2"),
			rect(16.4, 15, 8.6, 9, 1.8, "#CFE3E2"),
			rect(27.2, 15, 8.6, 9, 1.8, "#CFE3E2"),
			rect(38, 15, 8, 14, 1.8, "#CFE3E2"),
			rect(10, 6, 24, 5.4, 1.6, WOOD),
			circle(12.6, 38, 5.6, INK),
			circle(12.6, 38, 2.4, CREAM),
			circle(35.4, 38, 5.6, INK),
			circle(35.4, 38, 2.4, CREAM),
		},
	},
	hit = { -- a record on its way up
		outline = 1.8,
		shapes = {
			circle(19, 28, 16.4, INK),
			ring(19, 28, 12.2, 1.2, "#5A5761"),
			ring(19, 28, 9, 1.2, "#5A5761"),
			circle(19, 28, 5.6, GOLD),
			circle(19, 28, 1.6, INK),
			rect(34.6, 14, 6, 30, 1.4, TOMATO),
			blob({ 37.6, 1.6, 47, 15, 28.2, 15 }, TOMATO),
		},
	},
	rush = { -- a sneaker in a hurry
		outline = 1.8,
		shapes = {
			line({ 2.6, 16, 11, 16 }, 3, GOLD),
			line({ 1.6, 24, 8, 24 }, 3, GOLD),
			line({ 2.6, 32, 9, 32 }, 3, GOLD),
			blob({ 13.6, 12.6, 25, 11, 30, 18, 30, 34, 12.6, 34 }, CREAM),
			blob({ 28, 16, 38, 23.4, 45, 26, 46.4, 34, 28, 34 }, CREAM),
			rect(11.4, 32, 35.6, 6.6, 3.2, TOMATO),
			line({ 27, 21, 32, 17.8 }, 2.8, TEAL),
			line({ 32, 24.4, 37, 21.2 }, 2.8, TEAL),
			line({ 17.6, 17.6, 17.6, 27 }, 3.2, TEAL),
		},
	},

	-- One colour, as asked for ---------------------------------------------------------
	pick = { shapes = { pick(1, 0, "main") } },
	triangle = { outline = 3, shapes = { blob({ 24, 7, 43, 40, 5, 40 }, "main") } }, -- the marker of a TS socket
	check = { shapes = { line({ 8.6, 25.4, 19, 35.6, 39.4, 12.4 }, 7.2, "main") } },
	close = {
		shapes = {
			line({ 11.4, 11.4, 36.6, 36.6 }, 6.6, "main"),
			line({ 36.6, 11.4, 11.4, 36.6 }, 6.6, "main"),
		},
	},
	lock = { -- the padlock of a flight case
		shapes = {
			curve(
				{ 14.8, 22, 14.8, 15.4, 17.6, 9.8, 24, 7.2, 30.4, 9.8, 33.2, 15.4, 33.2, 22 },
				5,
				"main",
				4
			),
			rect(8.4, 19.6, 31.2, 23.6, 5.4, "main"),
			circle(24, 29, 3.7, "hole"),
			rect(22.3, 29.6, 3.4, 8, 1.6, "hole"),
		},
	},
	clock = { -- a metronome
		shapes = {
			blob({ 17.6, 4.6, 30.4, 4.6, 39.4, 43, 8.6, 43 }, "main"),
			blob({ 20.6, 11, 27.4, 11, 32.2, 33, 15.8, 33 }, "hole"),
			line({ 24, 32, 32.6, 8.6 }, 3, "main"),
			circle(29.6, 17.4, 3.5, "main"),
		},
	},
	alert = {
		shapes = {
			circle(24, 24, 20.4, "main"),
			rect(21.3, 11, 5.4, 16.6, 2.6, "hole"),
			circle(24, 34, 3.3, "hole"),
		},
	},
	turn = {
		shapes = {
			arc(24, 25.4, 14.4, -46, 214, 5.4, "main"),
			blob({ 29.4, 4.4, 41.6, 12.6, 28, 19.4 }, "main"),
		},
	},
	cable = {
		shapes = {
			curve({
				10.4,
				32,
				10.2,
				39.4,
				15.6,
				43.4,
				21.6,
				40,
				23,
				31,
				20.8,
				21,
				22.8,
				12.4,
				28.6,
				9.4,
				34,
				11.6,
			}, 4.2, "main", 4),
			bar(11.4, 27, 9.4, 12.6, 2.8, "main", 8),
			rect(9.6, 14.6, 4.8, 8, 1.4, "shade", 8),
			bar(38, 13.8, 12.6, 9.4, 2.8, "main", 24),
		},
	},
	guitar = {
		shapes = {
			line({ 25, 23, 38, 10 }, 5.4, "main"),
			bar(40, 8, 10, 7.6, 2, "shade", -45),
			circle(16.4, 32.6, 11.4, "main"),
			circle(24.4, 24.4, 8.2, "main"),
			circle(18.8, 30.2, 4, "hole"),
			bar(12, 37, 9, 3, 1.4, "hole", 45),
		},
	},
	mic = {
		shapes = {
			blob({ 21.6, 28, 29, 20.6, 43, 36.6, 37.6, 42 }, "main"),
			bar(24.4, 23.6, 4.2, 15.4, 2, "shade", -45),
			circle(16.4, 15.6, 11.4, "main"),
			line({ 9.6, 13.4, 18.8, 22.6 }, 2, "hole"),
			line({ 13, 8.4, 23.6, 19 }, 2, "hole"),
			line({ 9.4, 19.6, 20.4, 8.6 }, 2, "hole"),
		},
	},
	mixer = {
		shapes = {
			rect(5, 7, 38, 34, 5, "main"),
			line({ 14.6, 13.6, 14.6, 34.4 }, 3, "hole"),
			line({ 24, 13.6, 24, 34.4 }, 3, "hole"),
			line({ 33.4, 13.6, 33.4, 34.4 }, 3, "hole"),
			rect(9.8, 17, 9.6, 6.6, 2.2, "shade"),
			rect(19.2, 26, 9.6, 6.6, 2.2, "shade"),
			rect(28.6, 14.4, 9.6, 6.6, 2.2, "shade"),
		},
	},
	speaker = {
		shapes = {
			rect(10, 3.6, 28, 40.8, 5, "main"),
			circle(24, 30, 9.4, "hole"),
			circle(24, 30, 5.8, "shade"),
			circle(24, 30, 2.3, "hole"),
			circle(24, 12.8, 4.6, "hole"),
			circle(24, 12.8, 1.9, "shade"),
		},
	},
	plug = {
		shapes = {
			rect(16, 5, 4.6, 13, 2, "shade"),
			rect(27.4, 5, 4.6, 13, 2, "shade"),
			line({ 24, 32, 24, 43 }, 5, "main"),
			rect(11, 15.4, 26, 18.6, 6, "main"),
			line({ 26, 18.6, 21.4, 25, 26.4, 25, 22, 31 }, 2.4, "hole"),
		},
	},
	lamp = {
		shapes = {
			rect(22, 22, 4, 18, 1.6, "shade"),
			rect(13, 38.4, 22, 5, 2.4, "main"),
			blob({ 16.6, 5, 31.4, 5, 39, 24, 9, 24 }, "main"),
			line({ 14.6, 20, 18.8, 9.4 }, 2, "light"),
		},
	},
	keys = {
		shapes = {
			rect(4, 9, 40, 30, 4, "main"),
			line({ 14, 27, 14, 39 }, 2, "hole"),
			line({ 24, 27, 24, 39 }, 2, "hole"),
			line({ 34, 27, 34, 39 }, 2, "hole"),
			rect(10.6, 9, 6.8, 18, 1.4, "hole"),
			rect(20.6, 9, 6.8, 18, 1.4, "hole"),
			rect(30.6, 9, 6.8, 18, 1.4, "hole"),
		},
	},
	sax = {
		shapes = {
			curve(
				{ 9, 9, 16, 5, 21, 9.6, 21.6, 22, 22.6, 33, 28, 39.4, 34.6, 34.6, 36.4, 24 },
				6.4,
				"main",
				3
			),
			blob({ 28.4, 14.6, 46, 14.6, 40, 27, 33, 27 }, "main"),
			rect(27.4, 11.4, 19.4, 4.4, 2.2, "light"),
			circle(21.6, 17, 1.9, "hole"),
			circle(22, 23.6, 1.9, "hole"),
			circle(23.4, 30.2, 1.9, "hole"),
		},
	},
	violin = {
		shapes = {
			line({ 24, 4.6, 24, 20 }, 3.4, "shade"),
			line({ 19, 7.6, 29, 7.6 }, 2.6, "shade"),
			circle(24, 20.6, 7.4, "main"),
			circle(24, 34.6, 9.6, "main"),
			rect(18.4, 20, 11.2, 14, 1, "main"),
			line({ 24, 14, 24, 40 }, 2, "hole"),
			line({ 19.4, 33.6, 28.6, 33.6 }, 2.2, "hole"),
			line({ 38, 10, 38, 42 }, 2.2, "shade"),
		},
	},
	drums = {
		shapes = {
			line({ 9.6, 4.6, 22, 14 }, 3.6, "shade"),
			line({ 38.4, 4.6, 26, 14 }, 3.6, "shade"),
			rect(7.4, 19, 33.2, 23, 4.6, "main"),
			line({ 10.4, 38.4, 17, 27, 24, 38.4, 31, 27, 37.6, 38.4 }, 2.2, "hole"),
			rect(4.8, 14, 38.4, 8.8, 4.2, "light"),
		},
	},
	amp = {
		shapes = {
			rect(17, 4.4, 14, 7, 2.6, "shade"),
			rect(5, 8, 38, 34.6, 5, "main"),
			circle(12.6, 14.6, 2.1, "hole"),
			circle(19.4, 14.6, 2.1, "hole"),
			circle(26.2, 14.6, 2.1, "hole"),
			rect(32, 12.8, 6.4, 3.6, 1.6, "hole"),
			rect(9.6, 20.4, 28.8, 17.6, 2.8, "hole"),
			circle(24, 29.2, 6.6, "shade"),
			circle(24, 29.2, 2.6, "hole"),
		},
	},
}

return art
