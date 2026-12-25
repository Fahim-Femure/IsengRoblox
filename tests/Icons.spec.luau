-- The game's own icons: what client/ui/Icons gets to draw.
local fs = require("@lune/fs")

local IconShapes = require("../src/shared/ui/IconShapes")
local art = require("../src/shared/ui/IconArt")
local store = require("../src/shared/config/store")
local styles = require("../src/shared/config/styles")

local WORDS = { main = true, shade = true, light = true, hole = true }

-- How far x, y is from the nearest line of an outline.
local function distance(points, closed, x, y)
	local n, best = #points / 2, math.huge
	for i = 1, if closed then n else n - 1 do
		local j = i % n + 1
		local ax, ay = points[2 * i - 1], points[2 * i]
		local dx, dy = points[2 * j - 1] - ax, points[2 * j] - ay
		local t = math.clamp(((x - ax) * dx + (y - ay) * dy) / math.max(1e-9, dx * dx + dy * dy), 0, 1)
		best = math.min(best, math.sqrt((x - ax - dx * t) ^ 2 + (y - ay - dy * t) ^ 2))
	end
	return best
end

local function inside(points, x, y)
	local hit, n = false, #points / 2
	for i = 1, n do
		local j = i % n + 1
		local ax, ay, bx, by = points[2 * i - 1], points[2 * i], points[2 * j - 1], points[2 * j]
		if (ay > y) ~= (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax then
			hit = not hit
		end
	end
	return hit
end

return function(T)
	T.describe("Icons", function()
		T.it("stay on their grid, in colours that exist, with strokes Roblox takes", function()
			for name, icon in art do
				for _, p in IconShapes.pieces(icon, "#2B2A2E") do
					T.truthy(
						WORDS[p.color] or string.match(p.color, "^#%x%x%x%x%x%x$"),
						name .. " " .. p.color
					)
					T.truthy(
						#p.points / 2 <= IconShapes.MAX_POINTS,
						name .. " has a stroke of " .. #p.points / 2
					)
					local reach = if p.kind == "disc" then p.w else p.weight / 2
					if p.kind == "box" then
						T.truthy(p.x >= -2 and p.y >= -2 and p.x + p.w <= 50 and p.y + p.h <= 50, name)
					elseif p.kind ~= "stroke" then
						local r = if p.kind == "ring" then p.w + reach else p.w
						T.truthy(p.x - r >= -2 and p.x + r <= 50 and p.y - r >= -2 and p.y + r <= 50, name)
					end
					for _, value in p.points do
						T.truthy(
							value - reach >= -3 and value + reach <= 51,
							name .. " leaves its grid: " .. value
						)
					end
				end
			end
		end)

		T.it("filled shapes have no gaps and nothing outside", function()
			for name, icon in art do
				for _, shape in icon.shapes do
					if shape.kind == "blob" or shape.kind == "star" then
						local pieces = IconShapes.pieces({ shapes = { shape } })
						for x = 0.5, 47.5 do
							for y = 0.5, 47.5 do
								local covered = false
								for _, p in pieces do
									covered = covered
										or if p.kind == "disc"
											then (x - p.x) ^ 2 + (y - p.y) ^ 2 <= p.w ^ 2
											else distance(p.points, p.closed, x, y) <= p.weight / 2
								end
								local edge = distance(shape.points, true, x, y)
								local within = inside(shape.points, x, y)
								-- Sharp tips end round, so points near the edge may be missed.
								if within and edge > 2.2 then
									T.truthy(covered, string.format("%s has a gap at %g, %g", name, x, y))
								elseif not within and edge > 0.3 then
									T.falsy(covered, string.format("%s spills at %g, %g", name, x, y))
								end
							end
						end
					end
				end
			end
		end)

		T.it("that the code asks for exist", function()
			for _, folder in { "src/client/ui", "src/client/controllers", "src/client/world" } do
				for _, file in fs.readDir(folder) do
					for name in
						string.gmatch(fs.readFile(folder .. "/" .. file), 'Icons%.draw%([%w_]+, "(%w+)"')
					do
						T.truthy(
							art[name] or fs.isFile("src/shared/ui/stickers/" .. name .. ".luau"),
							file .. " draws " .. name
						)
					end
				end
			end
		end)

		T.it("exist for every section of the store and every studio style", function()
			for _, section in store.sections do
				T.truthy(art[section.icon], section.icon)
			end
			for id, style in styles do
				if typeof(style) == "table" and style.icon then
					T.truthy(art[style.icon], id)
				end
			end
		end)
	end)
end
