-- Runs the scenes of the Encore cases being opened (client/world/CaseSet) without Roblox Studio and writes down what
-- stands where in some frames, for tools/openings.py to draw:
--
--   lune run tools/openings out forgefire 30 100 145 175 230 290 330 380
--   blender -b -P tools/openings.py -- out/forgefire.json out 640 360
--
-- Without frames: eight of them, spread over the scene. Without a name: all twelve.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Offline = require("../tests/lib/Offline")

local out = process.args[1] or "."
local wanted, frames = process.args[2], {}
for i = 3, #process.args do
	table.insert(frames, tonumber(process.args[i]))
end

local env = Offline.new()
local Reel = env.require("shared/cases/Reel")
local CaseSet = env.require("client/world/CaseSet")
local cases = env.require("shared/config/cases")
local config = env.require("shared/config/caseScenes")
local STEP = 3 -- frames between two looks on the way to the next picture

local function three(v)
	return { v.X, v.Y, v.Z }
end

local function shade(c)
	return { c.R, c.G, c.B }
end

local function film(case, itemId)
	local scene = Reel.read(
		env.require("shared/cases/scenes/stage"),
		env.require("shared/cases/scenes/case_" .. case.art),
		env.require("shared/cases/scenes/" .. itemId)
	)
	local m = scene.marks
	local list = if #frames > 0
		then frames
		else { 40, 100, 146, m.open + 12, m.hero - 6, m.hero + 40, m.drop + 14, scene.last }
	local root = roblox.Instance.new("Folder")
	local set = CaseSet.new(scene, roblox.Vector3.new(0, 0, 0), root)
	local pictures, at, worst, spent, looks = {}, 0, 0, 0, 0
	for _, frame in list do
		while true do
			local t = math.min(at, frame)
			local eye, view, focus = Reel.camera(scene, t, 16 / 9)
			local began = os.clock()
			set.update(t, eye)
			local took = os.clock() - began
			worst, spent, looks = math.max(worst, took), spent + took, looks + 1
			if t >= frame then
				local lamps, glows, parts = {}, {}, {}
				for _, l in set.lamps do
					if l.power > 0 then
						table.insert(lamps, {
							kind = l.light.ClassName,
							at = { l.part.CFrame:GetComponents() },
							color = shade(l.light.Color),
							power = l.power,
							range = l.light.Range,
							angle = if l.light:IsA("SpotLight") then l.light.Angle else 0,
							shadow = l.light.Shadows,
						})
					end
				end
				for _, g in set.glows do
					if g.power > 0 then
						table.insert(glows, {
							kind = g.kind,
							power = g.power,
							color = shade(g.color),
							from = three(g.from),
							to = three(g.to),
							a = g.a,
							b = g.b,
						})
					end
				end
				for _, p in Offline.parts(root) do
					if p.at[2] < 10000 and p.clear < 0.98 then
						table.insert(parts, p)
					end
				end
				table.insert(pictures, {
					frame = frame,
					parts = parts,
					lamps = lamps,
					glows = glows,
					camera = { eye:GetComponents() },
					view = view,
					focus = focus,
					flash = scene.flash[math.floor(math.min(t, scene.last)) + 1] * config.flash,
				})
				break
			end
			at += STEP
		end
	end
	fs.writeFile(
		out .. "/" .. itemId .. ".json",
		serde.encode("json", {
			item = itemId,
			pictures = pictures,
			ambient = config.ambient,
			bloom = config.bloom,
			strength = {
				glow = config.glow,
				ray = config.ray,
				ring = config.ring,
				smoke = config.smoke,
			},
		})
	)
	print(
		string.format(
			"%-12s %4d parts, %d pictures; one look %.1f ms, at worst %.1f",
			itemId,
			set.parts,
			#pictures,
			spent / looks * 1000,
			worst * 1000
		)
	)
	set.remove()
end

for _, case in cases.cases do
	for _, itemId in { case.legend, case.mythic } do
		if not wanted or wanted == itemId then
			film(case, itemId)
		end
	end
end
