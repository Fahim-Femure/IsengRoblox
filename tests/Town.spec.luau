-- The style of the town (D58, the page "Gaya Peta" in Figma): the kit the street is made of, plain colours without
-- Roblox's textures, and the lit edge of the plot in front of a player.
local roblox = require("@lune/roblox")

local Offline = require("./lib/Offline")

local env = Offline.new()
local Kit = env.require("server/lib/Kit")
local PlotBuilder = env.require("server/lib/PlotBuilder")
local Props = env.require("server/lib/Props")
local Trees = env.require("server/lib/Trees")
local Turf = env.require("server/lib/Turf")
local plot = env.require("shared/config/plot")
local ports = env.require("shared/config/portStyles")
local town = env.require("shared/config/town")

local colors = town.colors

local function hexOf(p)
	local function part(share)
		return string.format("%02X", math.round(share * 255))
	end
	return "#" .. part(p.color[1]) .. part(p.color[2]) .. part(p.color[3])
end

-- What `make` builds with a kit that stands in the middle of the world.
local function built(make)
	local folder = roblox.Instance.new("Folder")
	make(Kit.at(roblox.CFrame.new(), folder, "Piece"), folder)
	return Offline.parts(folder)
end

local function top(p)
	-- Drums lie on their side.
	local high = if p.shape == "Cylinder" and math.abs(p.at[7]) > 0.99 then p.size[1] else p.size[2]
	return p.at[2] + high / 2
end

local function highest(parts)
	local best = 0
	for _, p in parts do
		best = math.max(best, top(p))
	end
	return best
end

