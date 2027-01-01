-- Writes the special bands out of plain parts (shared/ui/BandArt, D75) as lists of parts, moved by the game's own code, to
-- look at them without Roblox Studio:
--
--   lune run tools/bands out play [band ...]      out/<band>_play.json; or: stand, walk, sit
--   lune run tools/bands out show                 out/show.json: the gear of all of them on its pedestals
--
-- A picture, in Blender 4.2:
--   blender -b --factory-startup -P art/bands/look_bands.py -- out/clinker_loom_play.json a.png -5 5 -23 0 3 0 48 1700 860
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Offline = require("../tests/lib/Offline")

local CFrame = roblox.CFrame
local out, what = process.args[1] or ".", process.args[2] or "stand"
local env = Offline.new()
local BandArt = env.require("shared/ui/BandArt")
local Live = env.require("client/world/Live")
local Pose = env.require("client/world/Pose")
local config = env.require("shared/config/bands")
local STEP = 4.2 -- studs between two of them

local function save(name, root)
	fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", { parts = Offline.parts(root) }))
end

-- The model at `root`, as NpcController would have it at this moment.
local function put(model, root, plays, moment, world)
	local joints = Pose.at(
		moment * 1.7,
		if what == "sit" then 1 else 0,
		moment,
		what == "play",
		plays,
		if what == "walk" then moment * 9 else nil,
		0,
		Pose.rig(model:GetAttribute(BandArt.RIG))
	)
	for _, part in model:GetChildren() do
		local limb = root * (joints[string.sub(part.Name, #model.Name + 2)] or CFrame.new())
		local text = part:GetAttribute(BandArt.LIVE)
		if text then
			local live = Live.read(text)
			limb = Live.limb(live, limb, root.Rotation, moment, false)
			local clear = Live.clear(live, moment)
			part.Transparency = 1 - (1 - part.Transparency) * (1 - clear)
		end
		part.CFrame = limb * part.CFrame
	end
	model.Parent = world
end

if what == "show" then
	local world = roblox.Instance.new("Folder")
	local n = 0
	for _, band in config.list do
		if band.made then
			local model = BandArt.model("SM_Display_" .. band.model, "whole")
			model:PivotTo(CFrame.new(-(n - 2.5) * 4, 0, 0))
			model.Parent = world
			n += 1
		end
	end
	save("show", world)
else
	local only = {}
	for i = 3, #process.args do
		only[process.args[i]] = true
	end
	for _, band in config.list do
		if band.made and (next(only) == nil or only[band.id]) then
			local world = roblox.Instance.new("Folder")
			for i, member in band.members do
				local at = CFrame.new(-(i - (#band.members + 1) / 2) * STEP, 0, 0)
				put(
					BandArt.model("CH_" .. band.model .. "_" .. member.name, "whole"),
					at,
					member.at,
					1.3 + i * 0.9,
					world
				)
			end
			save(band.id .. "_" .. what, world)
		end
	end
end
