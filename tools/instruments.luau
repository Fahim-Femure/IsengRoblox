-- Writes the instruments for Cash (shared/ui/Instruments) as lists of parts, to look at them without Roblox Studio:
--
--   lune run tools/instruments out kind [kind ...]      out/<kind>.json, its levels in a row
--
-- A picture: LOOK_SKY=0.35 LOOK_CUT=1 blender -b -P tools/look.py -- out/guitar.json guitar.png 0 6 -40 0 2.4 0 60 1800 600
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Offline = require("../tests/lib/Offline")

local env = Offline.new()
local Instruments = env.require("shared/ui/Instruments")
local out = process.args[1] or "."
for i = 2, #process.args do
	local kind = process.args[i]
	local world = roblox.Instance.new("Folder")
	local names = { "club", "stage", "hall", "arena", "headliner", "city" }
	if kind == "decor" then
		names = string.split("setlist clock roadcase pick plant gigs keys disc shelf sofa spot rack", " ")
	end
	for n, level in names do
		if Instruments.has(kind .. "_" .. level) then
			local at = roblox.CFrame.new(-(n - 3) * 6.4, 0, 0) * roblox.CFrame.Angles(0, math.rad(24), 0)
			Instruments.build(kind .. "_" .. level, at, 1, world)
		end
	end
	fs.writeFile(out .. "/" .. kind .. ".json", serde.encode("json", Offline.parts(world)))
end