return function(T)
	T.describe("The street kit", function()
		T.it("has the pieces of the design, each with its number of parts", function()
			local random = env.Random.new(1)
			local at = roblox.Vector3.new(0, 0, 0)
			local kit = {
				{
					"crossing",
					14,
					function(k)
						Props.crossing(k, 0, 0, 9.7)
					end,
				},
				{
					"level mark",
					5,
					function(k)
						Props.mark(k, 0, 0, 1)
					end,
				},
				{
					"record tile",
					4,
					function(k)
						Props.tile(k, 0, 0, 1)
					end,
				},
				{
					"pad tile",
					5,
					function(k)
						Props.tile(k, 0, 0, 2)
					end,
				},
				{
					"speaker tile",
					4,
					function(k)
						Props.tile(k, 0, 0, 3)
					end,
				},
				{
					"microphone lamp",
					9,
					function(k)
						Props.lamp(k, 0, 0, 1)
					end,
				},
				{
					"bench",
					10,
					function(k)
						Props.bench(k, 0, 0, 0)
					end,
				},
				{
					"drum pot",
					17,
					function(k)
						Props.pot(k, 0, 0, 0, 1, Props.colors.tomato)
					end,
				},
				{
					"record garden",
					9,
					function(k)
						Props.record(k, 0, 0, 20, Props.colors.amber)
					end,
				},
				{
					"hill",
					5,
					function(k)
						Props.hill(k, 0, 0, 60, 24)
					end,
				},
				{
					"plot board",
					3,
					function(k)
						Props.board(k, 0, 0, "FREE PLOT 4")
					end,
				},
				{
					"shaker tree",
					4,
					function(_, folder)
						Trees.shaker(at, 1, random, folder)
					end,
				},
				{
					"level tree",
					6,
					function(_, folder)
						Trees.level(at, 1, random, folder)
					end,
				},
				{
					"knob tree",
					8,
					function(_, folder)
						Trees.knob(at, 1, random, folder)
					end,
				},
			}
			for _, piece in kit do
				local parts = built(piece[3])
				T.eq(#parts, piece[2], piece[1])
				for _, p in parts do
					T.falsy(p.solid, piece[1] .. " is only for the eye")
					T.truthy(
						p.material == "SmoothPlastic" or p.material == "Neon",
						piece[1] .. ": " .. p.material
					)
				end
			end
		end)

		T.it("only uses the palette, and never the colour of a socket", function()
			local palette = {}
			for _, value in colors do
				palette[value] = true
			end
			for id, style in ports.styles do
				local c = style.color
				T.falsy(palette[string.format("#%02X%02X%02X", c[1], c[2], c[3])], id)
			end
			local parts = built(function(k, folder)
				local random = env.Random.new(4)
				Props.crossing(k, 0, 0, 9.7)
				Props.mark(k, 0, 0, 1)
				for kind = 1, Props.TILES do
					Props.tile(k, 0, 0, kind)
				end
				Props.lamp(k, 0, 0, 1)
				Props.stand(k, 0, 0)
				Props.bench(k, 0, 0, 0)
				Props.pot(k, 0, 0, 0, 1, Props.colors.teal)
				Props.faders(k, 0, 60, 0)
				Props.hedge(k, 0, 40, 0, 5, 1)
				Props.record(k, 0, 0, 20, Props.colors.teal)
				for _ = 1, 12 do
					Trees.any(roblox.Vector3.new(0, 0, 0), 1, random, folder)
				end
			end)
			for _, p in parts do
				T.truthy(palette[hexOf(p)], hexOf(p))
			end
		end)

		T.it("a crossing is one octave of a piano", function()
			local parts = built(function(k)
				Props.crossing(k, 0, 0, 9.7)
			end)
			local white, black = {}, {}
			for _, p in parts do
				if hexOf(p) == colors.chalk then
					table.insert(white, p.at[3])
					T.near(p.size[1], 9, 1e-6, "as long as in the design")
				elseif p.size[3] < 2 then
					table.insert(black, p.at[3])
				end
			end
			T.eq(#white, 8)
			T.eq(#black, 5)
			table.sort(white)
			table.sort(black)
			-- Two black keys, a gap, three black keys: each between two white ones.
			for i, after in { 1, 2, 4, 5, 6 } do
				T.near(black[i], (white[after] + white[after + 1]) / 2, 1e-3)
			end
		end)

		T.it("a level mark grows the way the traffic goes, and ends in amber", function()
			for _, way in { -1, 1 } do
				local parts = built(function(k)
					Props.mark(k, 0, 0, way)
				end)
				table.sort(parts, function(a, b)
					return -a.at[1] * way < -b.at[1] * way -- a kit's x runs against the world's
				end)
				for i = 2, 5 do
					T.truthy(parts[i].size[3] > parts[i - 1].size[3])
				end
				T.eq(hexOf(parts[5]), colors.amber)
				T.eq(hexOf(parts[4]), colors.chalk)
			end
		end)

		T.it("lamps are 11 studs high and light nothing but their head", function()
			local parts = built(function(k)
				Props.lamp(k, 0, 0, 1)
			end)
			T.truthy(highest(parts) > 10.4 and highest(parts) < 11.6, tostring(highest(parts)))
			local lit = 0
			for _, p in parts do
				if p.material == "Neon" then
					lit += 1
					T.eq(p.shape, "Ball")
					T.truthy(p.at[3] > 3, "over the lane")
				end
			end
			T.eq(lit, 1)
		end)

		T.it("a fence of faders makes a wave, three parts to a post", function()
			local parts = built(function(k)
				Props.faders(k, 0, 120, 0)
			end)
			T.eq(#parts, 1 + 3 * (120 / town.fader + 1))
			local low, high, seen = math.huge, 0, {}
			for _, p in parts do
				if p.size[1] > 1.2 and p.size[1] < 2 and p.size[2] > 0.3 then
					low, high = math.min(low, p.at[2]), math.max(high, p.at[2])
					seen[hexOf(p)] = true
				end
			end
			T.truthy(high - low > 0.7, "a wave can be seen")
			for _, name in { "tomato", "amber", "cream", "teal" } do
				T.truthy(seen[colors[name]], name)
			end
		end)

		T.it("the trees on a hill stand on its steps", function()
			local parts = built(function(k)
				Props.hill(k, 0, 0, 60, 25)
			end)
			for d = 0, 70, 1.7 do
				local expected = 0
				for _, p in parts do
					if d < p.size[2] / 2 then
						expected = math.max(expected, top(p))
					end
				end
				T.near(Props.hillHeight(d, 60, 25), expected, 1e-3, "at " .. d)
			end
			T.near(highest(parts), 25, 1e-3)
		end)
	end)

	T.describe("The lawns", function()
		T.it("are mown in two greens, stripe by stripe, without a gap or an overlap", function()
			local folder = roblox.Instance.new("Folder")
			Turf.lay(folder, -33, 40, 5, 25, 0.4)
			local parts = Offline.parts(folder)
			table.sort(parts, function(a, b)
				return a.at[1] < b.at[1]
			end)
			local x = -33
			for i, p in parts do
				T.near(p.at[1] - p.size[1] / 2, x, 1e-3)
				x += p.size[1]
				T.truthy(p.size[1] <= town.stripe + 1e-3)
				T.near(top(p), 0.4, 1e-4)
				T.near(p.size[3], 20, 1e-3)
				T.truthy(p.solid)
				T.eq(p.material, "SmoothPlastic")
				if i > 1 then
					T.truthy(hexOf(p) ~= hexOf(parts[i - 1]), "two greens in turn")
				end
			end
			T.near(x, 40, 1e-3)
		end)

		T.it("the stripes of two lawns side by side go on", function()
			local folder = roblox.Instance.new("Folder")
			Turf.lay(folder, 0, 10, 0, 5, 0)
			Turf.lay(folder, 10, 20, 0, 5, 0)
			local at = {}
			for _, p in Offline.parts(folder) do
				local i = math.floor(p.at[1] / town.stripe)
				at[i] = at[i] or hexOf(p)
				T.eq(at[i], hexOf(p))
			end
		end)
	end)

	T.describe("The town in the new style", function()
		local world = roblox.Instance.new("Folder")
		env.require("server/lib/Scenery").build(world)
		for index = 0, 5 do
			PlotBuilder.buildVacant(index, world)
		end
		local parts = Offline.parts(world)
		local street, sidewalk, park = plot.street.half, plot.street.sidewalk, plot.street.park
		local by = {}
		for _, p in parts do
			by[p.name] = by[p.name] or {}
			table.insert(by[p.name], p)
		end

		T.it("no texture of Roblox is left on the ground, the trees and the furniture", function()
			for _, p in parts do
				local ours = p.group == "Town"
					or p.group == "Horizon"
					or p.group == "Park"
					or string.find(p.group, "^Garden_")
					or string.find(p.group, "^Corner_")
					or string.find(p.group, "^Vacant_")
				if ours and not string.find(p.name, "^Station") then
					T.truthy(
						p.material == "SmoothPlastic" or p.material == "Neon",
						p.group .. " " .. p.name .. ": " .. p.material
					)
				end
			end
			T.eq(#env.terrain, 0, "no terrain")
		end)

		T.it("has a crossing over both lanes at every gate", function()
			T.eq(#by.Crossing, 6 * 14)
			for _, p in by.Crossing do
				T.truthy(math.abs(p.at[3]) + p.size[3] / 2 <= street - sidewalk + 1e-3)
				T.truthy(math.abs(p.at[3]) - p.size[3] / 2 >= park - 1e-3)
			end
		end)

		T.it("level marks lie between the crossings, tiles beside them", function()
			local function gateOf(x)
				local best = math.huge
				for col = 0, 2 do
					best =
						math.min(best, math.abs(x - PlotBuilder.plotFrame(col).Position.X - plot.size[1] / 2))
				end
				return best
			end
			T.eq(#by.LevelMark % 5, 0)
			for _, p in by.LevelMark do
				T.truthy(gateOf(p.at[1]) > 5, "a mark on a crossing")
			end
			for _, p in by.Tile do
				T.truthy(gateOf(p.at[1]) > 8, "a tile at a gate")
				local z, half = math.abs(p.at[3]), p.size[3] / 2
				T.truthy(z - half > street - sidewalk and z + half < street, "a tile lies on the sidewalk")
			end
		end)

		T.it("the kerb is amber where the crossings are and cream elsewhere", function()
			local amber = 0
			for _, p in by.Curb do
				if hexOf(p) == colors.amber then
					amber += 1
					T.truthy(p.size[1] < 12)
				else
					T.eq(hexOf(p), colors.cream)
				end
			end
			T.eq(amber, 12)
		end)

		T.it("every free plot has two gardens like a record and its board", function()
			for index = 0, 5 do
				local vacant = world:FindFirstChild("Vacant_" .. index)
				local labels = 0
				for _, p in Offline.parts(vacant) do
					if p.name == "RecordGarden" and p.size[2] < 9 and p.size[2] > 5 then
						labels += 1
					end
				end
				T.eq(labels, 2)
				local gui = vacant:FindFirstChild("Sign"):FindFirstChildOfClass("SurfaceGui")
				T.eq(gui:FindFirstChildOfClass("TextLabel").Text, "FREE PLOT " .. index + 1)
			end
		end)

		T.it("nothing grows out of a record garden", function()
			for index = 0, 5 do
				local vacant = world:FindFirstChild("Vacant_" .. index)
				local middles, trunks = {}, {}
				for _, p in Offline.parts(vacant) do
					if p.name == "RecordGarden" and p.size[2] > 30 then
						table.insert(middles, p)
					elseif p.name == "Trunk" then
						table.insert(trunks, p)
					end
				end
				T.truthy(#middles >= 2)
				for _, m in middles do
					for _, t in trunks do
						local d = math.sqrt((m.at[1] - t.at[1]) ^ 2 + (m.at[3] - t.at[3]) ^ 2)
						T.truthy(d > m.size[2] / 2, "plot " .. index)
					end
				end
			end
		end)
	end)

	T.describe("The edge of the plot in front of a player", function()
		local PlotEdge = env.require("client/world/PlotEdge")

		T.it("is a level meter: five cream, two amber, one tomato, over and over", function()
			local want = { "cream", "cream", "cream", "cream", "cream", "amber", "amber", "tomato" }
			for i = 1, 16 do
				T.eq(PlotEdge.colorOf(i), colors[want[(i - 1) % 8 + 1]])
			end
		end)

		T.it("lights up from cream to red and starts again", function()
			local before = 0
			local reached = false
			for t = 0, PlotEdge.SECONDS - 0.01, 0.02 do
				local lit = 0
				for i = 1, 8 do
					if PlotEdge.lit(i, t) then
						lit += 1
						T.truthy(i == 1 or PlotEdge.lit(i - 1, t), "one after the other")
					end
				end
				T.truthy(lit >= before)
				before = lit
				reached = reached or lit == 8
			end
			T.truthy(reached)
			T.eq(PlotEdge.lit(8, PlotEdge.SECONDS + 0.01), false)
		end)

		T.it("goes all the way round in pieces of 7.5 studs", function()
			local list = PlotEdge.pieces(400, 176)
			local sides = { 0, 0 }
			for _, p in list do
				T.truthy(math.abs(p.x) <= 200.5 and math.abs(p.z) <= 88.5)
				T.truthy(p.long <= town.edge.long + 0.6)
				sides[if p.along then 1 else 2] += 1
			end
			T.near(sides[1] / 2, 400 / town.edge.long, 1)
			T.near(sides[2] / 2, 176 / town.edge.long, 1)
		end)
	end)
end
