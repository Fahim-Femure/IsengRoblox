-- The openings of the Encore cases in 3D (D67): the scenes that came out of Blender, how they are read (cases/Reel), the
-- set they are played on (world/CaseSet), and the player, who borrows the camera and the light of the place. How it
-- looks in Roblox can only be seen in Studio; pictures without it: tools/openings.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Cases = require("../src/shared/cases/Cases")
local Offline = require("./lib/Offline")
local cases = require("../src/shared/config/cases")

local Vector3, CFrame, Color3 = roblox.Vector3, roblox.CFrame, roblox.Color3
local FOLDER = "src/shared/cases/scenes/"
local DECIDES = 149 -- the first frame an ending has for itself (timeline.SPLIT)

local plain = Offline.new()
local config = plain.require("shared/config/caseScenes")
local Reel = plain.require("shared/cases/Reel")

local function files(case, itemId)
	return plain.require("shared/cases/scenes/stage"),
		plain.require("shared/cases/scenes/case_" .. case.art),
		plain.require("shared/cases/scenes/" .. itemId)
end

local scenes = {}
local function sceneOf(case, itemId)
	scenes[itemId] = scenes[itemId] or Reel.read(files(case, itemId))
	return scenes[itemId]
end

local function each(call)
	for _, case in cases.cases do
		for _, itemId in { case.legend, case.mythic } do
			call(case, itemId)
		end
	end
end

local function finite(n)
	return n == n and math.abs(n) < 1e6
end

local function isPlace(cf)
	for _, n in { cf:GetComponents() } do
		if not finite(n) then
			return false
		end
	end
	return true
end

-- Numbers as to_luau.py writes them, for small scenes made up here.
local DIGITS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local function pack(n, width)
	local out = ""
	for _ = 1, width do
		out = string.sub(DIGITS, n % 64 + 1, n % 64 + 1) .. out
		n //= 64
	end
	return out
end
local function share(x, width)
	return pack(math.floor(x * (64 ^ width - 1) + 0.5), width)
end
local function place(x, y, z)
	return share((x + 64) / 128, 3) .. share((y + 64) / 128, 3) .. share((z + 64) / 128, 3)
end
local STILL = "3W0W0W0" -- turned not at all
local function look(x, y, z, view, focus)
	return place(x, y, z) .. STILL .. share(view / 120, 2) .. share((focus or 0) / 64, 2)
end

-- A stage, a case and an ending with almost nothing in them. `cut`: where the camera of the ending jumps.
local function small(more)
	local first, second = {}, {}
	for i = 0, 9 do
		table.insert(first, look(0, 5, 10 - i * 0.1, 40))
		table.insert(second, look(if i < 5 then 1 else 30, 5, 9, 50, if i < 5 then 0 else 12))
	end
	local stage = {
		nodes = "-",
		clear = "00",
		parts = "- 1 B1 2 1 2 0 0.5 0 0 0 0\nS1 1 B1 1 1 1 0 0 0 0 0 0",
		glows = "",
		lamps = "S 40 30 1",
		moves = "S1 0,1,0 " .. STILL .. " 1",
		colours = "S1 00s808080",
	}
	local case = {
		nodes = "-\nC1",
		clear = "00 50",
		parts = "C1 1 B1 1 1 1 0 1 0 0 0 0\nC2 2 B2 1 2 1 1 0 0 0 0 0;S1 1 1 1 0 3 0 0 0 0",
		glows = "C1 1 ball 2 2 0 1 0 0 1 0",
		lamps = "",
		moves = "C1 * "
			.. STILL
			.. " *2 "
			.. pack(0, 2)
			.. place(0, 0, 0)
			.. share(1, 2)
			.. pack(8, 2)
			.. place(4, 0, 0)
			.. share(0.5, 2)
			.. "\nC2 0,1,0 "
			.. STILL
			.. " 1",
		colours = "C1 "
			.. pack(0, 2)
			.. "sFF0000"
			.. pack(4, 2)
			.. "s0000FF"
			.. pack(5, 2)
			.. "nFFFFFF\nC2 00m00FF00",
		timesS = "-",
		timesC = "- 2:6",
		shines = "C1 FFAA00 2 " .. pack(0, 2) .. share(0, 2) .. pack(4, 2) .. share(1, 2),
		beams = "S1 FFFFFF 3 " .. pack(0, 2) .. share(1, 2) .. "|0,9,0 " .. STILL .. " 1",
		from = 0,
		to = 10,
		cuts = "0",
		camera = table.concat(first),
		flash = "",
		events = "sparks|3|4|0 1 0 40|4 8 6 9 0.02 0.05 0.09 -13 1.4|0|nFFCC66|0 1 0||",
	}
	local ending = {
		nodes = "-",
		clear = "00",
		parts = "P1 1 B1 1 1 1 0 0 0 0 0 0",
		glows = "",
		lamps = "",
		moves = "C1 2,0,0 " .. STILL .. " 2\nP1 0,3,0 " .. STILL .. " 1",
		colours = "P1 " .. pack(12, 2) .. "n00FFFF",
		timesS = "-",
		timesC = "10:15 ",
		timesP = "15:20",
		shines = "",
		beams = "",
		from = 10,
		to = 20,
		cuts = "10 15",
		camera = table.concat(second),
		flash = string.rep(share(0.5, 2), 10),
		events = "",
		marks = { open = 12, hero = 15 },
		hits = "2:0.5 3:0.2 4:0.2 12:0.05 13:0.01",
	}
	for name, value in more or {} do
		ending[name] = value
	end
	return stage, case, ending
end

return function(T)
	T.describe("The scenes out of Blender", function()
		T.it("are there for the stage, every case and every instrument, and for nothing else", function()
			local wanted, found = { ["stage.luau"] = true }, 0
			each(function(case, itemId)
				wanted["case_" .. case.art .. ".luau"], wanted[itemId .. ".luau"] = true, true
			end)
			for _, name in fs.readDir(FOLDER) do
				T.truthy(wanted[name], name .. " belongs to nothing")
				found += 1
			end
			T.eq(found, 19)
		end)

		T.it("are small enough for a script in Roblox: 200,000 characters", function()
			for _, name in fs.readDir(FOLDER) do
				local size = #fs.readFile(FOLDER .. name)
				T.truthy(size < 195000, name .. ": " .. size)
			end
		end)

		T.it("last as long as the rating says, without a gap between the case and the ending", function()
			each(function(case, itemId)
				local _, first, second = files(case, itemId)
				T.eq(first.from, 0, itemId)
				T.eq(first.to, DECIDES, itemId)
				T.eq(second.from, DECIDES, itemId)
				local scene = sceneOf(case, itemId)
				T.eq(scene.last + 1, if itemId == case.mythic then 405 else 390, itemId)
				T.eq(#scene.cameras, scene.last + 1, itemId)
				T.eq(#scene.flash, scene.last + 1, itemId)
			end)
		end)

		T.it("have a camera in every frame that stands inside the walls and sees something", function()
			each(function(case, itemId)
				local scene = sceneOf(case, itemId)
				for i, cf in scene.cameras do
					local p, where = cf.Position, itemId .. " at " .. i - 1
					T.truthy(isPlace(cf), where)
					T.truthy(math.abs(p.X) < 55 and math.abs(p.Z) < 38 and p.Y > -4 and p.Y < 48, where)
					T.truthy(cf.UpVector.Y > 0.3, where .. " stands on its head")
					T.truthy(scene.views[i] > 12 and scene.views[i] < 80, where .. ": " .. scene.views[i])
				end
			end)
		end)

		T.it("hang everything on something that is there, and tell time forwards", function()
			each(function(case, itemId)
				local scene = sceneOf(case, itemId)
				for i, node in scene.nodes do
					T.truthy(node.up < i, itemId .. ": node " .. i .. " hangs on a later one")
					for k, t in node.times do
						T.truthy(k == 1 or t >= node.times[k - 1], itemId .. ": node " .. i .. " goes back")
						T.truthy(isPlace(node.places[k]), itemId .. ": node " .. i)
						T.truthy(node.sizes[k].Magnitude < 90, itemId .. ": node " .. i)
					end
				end
				for _, list in { scene.groups, scene.glows, scene.vines, scene.cloths } do
					for _, one in list do
						T.truthy(one.node >= 0 and one.node <= #scene.nodes, itemId)
						-- some parts of a case are only seen with one of its two instruments
						local seen = one.node == 0 or #one.times == 0 or #scene.nodes[one.node].times > 0
						T.truthy(seen, itemId .. ": nowhere")
					end
				end
				for _, group in scene.groups do
					for _, shape in group.shapes do
						T.truthy(scene.paints[shape.paint], itemId .. ": a part without a colour")
						local told = #group.times == 0 or #scene.paints[shape.paint].times > 0
						T.truthy(told, itemId .. ": a colour never told")
					end
				end
			end)
		end)

		T.it("say nothing in the file of a case about what is in it", function()
			for _, case in cases.cases do
				local text = string.lower(fs.readFile(FOLDER .. "case_" .. case.art .. ".luau"))
				for _, item in cases.items do
					T.falsy(string.find(text, item.id, 1, true), case.art .. " names " .. item.id)
				end
			end
		end)
	end)

	T.describe("Reading a scene", function()
		local scene = Reel.read(small())

		T.it("puts the three files together", function()
			T.eq(#scene.nodes, 4)
			T.eq(scene.nodes[1].up, 0)
			T.eq(scene.nodes[3].up, 2, "the second node of the case hangs on its first")
			T.eq(#scene.groups, 5)
			T.eq(scene.groups[5].node, 4, "of the ending")
			T.eq(scene.last, 19)
			T.eq(table.concat(scene.cuts, " "), "0 10 15")
			T.eq(scene.own, 3, "colours before those of the ending")
		end)

		T.it("lays a floor flat that is turned half around", function()
			-- the fourth number of a turn cannot be worked out from three rounded ones when it is small
			local floor = Reel.shapes("B1 120 90 0.2 0 -5 -14 0 0.707 0.707 0", 0)[1]
			local up = floor.cf:VectorToWorldSpace(Vector3.new(0, 0, 1))
			T.near(up.Y, 1, 1e-5)
			T.near(up.X, 0, 1e-4)
			local short = Reel.shapes("B1 1 1 1 0 0 0 0 0.5 0", 0)[1] -- without it: 60 degrees
			T.near(short.cf:VectorToWorldSpace(Vector3.new(0, 0, 1)).Z, 0.5, 1e-3)
		end)

		T.it("has the people stand on a level floor", function()
			local level
			for _, group in sceneOf(cases.cases[1], cases.cases[1].legend).groups do
				for _, shape in group.shapes do
					if shape.size.X > 60 and shape.size.Y > 60 then
						level = shape.cf:VectorToWorldSpace(Vector3.new(0, 0, 1)).Y
					end
				end
			end
			T.near(level or 0, 1, 1e-5)
		end)

		T.it("moves things in straight lines between two keys", function()
			local node = scene.nodes[2]
			local cf, size = Reel.at(node, Reel.key(node.times, 4, 1), 4)
			T.near(cf.X, 2, 0.01)
			T.near(size.X, 1.5, 0.01)
			cf, size = Reel.at(node, Reel.key(node.times, 9, 1), 9)
			T.near(cf.X, 4, 0.01)
			T.near(size.X, 1, 0.01)
		end)

		T.it("lets a thing stay where the case left it until the ending says otherwise", function()
			local node = scene.nodes[2]
			T.near((Reel.at(node, Reel.key(node.times, 9, 1), 9)).X, 4, 0.01, "in the last frame of the case")
			local t = Reel.moment(scene, 9.9)
			T.near((Reel.at(node, Reel.key(node.times, t, 1), t)).X, 4, 0.01, "and right up to the cut")
			T.near((Reel.at(node, Reel.key(node.times, 10, 1), 10)).X, 2, 0.01)
			T.near((Reel.at(node, Reel.key(node.times, 19, 1), 19)).X, 2, 0.01)
		end)

		T.it("finds a key also when time goes back", function()
			local times = { 0, 5, 9, 14 }
			T.eq(Reel.key(times, 13, 1), 3)
			T.eq(Reel.key(times, 6, 3), 2)
			T.eq(Reel.key(times, 40, 2), 4)
			T.eq(Reel.key(times, -3, 4), 1)
		end)

		T.it("mixes colours, but not two kinds of material", function()
			local paint = scene.paints[2]
			local kind, color = Reel.paint(paint, 1, 2)
			T.eq(kind, "s")
			T.near(color.R, 0.5, 0.02)
			T.near(color.B, 0.5, 0.02)
			kind, color = Reel.paint(paint, 2, 4.9)
			T.eq(kind, "s")
			T.near(color.R, 0, 0.02, "still blue, not on its way to white")
			T.eq((Reel.paint(paint, 3, 5)), "n")
		end)

		T.it("knows when something is there", function()
			local times = scene.groups[4].times
			T.eq(Reel.isThere(times, 1.99), false)
			T.eq(Reel.isThere(times, 2), true)
			T.eq(Reel.isThere(times, 5.99), true)
			T.eq(Reel.isThere(times, 6), false)
			local own = scene.groups[3].times
			T.eq(Reel.isThere(own, 14), true, "the case stays into the ending")
			T.eq(Reel.isThere(own, 15), false, "and goes when the ending says so")
		end)

		T.it("shines as strongly as it says, and not at all before that", function()
			local shine = scene.glows[1].shine
			T.near((Reel.shine(shine, 1, 2)), 1, 0.02)
			T.near((Reel.shine(shine, 2, 9)), 2, 0.02)
			T.eq((Reel.shine({ times = { 5 }, powers = { 1 }, colors = { Color3.new() } }, 1, 4)), 0)
		end)

		T.it("draws nothing between two frames when the camera jumps after the first", function()
			T.near(Reel.moment(scene, 8.5), 8.5, 1e-6)
			T.eq(Reel.moment(scene, 9.5), 9)
			T.eq(Reel.moment(scene, 14.9), 14)
			T.eq(Reel.moment(scene, 15), 15)
			T.eq(Reel.moment(scene, 400), 19, "the last picture stays")
			local cf = Reel.camera(scene, 14.9, 16 / 9)
			T.near(cf.X, 1, 0.01, "still in the old place")
			T.near((Reel.camera(scene, 15, 16 / 9)).X, 30, 0.01)
		end)

		T.it(
			"sees as much to the sides on a narrow screen, and as much above and below on a wide one",
			function()
				local _, film = Reel.camera(scene, 3, 16 / 9)
				local _, wide = Reel.camera(scene, 3, 21 / 9)
				local _, narrow = Reel.camera(scene, 3, 4 / 3)
				T.near(film, 40, 0.05)
				T.near(wide, 40, 0.05)
				T.near(math.tan(math.rad(narrow / 2)) * 4 / 3, math.tan(math.rad(film / 2)) * 16 / 9, 0.01)
				local _, _, focus = Reel.camera(scene, 16, 16 / 9)
				T.near(focus, 12, 0.05)
			end
		)
	end)

	-- What stands on a set, as text: without the walls, and without what waits elsewhere.
	local function standing(folder)
		local list = {}
		for _, p in Offline.parts(folder) do
			if p.at[2] < config.origin.Y + 100 and p.clear < 0.99 and p.name ~= "Wall" then
				table.insert(
					list,
					string.format(
						"%s %s %.1f %.1f %.1f  %.1f %.1f %.1f  %.2f %.2f %.2f %s",
						p.shape,
						p.material,
						p.size[1],
						p.size[2],
						p.size[3],
						p.at[1],
						p.at[2],
						p.at[3],
						p.color[1],
						p.color[2],
						p.color[3],
						if p.clear > 0.5 then "clear" else ""
					)
				)
			end
		end
		table.sort(list)
		return list
	end

	local function newSet(scene)
		local parent = roblox.Instance.new("Folder")
		local CaseSet = plain.require("client/world/CaseSet")
		return CaseSet.new(scene, config.origin, parent), parent
	end

	T.describe("The set", function()
		T.it("shows the same for both instruments of a case until the lock has decided", function()
			for _, case in cases.cases do
				local shown = {}
				for _, itemId in { case.legend, case.mythic } do
					local scene = sceneOf(case, itemId)
					local set = newSet(scene)
					local all = {}
					for _, t in { 0, 33.4, 70, 117.7, 148 } do
						set.update(t, scene.cameras[math.floor(t) + 1])
						table.insert(all, table.concat(standing(set.folder), "\n"))
						for _, lamp in set.lamps do
							table.insert(all, string.format("%.2f", lamp.power))
						end
						for _, glow in set.glows do
							if glow.power > 0 then
								table.insert(all, string.format("%s %.2f", glow.kind, glow.power))
							end
						end
					end
					table.insert(shown, table.concat(all, "\n"))
					set.remove()
				end
				T.truthy(#shown[1] > 20000, case.art .. ": there is something to see")
				-- lamps that belong to one ending are dark until then: they only add zeros
				local function bare(text)
					return (string.gsub(text, "\n0%.00", ""))
				end
				T.truthy(bare(shown[1]) == bare(shown[2]), case.art .. " gives away what is in it")
			end
		end)

		T.it("keeps everything inside the walls, and nothing without a place", function()
			each(function(case, itemId)
				local scene = sceneOf(case, itemId)
				local set = newSet(scene)
				local m = scene.marks
				for _, t in { m.open + 5, m.hero + 30.5, m.drop + 12, scene.last, scene.last + 500 } do
					set.update(t, Reel.camera(scene, t, 16 / 9))
					local seen = 0
					for _, p in Offline.parts(set.folder) do
						for _, n in p.at do
							T.truthy(finite(n), itemId .. ": a part without a place at " .. t)
						end
						local y = p.at[2] - config.origin.Y
						if y < 100 and p.name ~= "Wall" and p.name ~= "Lamp" then
							seen += 1
							local far = math.max(
								math.abs(p.at[1]) / 62,
								math.abs(p.at[3]) / 52,
								math.abs(y - 20) / 60
							)
							T.truthy(far < 1, itemId .. ": " .. p.name .. " is outside at " .. t)
						end
					end
					T.truthy(seen > 300, itemId .. ": there is something to see at " .. t)
					T.truthy(seen < 2200, itemId .. ": " .. seen .. " parts at once are too many")
				end
				T.truthy(set.parts < 3400, itemId .. ": " .. set.parts .. " parts")
				set.remove()
				T.eq(set.folder.Parent, nil)
			end)
		end)

		-- The sky of the place is bright. Walls and floor alone have to hide it, whatever else stands in the way.
		T.it("leaves no way out to the sky, on a tablet and on a very wide screen", function()
			local function through(box, from, along)
				local o, d = box.CFrame:PointToObjectSpace(from), box.CFrame:VectorToObjectSpace(along)
				local near, far = 0, math.huge
				for _, axis in { "X", "Y", "Z" } do
					local half = box.Size[axis] / 2
					local a, b = (-half - o[axis]) / d[axis], (half - o[axis]) / d[axis]
					near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
				end
				return near <= far
			end
			each(function(case, itemId)
				local scene = sceneOf(case, itemId)
				local set = newSet(scene)
				set.update(0, scene.cameras[1])
				local boxes = {}
				for _, p in set.folder:GetDescendants() do
					if p:IsA("BasePart") and (p.Name == "Wall" or p.Size.X > 60 and p.Size.Y > 60) then
						table.insert(boxes, p)
					end
				end
				T.truthy(#boxes > #config.walls, itemId .. ": there is a floor")
				for t = 0, scene.last, 6 do
					for _, shape in { 4 / 3, 2.4 } do
						local eye, view = Reel.camera(scene, t, shape)
						local up = math.tan(math.rad(view) / 2)
						for i = -1, 1, 0.5 do
							for j = -1, 1, 0.5 do
								local along = eye:VectorToWorldSpace(Vector3.new(i * up * shape, j * up, -1))
								local closed = false
								for _, box in boxes do
									closed = closed
										or box.Transparency == 0
											and through(box, eye.Position + config.origin, along)
								end
								T.truthy(closed, itemId .. ": a gap at " .. t .. ", " .. i .. " " .. j)
							end
						end
					end
				end
				set.remove()
			end)
		end)

		local function mini(more)
			local scene = Reel.read(small(more))
			local set, parent = newSet(scene)
			return scene, set, parent
		end

		local function named(set, size)
			for _, p in Offline.parts(set.folder) do
				local s = p.size
				if
					p.at[2] < 5000
					and p.name ~= "Wall"
					and math.abs(s[1] * s[2] * s[3] - size) < 0.03 * size
				then
					return p
				end
			end
			return nil
		end

		T.it("carries what hangs on something, and makes it as large as that is", function()
			local scene, set = mini()
			set.update(4, scene.cameras[5])
			-- halfway: node C1 is at x = 2 and one and a half times as large; C2 hangs on it, one stud up
			local high = named(set, 2 * 1.5 ^ 3)
			T.truthy(high, "the tall one")
			T.near(high.at[1], 2 + 1.5 * 1, 0.05)
			T.near(high.at[2], config.origin.Y + 1.5, 0.05)
			T.near(high.size[2], 3, 0.05)
			set.remove()
		end)

		T.it("puts away what is not there any more, and brings it when it is time", function()
			local scene, set = mini()
			set.update(1, scene.cameras[2])
			T.falsy(named(set, 2 * (2 - 1 / 8) ^ 3), "too early")
			set.update(3, scene.cameras[4])
			T.truthy(named(set, 2 * (2 - 3 / 8) ^ 3))
			set.update(7, scene.cameras[8])
			T.falsy(named(set, 2 * (2 - 7 / 8) ^ 3), "gone")
			set.remove()
		end)

		T.it("is the same after a jump to the end as after all of it", function()
			local case = cases.cases[4] -- the sax: ribbons that grow, notes, a sun
			for _, itemId in { case.legend, case.mythic } do
				local scene = sceneOf(case, itemId)
				local a, b = newSet(scene), newSet(scene)
				for t = 0, scene.last, 6.5 do
					a.update(t, Reel.camera(scene, t, 16 / 9))
				end
				b.update(20, Reel.camera(scene, 20, 16 / 9))
				for _, t in { scene.last, scene.last + 60, scene.last + 90 } do
					for _, set in { a, b } do
						set.update(t, Reel.camera(scene, t, 16 / 9))
					end
				end
				-- what is made for the scene is made in the same order in both; sparks and auras come after it
				local first, second = Offline.parts(a.folder), Offline.parts(b.folder)
				for i = 1, a.parts do
					local p, q = first[i], second[i]
					if p.at[2] > config.origin.Y + 1000 and q.at[2] > config.origin.Y + 1000 then
						continue -- put away in both: nobody sees what it looks like
					end
					for _, key in { "at", "size", "color" } do
						for k, n in p[key] do
							local where = string.format("%s: %s %d of part %d", itemId, key, k, i)
							T.near(q[key][k], n, if key == "color" then 0.02 else 0.03, where)
						end
					end
					T.eq(q.material, p.material, itemId)
				end
				a.remove()
				b.remove()
			end
		end)

		T.it("lets sparks fly up, fall and be gone", function()
			local scene, set = mini()
			local most, sank = 0, false
			local before = #Offline.parts(set.folder)
			for t = 2, 16, 0.5 do
				set.update(t, scene.cameras[math.floor(t) + 1])
				most = math.max(most, #Offline.parts(set.folder) - before)
				for _, p in Offline.parts(set.folder) do
					sank = sank or p.at[2] < config.origin.Y - 6
				end
			end
			T.eq(most, 4)
			T.eq(sank, false)
			T.eq(#Offline.parts(set.folder), before, "nothing is left of them")
			set.remove()
		end)

		T.it("lights its lamps as config says, and turns them off when they are dark", function()
			local scene, set =
				mini({ beams = "S1 FFFFFF 3 " .. pack(10, 2) .. share(0, 2) .. "|0,9,0 " .. STILL .. " 1" })
			set.update(2, scene.cameras[3])
			local light = set.lamps[1].light
			T.eq(light.Enabled, true)
			T.near(light.Brightness, 3 * config.lamp, 0.05)
			T.eq(light.Shadows, true)
			T.near(set.lamps[1].part.CFrame.Y, config.origin.Y + 9, 0.02)
			set.update(12, scene.cameras[13])
			T.eq(light.Enabled, false)
			set.remove()
		end)
	end)

	-- A client with a real PlayerGui and a real camera and light, and a clock that only `wait` moves.
	local function client(more, setup)
		local gui = roblox.Instance.new("Folder")
		local calm, chat = false, true
		local listening, steps, sounds = {}, {}, {}
		local windowGone = nil
		local camera = roblox.Instance.new("Camera")
		camera.CameraType = roblox.Enum.CameraType.Custom
		camera.FieldOfView = 70
		camera.CFrame = CFrame.new(3, 4, 5)
		camera.ViewportSize = roblox.Vector2.new(1280, 720)
		local Lighting = roblox.Instance.new("Lighting")
		Lighting.Brightness, Lighting.ExposureCompensation = 2.6, 0.1
		Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("#8A868F"), Color3.fromHex("#8C8A96")
		Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.6, 0.5
		local air, bloom = roblox.Instance.new("Atmosphere"), roblox.Instance.new("BloomEffect")
		air.Density, air.Haze, air.Glare = 0.3, 1.2, 0.1
		bloom.Enabled = true
		air.Parent, bloom.Parent = Lighting, Lighting
		local world = roblox.Instance.new("Folder")
		local env
		local at = 1000
		local services = {
			Players = {
				LocalPlayer = {
					UserId = 7,
					WaitForChild = function()
						return gui
					end,
				},
			},
			Lighting = Lighting,
			MarketplaceService = {
				PromptProductPurchaseFinished = {
					Connect = function(_, callback)
						windowGone = callback
					end,
				},
			},
			StarterGui = {
				GetCoreGuiEnabled = function()
					return chat
				end,
				SetCoreGuiEnabled = function(_, _, on)
					chat = on
				end,
			},
			RunService = setmetatable({
				BindToRenderStep = function(_, name, _, callback)
					steps[name] = callback
				end,
				UnbindFromRenderStep = function(_, name)
					steps[name] = nil
				end,
			}, {
				__index = function()
					return {
						Connect = function()
							return { Disconnect = function() end }
						end,
					}
				end,
			}),
			GuiService = setmetatable({}, {
				__index = function(_, key)
					return if key == "ReducedMotionEnabled" then calm else nil
				end,
			}),
			TextService = {
				GetTextSize = function(_, text, size)
					return roblox.Vector2.new(#text * size * 0.4, size)
				end,
			},
			TweenService = {
				Create = function(_, target, _, goal)
					return {
						Play = function()
							for key, value in goal do
								target[key] = value
							end
						end,
					}
				end,
			},
		}
		local stage, case, ending = small()
		local fakes = {
			stage = stage,
			case_guitar = case,
			forgefire = ending,
			stormsplit = ending,
			CaseSound = {
				load = function() end,
				new = function()
					local s = { times = {}, stopped = false, removed = false }
					s.update = function(t)
						table.insert(s.times, t)
					end
					s.stop = function()
						s.stopped = true
					end
					s.remove = function()
						s.removed = true
					end
					table.insert(sounds, s)
					return s
				end,
			},
		}
		for name, fake in more or {} do
			fakes[name] = fake
		end
		env = Offline.new(fakes, services, function(name)
			return {
				FireServer = function() end,
				OnClientEvent = {
					Connect = function(_, callback)
						listening[name] = callback
					end,
				},
			}
		end)
		-- What the stand-in for Workspace does not have.
		local Workspace = setmetatable({ CurrentCamera = camera }, {
			__index = function(_, key)
				if key == "BulkMoveTo" then
					return function(_, parts, goals)
						for i, part in parts do
							part.CFrame = goals[i]
						end
					end
				end
				return nil
			end,
		})
		env.services.Workspace = Workspace
		env.clock = function()
			return at
		end
		local later = {}
		env.task.spawn = function(callback, ...)
			local thread = coroutine.create(callback)
			local ok, err = coroutine.resume(thread, ...)
			assert(ok, err)
			if coroutine.status(thread) == "suspended" then
				table.insert(later, thread)
			end
		end
		-- One picture: the step of the scene, and whoever waits in the background.
		local function pass(seconds)
			at += seconds
			for _, step in steps do
				step()
			end
			local waiting = later
			later = {}
			for _, thread in waiting do
				local ok, err = coroutine.resume(thread)
				assert(ok, err)
				if coroutine.status(thread) == "suspended" then
					table.insert(later, thread)
				end
			end
		end
		env.task.wait = function(seconds)
			if coroutine.isyieldable() then
				coroutine.yield(seconds)
			end
		end
		-- The set is made of parts here as well, but nobody can parent it to the stand-in for Workspace.
		local CaseSet = env.require("client/world/CaseSet")
		local real, sets = CaseSet.new, {}
		CaseSet.new = function(scene, origin, _, breathe)
			local set = real(scene, origin, world, breathe)
			table.insert(sets, set)
			return set
		end
		if setup then
			setup(env, CaseSet)
		end
		local hud, cursor = roblox.Instance.new("ScreenGui"), roblox.Instance.new("ScreenGui")
		hud.Name, hud.DisplayOrder, hud.Enabled = "HUD", 0, true
		cursor.Name, cursor.DisplayOrder, cursor.Enabled = "CursorMode", 20, true
		hud.Parent, cursor.Parent = gui, gui
		return {
			env = env,
			gui = gui,
			hud = hud,
			cursor = cursor,
			camera = camera,
			light = Lighting,
			air = air,
			bloom = bloom,
			world = world,
			sets = sets,
			sounds = sounds,
			steps = steps,
			listening = listening,
			pass = pass,
			chat = function()
				return chat
			end,
			setCalm = function(on)
				calm = on
			end,
			closeWindow = function(userId)
				windowGone(userId, 5, true)
			end,
			now = function()
				return at
			end,
		}
	end

	local function find(root, name)
		return root:FindFirstChild(name, true)
	end

	-- Everything a scene borrows, as text.
	local function borrowed(c)
		local l = c.light
		return table.concat({
			c.camera.CameraType.Name,
			string.format("%.2f", c.camera.FieldOfView),
			tostring(l.Ambient),
			tostring(l.OutdoorAmbient),
			string.format("%.2f %.2f", l.Brightness, l.ExposureCompensation),
			string.format("%.2f %.2f", l.EnvironmentDiffuseScale, l.EnvironmentSpecularScale),
			string.format("%.2f %.2f %.2f", c.air.Density, c.air.Haze, c.air.Glare),
			tostring(c.bloom.Enabled),
			tostring(c.hud.Enabled),
			tostring(c.cursor.Enabled),
			tostring(c.chat()),
			#c.camera:GetChildren() .. " effects",
		}, " | ")
	end

	-- Plays a scene to its end. `during`: called before every step, with what was seen so far.
	local function play(c, itemId, during, skipAt)
		local CaseScene = c.env.require("client/world/CaseScene")
		local seen = { starts = 0, words = 0, steps = 0 }
		seen.ending = CaseScene.play(itemId, {
			wait = function(seconds)
				seen.steps += 1
				assert(seen.steps < 4000, "it never ends")
				c.pass(seconds)
				if during then
					during(seen)
				end
			end,
			skipped = function()
				return skipAt ~= nil and seen.started ~= nil and c.now() - seen.started >= skipAt
			end,
			onStart = function()
				seen.starts += 1
				seen.started = c.now()
			end,
			onName = function()
				seen.words += 1
				seen.named = c.now()
			end,
		})
		return seen, CaseScene
	end

	T.describe("The player of the scenes", function()
		T.it("plays a scene to its end and says when it starts and when it is time for the words", function()
			local c = client()
			local seen = play(c, "forgefire")
			T.eq(table.concat(c.env.warnings, "; "), "")
			T.eq(seen.ending, "ended")
			T.eq(seen.starts, 1)
			T.eq(seen.words, 1)
			T.truthy(seen.named >= seen.started)
			T.eq(find(c.gui, "CaseScene").Black.Visible, false, "nothing is in front of it")
		end)

		T.it("says the words before the end of a long scene, not at its end", function()
			local case = cases.cases[1]
			local c = client({
				stage = plain.require("shared/cases/scenes/stage"),
				case_guitar = plain.require("shared/cases/scenes/case_guitar"),
				forgefire = plain.require("shared/cases/scenes/forgefire"),
				CaseSet = {
					new = function()
						return { update = function() end, remove = function() end }
					end,
				},
			})
			local seen = play(c, case.legend)
			T.eq(seen.ending, "ended")
			T.near(seen.named - seen.started, 13 - config.words, 0.2)
		end)

		T.it("takes the camera, the light and the screens, but not the cursor", function()
			local c = client()
			play(c, "forgefire")
			T.eq(c.camera.CameraType.Name, "Scriptable")
			T.truthy(c.camera.CFrame.Y > 2900, "it looks at the set")
			T.eq(c.light.Brightness, 0)
			T.eq(c.bloom.Enabled, false)
			T.eq(c.air.Density, 0)
			T.eq(c.hud.Enabled, false)
			T.eq(c.cursor.Enabled, true)
			T.eq(c.chat(), false)
			T.eq(#c.world:GetChildren(), 1, "one set")
		end)

		T.it("gives everything back exactly as it was", function()
			local c = client()
			local before = borrowed(c)
			local _, CaseScene = play(c, "forgefire")
			T.truthy(borrowed(c) ~= before)
			CaseScene.rest()
			for _ = 1, 20 do
				c.pass(0.05)
			end
			T.eq(borrowed(c), before)
			T.eq(#c.world:GetChildren(), 0, "the set is gone")
			T.eq(next(c.steps), nil, "nothing runs any more")
			T.eq(c.sounds[1].removed, true)
			T.eq(CaseScene.isOn(), false)
			T.eq(find(c.gui, "CaseScene").Black.Visible, false)
		end)

		-- The close-up of a studio is open when the case arrives.
		local function closeUp(c)
			local WireCamera = c.env.require("client/world/WireCamera")
			local floor = roblox.Instance.new("Part")
			floor.Parent = roblox.Instance.new("Folder")
			WireCamera.open(floor, function()
				return { roblox.Vector3.new() }
			end, function()
				return { left = 0, top = 0, right = 800, bottom = 400 }
			end)
			return WireCamera
		end

		T.it("is seen from the close-up of a studio too, which goes on afterwards", function()
			local c = client()
			local WireCamera = closeUp(c)
			local _, CaseScene = play(c, "forgefire", function(seen)
				if seen.started then
					WireCamera.update(0.05) -- runs after the scene has set the camera
					T.truthy(c.camera.CFrame.Y > 2900, "it looks at the set")
				end
			end)
			CaseScene.rest()
			for _ = 1, 20 do
				c.pass(0.05)
			end
			T.eq(c.camera.CameraType.Name, "Scriptable", "the close-up has it again")
			T.eq(c.env.require("client/world/Modes").scene, false)
		end)

		T.it("does not leave the camera stuck when the close-up was closed meanwhile", function()
			local c = client()
			local WireCamera = closeUp(c)
			local _, CaseScene = play(c, "forgefire")
			WireCamera.close()
			CaseScene.rest()
			for _ = 1, 20 do
				c.pass(0.05)
			end
			T.eq(c.camera.CameraType.Name, "Custom")
		end)

		T.it("does not turn on a screen that was off before", function()
			local c = client()
			c.hud.Enabled = false
			local _, CaseScene = play(c, "forgefire")
			CaseScene.rest()
			for _ = 1, 20 do
				c.pass(0.05)
			end
			T.eq(c.hud.Enabled, false)
		end)

		T.it("goes on behind the words until it is put away", function()
			local c = client()
			play(c, "forgefire")
			local times = c.sounds[1].times
			local before = times[#times]
			for _ = 1, 40 do
				c.pass(0.05)
			end
			T.truthy(times[#times] > before + 50, "time goes on")
			T.truthy((c.camera.CFrame.Position - (Vector3.new(30, 5, 9) + config.origin)).Magnitude < 0.2)
		end)

		T.it("jumps to the last picture and the words when it is skipped", function()
			local case = cases.cases[1]
			local at = {}
			local c = client({
				stage = plain.require("shared/cases/scenes/stage"),
				case_guitar = plain.require("shared/cases/scenes/case_guitar"),
				forgefire = plain.require("shared/cases/scenes/forgefire"),
				CaseSet = {
					new = function()
						return {
							update = function(t)
								table.insert(at, t)
							end,
							remove = function() end,
						}
					end,
				},
			})
			local seen = play(c, case.legend, nil, 3)
			T.eq(seen.ending, "ended")
			T.near(seen.named - seen.started, 3, 0.2)
			c.pass(0.05)
			T.truthy(at[#at] >= 389, "at " .. at[#at])
			T.eq(c.sounds[1].stopped, true, "no sound of what was skipped")
		end)

		T.it("shows a black screen, and not the game, while the set is being built", function()
			local gate = true
			local c = client(nil, function(env, CaseSet)
				local make = CaseSet.new
				CaseSet.new = function(...)
					while gate do
						env.task.wait()
					end
					return make(...)
				end
			end)
			local clear
			local seen = play(c, "forgefire", function(sofar)
				if sofar.steps == 30 then
					local black = find(c.gui, "CaseScene").Black
					clear = black.BackgroundTransparency
					T.eq(sofar.starts, 0)
					T.eq(c.camera.CameraType.Name, "Custom", "nothing is taken before it is ready")
					gate = false
				end
			end)
			T.eq(clear, 0)
			T.eq(seen.ending, "ended")
		end)

		T.it("gives up when the set takes too long, and leaves nothing behind", function()
			local c = client(nil, function(env, CaseSet)
				CaseSet.new = function()
					while true do
						env.task.wait()
					end
				end
			end)
			local before, start = borrowed(c), c.now()
			local seen = play(c, "forgefire")
			T.eq(seen.ending, "failed")
			T.eq(seen.starts, 0)
			T.near(c.now() - start, config.patience + 2 * config.fade, 0.4)
			T.eq(borrowed(c), before)
			T.eq(find(c.gui, "CaseScene").Black.Visible, false, "the drawn opening can be seen")
		end)

		T.it("gives up when a scene cannot be read", function()
			local c = client({ forgefire = { from = 10, to = 20, camera = 3 } })
			local before = borrowed(c)
			local seen, CaseScene = play(c, "forgefire")
			T.eq(seen.ending, "failed")
			T.eq(borrowed(c), before)
			T.eq(CaseScene.isOn(), false)
		end)

		T.it("gives everything back when it breaks on the way", function()
			local c = client(nil, function(_, CaseSet)
				local make = CaseSet.new
				CaseSet.new = function(...)
					local set = make(...)
					local update = set.update
					set.update = function(t, eye)
						assert(t < 4, "something is wrong")
						update(t, eye)
					end
					return set
				end
			end)
			-- long enough for it to be noticed before the words
			local stage, case, ending = small()
			local before = borrowed(c)
			ending.camera = nil
			T.truthy(stage and case)
			local seen = play(c, "forgefire")
			T.truthy(seen.ending == "failed" or seen.ending == "ended", seen.ending)
			c.env.require("client/world/CaseScene").rest()
			for _ = 1, 20 do
				c.pass(0.05)
			end
			T.eq(borrowed(c), before)
		end)

		T.it("lets the newer opening win", function()
			local c = client()
			local before = borrowed(c)
			local CaseScene = c.env.require("client/world/CaseScene")
			local second
			local first = play(c, "forgefire", function(seen)
				if seen.steps == 8 and not second then
					second = play(c, "stormsplit")
				end
			end)
			T.eq(second.ending, "ended")
			T.eq(first.ending, "skipped")
			T.eq(first.words, 0, "words of the older one")
			T.eq(#c.world:GetChildren(), 1, "one set")
			CaseScene.rest()
			for _ = 1, 20 do
				c.pass(0.05)
			end
			T.eq(borrowed(c), before)
			T.eq(#c.world:GetChildren(), 0)
		end)

		T.it("builds a set once, however often it is asked for", function()
			local c = client()
			local CaseScene = c.env.require("client/world/CaseScene")
			CaseScene.prepare("forgefire")
			CaseScene.prepare("forgefire")
			T.eq(#c.sets, 1)
			play(c, "forgefire")
			T.eq(#c.sets, 1)
		end)

		T.it("throws a set away that nobody will see", function()
			local c = client()
			local CaseScene = c.env.require("client/world/CaseScene")
			CaseScene.prepare("forgefire")
			CaseScene.prepare("stormsplit")
			T.eq(#c.sets, 2)
			T.eq(#c.world:GetChildren(), 1)
		end)

		T.it("does no harm when there is nothing to put away", function()
			local c = client()
			local before = borrowed(c)
			c.env.require("client/world/CaseScene").rest()
			c.pass(1)
			T.eq(borrowed(c), before)
		end)

		T.it("is not wanted by a player who asks for less motion", function()
			local c = client()
			local CaseScene = c.env.require("client/world/CaseScene")
			T.eq(CaseScene.isWanted(), true)
			c.setCalm(true)
			T.eq(CaseScene.isWanted(), false)
		end)

		T.it("covers the whole screen, also beside a notch, and keeps the words clear of it", function()
			local c = client()
			local front = c.env.require("client/world/CaseScene").front()
			T.eq(find(c.gui, "CaseScene").ScreenInsets.Name, "None")
			T.eq(front.ScreenInsets.Name, "DeviceSafeInsets")
			T.truthy(front.DisplayOrder > find(c.gui, "CaseScene").DisplayOrder)
		end)
	end)

	T.describe("The sound of a scene", function()
		-- What is played, and when. The real instances cannot play.
		local function listen(sound, scene, itemId, loading)
			local at, played = 0, { made = {} }
			local fake = {
				Instance = {
					new = function(class)
						local s = { class = class, TimePosition = 0, Volume = 0, IsLoaded = not loading }
						s.Play = function()
							table.insert(played, {
								id = s.SoundId,
								t = at,
								volume = s.Volume,
								from = s.TimePosition,
								sound = s,
							})
							s.playing = true
						end
						s.Stop = function()
							s.playing = false
							s.stoppedAt = at
						end
						s.Destroy = function()
							s.gone = true
						end
						played.last = s
						table.insert(played.made, s)
						return s
					end,
				},
			}
			local tuned = table.clone(config)
			tuned.sound = table.clone(config.sound)
			tuned.sound.id = sound
			local env = Offline.new({ caseScenes = tuned })
			env.clock = function()
				return at / 30
			end
			local source = fs.readFile("src/client/world/CaseSound.luau")
			-- its own Instance, so that Play and Stop can be heard
			local made = require("@lune/luau").load(source, {
				debugName = "CaseSound",
				environment = {
					script = {
						Parent = {
							WaitForChild = function()
								return { path = "Mixer" }
							end,
						},
					},
					Instance = fake.Instance,
					os = {
						clock = function()
							return at / 30
						end,
					},
					game = {
						GetService = function()
							return {
								WaitForChild = function()
									return setmetatable({}, {
										__index = function()
											return function(_, name)
												return {
													path = name,
													WaitForChild = function(_, n)
														return { path = n }
													end,
												}
											end
										end,
									})
								end,
							}
						end,
					},
					require = function(node)
						return if node.path == "Reel"
							then Reel
							elseif node.path == "cases" then cases
							elseif node.path == "Mixer" then {
								route = function(s, name)
									s.channel = name
								end,
							}
							else tuned
					end,
				},
			})()
			return made.new(scene, itemId, nil), played, function(t)
				at = t
			end, made
		end

		T.it("gives every blow of a scene a sound at its frame, and small ones none", function()
			local scene = Reel.read(small())
			local sound, played, setTime = listen(0, scene, "forgefire")
			for t = 0, 19 do
				setTime(t)
				sound.update(t)
			end
			T.eq(#played, 2, "two that are apart; the ones right after the first are part of it")
			T.eq(played[1].t, 2)
			T.eq(played[2].t, 12)
			T.truthy(played[1].volume > played[2].volume)
		end)

		T.it("is silent after a skip", function()
			local scene = Reel.read(small())
			local sound, played = listen(0, scene, "forgefire")
			sound.update(1)
			sound.stop()
			sound.update(400)
			T.eq(#played, 0)
		end)

		T.it("does not make up for what was missed", function()
			local scene = Reel.read(small())
			local sound, played = listen(0, scene, "forgefire")
			sound.update(1)
			sound.update(300)
			T.eq(#played, 0)
		end)

		T.it("plays its own part of a sound track, once there is one", function()
			for i, case in cases.cases do
				for k, itemId in { case.legend, case.mythic } do
					local scene = sceneOf(case, itemId)
					local sound, played, setTime = listen(77, scene, itemId)
					sound.update(0)
					T.eq(#played, 1, itemId)
					T.eq(played[1].id, "rbxassetid://77")
					T.near(played[1].from, (2 * (i - 1) + k - 1) * config.sound.slot, 1e-6, itemId)
					local s = played[1].sound
					s.TimePosition = played[1].from + 12
					sound.update(360)
					T.eq(s.playing, true, itemId)
					s.TimePosition = played[1].from + (scene.last + 1) / 30
					setTime(scene.last + 30)
					sound.update(scene.last + 30)
					T.eq(s.playing, false, itemId .. " runs on into the next one")
				end
			end
		end)

		-- The starts of the track among all that was played: the blows have sounds of their own.
		local function starts(played)
			local list = {}
			for _, p in played do
				if p.id == "rbxassetid://77" then
					table.insert(list, p)
				end
			end
			return list
		end

		T.it("plays the blows while the track is loading, and then the track where the picture is", function()
			local scene = Reel.read(small())
			local sound, played, setTime = listen(77, scene, "stormsplit", true)
			for t = 0, 5 do
				setTime(t)
				sound.update(t)
			end
			T.eq(#starts(played), 0, "nothing to play yet")
			T.eq(#played, 1, "the blow at 2")
			for _, s in played.made do
				s.IsLoaded = true
			end
			for t = 6, 15 do
				setTime(t)
				sound.update(t)
			end
			T.eq(#starts(played), 1)
			T.near(starts(played)[1].from, config.sound.slot + 6 / 30, 1e-6, "where the picture is")
			T.eq(#played, 2, "the track has the blows in it")
		end)

		T.it("stays silent after a skip, also when the track comes later", function()
			local scene = Reel.read(small())
			local sound, played = listen(77, scene, "forgefire", true)
			sound.update(1)
			sound.stop()
			for _, s in played.made do
				s.IsLoaded = true
			end
			sound.update(3)
			sound.update(13)
			T.eq(#played, 0)
		end)

		T.it("fetches the track once, ahead of the scene, and nothing without one", function()
			local scene = Reel.read(small())
			local _, played, _, made = listen(77, scene, "forgefire")
			local before = #played.made
			made.load(nil)
			made.load(nil)
			T.eq(#played.made, before + 1)
			T.eq(played.last.SoundId, "rbxassetid://77")
			local _, none, _, silent = listen(0, scene, "forgefire")
			before = #none.made
			silent.load(nil)
			T.eq(#none.made, before)
		end)
	end)

	-- The opening around the scene (ui/CaseView). `scene` gets what the view gives the player, and says how it ended.
	local function open(screen, itemId, scene, isCovered)
		local env = screen.env
		local gui = env.require("client/ui/CaseView") and roblox.Instance.new("ScreenGui")
		gui.AbsoluteSize = Offline.screen
		gui.Parent = screen.gui
		local result, steps = { gui = gui, done = 0, drew = {} }, 0
		local caseOf = nil
		for _, case in cases.cases do
			caseOf = if case.legend == itemId or case.mythic == itemId then case else caseOf
		end
		env.require("client/ui/CaseView").open(gui, {
			case = caseOf,
			item = Cases.item(itemId),
			onStage = function()
				return true
			end,
			onDone = function()
				result.done += 1
			end,
			scene = scene,
			isCovered = isCovered,
		}, function(seconds)
			steps += 1
			assert(steps < 1000, "it never ends")
			screen.pass(seconds)
			for _, name in { "Case", "Rays", "Prize" } do
				result.drew[name] = result.drew[name] or find(gui, name) ~= nil
			end
		end)
		result.cover = gui:FindFirstChild("Opening")
		for _, name in { "Case", "Rays", "Prize" } do
			result.drew[name] = result.drew[name] or find(gui, name) ~= nil
		end
		return result
	end

	local function texts(root)
		local list = {}
		for _, inst in root:GetDescendants() do
			if (inst:IsA("TextLabel") or inst:IsA("TextButton")) and inst.Text ~= "" and inst.Visible then
				table.insert(list, inst.Text)
			end
		end
		return list
	end

	local function hasWords(result)
		local words = texts(result.cover)
		T.contains(words, "Jade Serpent")
		T.contains(words, "Mythic")
		T.contains(words, "Saxophone, played by the Jade Hermit")
		T.contains(words, "+15% Reputation")
		T.contains(words, "It is on your stage")
	end

	T.describe("A case opened with a scene", function()
		local function ended(show)
			show.onStart()
			show.onName()
			return "ended"
		end

		T.it("draws nothing itself but the words", function()
			local result = open(client(), "jadeserpent", ended)
			hasWords(result)
			T.eq(result.drew.Case, false, "the drawn case")
			T.eq(result.drew.Rays, false, "the drawn light")
			T.eq(result.drew.Prize, false, "the drawn prize")
			T.eq(result.cover.BackgroundTransparency, 1, "the scene can be seen")
			T.eq(result.done, 0)
		end)

		T.it("frees the mouse, which is locked in first person", function()
			for _, scene in { ended, false } do
				local result = open(client(), "jadeserpent", scene or nil)
				T.eq(result.cover.Modal, true)
				T.eq(result.cover.Visible, true)
			end
		end)

		T.it("says the words once", function()
			local result = open(client(), "jadeserpent", ended)
			local n = 0
			for _, text in texts(result.cover) do
				n += if text == "Jade Serpent" then 1 else 0
			end
			T.eq(n, 1)
		end)

		T.it("names the case until the scene runs", function()
			local before, after
			local screen = client()
			local result = open(screen, "jadeserpent", function(show)
				local cover = find(screen.gui, "Opening")
				before = texts(cover)
				show.onStart()
				after = texts(cover)
				show.onName()
				return "ended"
			end)
			T.contains(before, "Sax Case")
			T.notContains(after, "Sax Case")
			T.notContains(texts(result.cover), "Sax Case")
		end)

		T.it("begins when Roblox's own window is gone, and names the case until then", function()
			for _, scene in { ended, false } do
				local screen = client()
				local start, began, named = screen.now(), nil, nil
				open(screen, "jadeserpent", scene and function(show)
					began = screen.now()
					return scene(show)
				end or nil, function()
					local gui = find(screen.gui, "Opening")
					named = named or table.find(texts(gui), "Sax Case") ~= nil
					T.eq(find(gui, "Case"), nil, "nothing is drawn yet")
					return screen.now() < start + 2
				end)
				T.eq(named, true)
				if scene then
					T.near(began - start, 2, 0.15)
				end
			end
		end)

		T.it("does not wait for that window for ever", function()
			local screen = client()
			local start, began = screen.now(), nil
			open(screen, "jadeserpent", function(show)
				began = screen.now()
				return ended(show)
			end, function()
				return true
			end)
			T.near(began - start, config.window, 0.15)
		end)

		T.it("is over when the key is pressed", function()
			local result = open(client(), "jadeserpent", ended)
			Offline.tap(find(result.cover, "Great"))
			T.eq(result.done, 1)
			T.eq(result.gui:FindFirstChild("Opening"), nil)
		end)

		T.it("is skipped with its key, and by no other tap", function()
			local screen = client()
			local taps = {}
			open(screen, "jadeserpent", function(show)
				show.onStart()
				pcall(Offline.tap, find(screen.gui, "Opening"))
				taps.beside = show.skipped()
				Offline.tap(find(screen.gui, "Skip"))
				taps.key = show.skipped()
				show.onName()
				return "ended"
			end)
			T.eq(taps.beside, false)
			T.eq(taps.key, true)
		end)

		T.it("shows the words over the last picture when it was skipped", function()
			local c = client()
			local CaseScene = c.env.require("client/world/CaseScene")
			local skipped = false
			local result = open(c, "stormsplit", function(show)
				return CaseScene.play("stormsplit", {
					wait = function(seconds)
						show.wait(seconds)
						local key = find(c.gui, "Skip")
						if key and not skipped and CaseScene.isOn() then
							skipped = true
							Offline.tap(key)
						end
					end,
					skipped = show.skipped,
					onStart = show.onStart,
					onName = show.onName,
				})
			end)
			T.eq(skipped, true)
			T.contains(texts(result.cover), "It is on your stage")
			T.eq(result.drew.Prize, false)
			T.eq(find(result.cover, "Skip"), nil)
			T.eq(CaseScene.isOn(), true)
		end)

		T.it("is drawn when the scene does not play", function()
			local result = open(client(), "jadeserpent", function()
				return "failed"
			end)
			hasWords(result)
			T.eq(result.drew.Case, true)
			T.eq(result.drew.Prize, true)
			T.truthy(result.cover.BackgroundTransparency < 0.5)
			T.eq(find(result.cover, "Skip"), nil)
		end)

		T.it("is drawn without a scene", function()
			local result = open(client(), "jadeserpent", nil)
			hasWords(result)
			T.eq(result.drew.Case, true)
			T.eq(result.drew.Prize, true)
		end)

		T.it("keeps the words off each other and on the screen, on a phone and a large screen", function()
			local before = Offline.screen
			for _, size in { { 844, 390, 1 }, { 667, 375, 0.96 }, { 1280, 720, 1.2 }, { 390, 844, 1 } } do
				Offline.screen = roblox.Vector2.new(size[1], size[2])
				for _, item in cases.items do
					local screen = client()
					screen.env.require("client/ui/Theme").setScale(size[3])
					local result = open(screen, item.id, ended)
					local Gain, Theme =
						screen.env.require("client/ui/Gain"), screen.env.require("client/ui/Theme")
					local at = {}
					for _, one in find(result.cover, "Words"):GetChildren() do
						if one.Name ~= "Foot" then
							local x, y, w, h = Offline.place(one)
							local needs = 0
							if one.Name == "Gain" then
								needs = Gain.width(Cases.gain(item.id), "normal") * size[3]
							elseif one:IsA("TextLabel") then
								needs = #one.Text * one.TextSize * 0.4
								T.eq(
									one.TextSize,
									Theme.textSize(if one.Text == item.name then "big" else "body")
								)
							end
							T.truthy(
								w >= needs - 1.5,
								one.Name .. " is cut off, " .. item.id .. ", " .. size[1]
							)
							table.insert(at, { name = one.Name, x = x, y = y, w = w, h = h })
						end
					end
					T.truthy(#at >= 5, "what it is, who plays it, what it brings, and the key")
					for i, a in at do
						local where = item.id .. " " .. a.name .. " " .. size[1] .. "x" .. size[2]
						T.truthy(
							a.x >= 0 and a.x + a.w <= size[1] + 1,
							where .. " leaves the screen sideways"
						)
						T.truthy(a.y >= 0 and a.y + a.h <= size[2] + 1, where .. " leaves the screen")
						for j = i + 1, #at do
							local b = at[j]
							local apart = a.x + a.w <= b.x + 3
								or b.x + b.w <= a.x + 3
								or a.y + a.h <= b.y + 3
								or b.y + b.h <= a.y + 3
							T.truthy(apart, where .. " covers " .. b.name)
						end
					end
				end
			end
			Offline.screen = before
		end)
	end)

	-- From what the server says to the screen (CaseController).
	local function controller()
		local opened, plays, covered, prepared = {}, {}, {}, {} -- covered: whether Roblox's window was open when it began
		local scene = {}
		local panels = roblox.Instance.new("ScreenGui")
		panels.Name = "Panels"
		panels.AbsoluteSize = Offline.screen
		local front = roblox.Instance.new("ScreenGui")
		front.Name = "Front"
		front.AbsoluteSize = Offline.screen
		local state = { cases = { owned = {}, stage = {}, allowed = "yes" } }
		local screen
		local fakes = {
			HudController = setmetatable({
				gui = function()
					return panels
				end,
			}, {
				__index = function()
					return function() end
				end,
			}),
			StateController = {
				get = function()
					return state
				end,
				onChanged = function() end,
			},
			CaseAura = { start = function() end, MOTIONS = {} },
			CaseHall = { start = function() end },
			OwnPlot = { watch = function() end },
			CaseView = {
				open = function(gui, opening)
					table.insert(opened, { gui = gui, opening = opening, prepared = #prepared })
					table.insert(covered, opening.isCovered())
				end,
				case = function() end,
				item = function() end,
				icon = function() end,
			},
			CaseScene = {
				isWanted = function()
					return not scene.calm
				end,
				prepare = function(itemId)
					table.insert(prepared, itemId)
				end,
				front = function()
					return front
				end,
				play = function(itemId)
					table.insert(plays, itemId)
					return "ended"
				end,
				rest = function()
					scene.rested = true
				end,
			},
		}
		screen = client(fakes)
		panels.Parent, front.Parent = screen.gui, screen.gui
		local CaseController = screen.env.require("client/controllers/CaseController")
		CaseController.start()
		return {
			screen = screen,
			CaseController = CaseController,
			covered = covered,
			opened = opened,
			plays = plays,
			prepared = prepared,
			scene = scene,
			panels = panels,
			front = front,
			tell = function(...)
				screen.listening.ActionResult(...)
			end,
		}
	end

	T.describe("What comes out of a case", function()
		T.it("is shown with its own scene, over everything", function()
			for _, item in cases.items do
				local c = controller()
				c.tell("case", true, nil, item.id)
				T.eq(#c.opened, 1, item.id)
				T.eq(c.opened[1].gui, c.front, item.id)
				T.eq(c.opened[1].opening.item.id, item.id)
				c.opened[1].opening.scene({})
				T.eq(c.plays[1], item.id)
			end
		end)

		T.it("has its set built while Roblox's window is still open", function()
			local c = controller()
			c.tell("case", true, nil, "forgefire")
			T.eq(c.prepared[1], "forgefire")
			T.eq(c.opened[1].prepared, 1, "before the opening waits")
		end)

		T.it("waits while Roblox's purchase window is open, and only then", function()
			local c = controller()
			local function opening()
				c.tell("case", true, nil, "forgefire")
				return c.opened[#c.opened].opening
			end
			opening()
			T.eq(c.covered[1], false, "a free try of an admin has no window")
			local page = c.CaseController.casesPage(function(key)
				return { id = 5, key = key }
			end, function()
				return { robux = 199, enabled = true, onClick = function() end }
			end, function() end)
			local press = page.cards[1].price.onClick
			press()
			opening()
			T.eq(c.covered[2], true)
			press()
			c.screen.closeWindow(8)
			opening()
			T.eq(c.covered[3], true, "somebody else's window")
			press()
			c.screen.closeWindow(7)
			opening()
			T.eq(c.covered[4], false)
		end)

		T.it("puts the scene away with the words", function()
			local c = controller()
			c.tell("case", true, nil, "forgefire")
			T.falsy(c.scene.rested)
			c.opened[1].opening.onDone()
			T.eq(c.scene.rested, true)
		end)

		T.it("is drawn for a player who wants less motion", function()
			local c = controller()
			c.scene.calm = true
			c.tell("case", true, nil, "forgefire")
			T.eq(c.opened[1].gui, c.panels)
			T.eq(c.opened[1].opening.scene, nil)
			T.eq(#c.prepared, 0, "nothing is built for nobody")
		end)

		T.it("does not wait for a window that is long gone", function()
			local c = controller()
			local page = c.CaseController.casesPage(function(key)
				return { id = 5, key = key }
			end, function()
				return { robux = 199, enabled = true, onClick = function() end }
			end, function() end)
			page.cards[1].price.onClick()
			c.tell("case", true, nil, "forgefire") -- this client never hears that the window closed
			T.eq(c.opened[1].opening.isCovered(), false, "after the opening")
			c.tell("case", true, nil, "stormsplit")
			T.eq(c.covered[2], false, "at the next one")
		end)
	end)
end
