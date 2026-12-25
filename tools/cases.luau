-- Writes the Encore models (shared/cases/Art) as lists of parts, to look at them without Roblox Studio:
--
--   lune run tools/cases out        out/statues.json, tools.json, cases.json and stage.json
--
-- Pictures of them: LOOK_SKY=0.02 blender -b -P tools/look.py -- out/statues.json statues.png 0 8 -90 0 8 0 80 1800 800
-- Twelve in two rows, the legendary ones above; one case after the other, closed above and open below.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Offline = require("../tests/lib/Offline")

local CFrame = roblox.CFrame
local out = process.args[1] or "."
local env = Offline.new()
local Art = env.require("shared/cases/Art")
local config = env.require("shared/config/cases")

local function save(name, root)
	fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", Offline.parts(root)))
end

local statues, tools, cases =
	roblox.Instance.new("Folder"), roblox.Instance.new("Folder"), roblox.Instance.new("Folder")
for i, case in config.cases do
	local x = -(i - 3.5) * 9
	for row, itemId in { case.legend, case.mythic } do
		local at = CFrame.new(x, 10.5 * (2 - row), 0)
		Art.build(itemId, "player", at, 1, statues)
		for _, piece in Art.aura(itemId) do
			for _, s in piece.shapes do
				Art.part(s, at, 1, statues)
			end
		end
		Art.build(itemId, "tool", CFrame.new(x * 0.6, 6 * (2 - row), 0), 1, tools)
	end
	Art.build("case_" .. case.art, "closed", CFrame.new(x * 0.7, 6, 0) * CFrame.Angles(0, -0.42, 0), 1, cases)
	Art.build("case_" .. case.art, "open", CFrame.new(x * 0.7, 0, 0) * CFrame.Angles(0, -0.42, 0), 1, cases)
end
-- The stage with three on it, and an empty one.
local stage = roblox.Instance.new("Folder")
local TOP = { legend = 0.92, mythic = 1.31 }
for i, show in { { "forgefire", "stormsplit", "goldenhour" }, {} } do
	local at = CFrame.new((i - 1.5) * -26, 0, 0)
	Art.build("stage", "still", at, 1, stage)
	for n, slot in config.slots do
		local plinth = at * CFrame.new(-slot.x, 1.08, slot.z)
		local spot = plinth * CFrame.new(0, TOP[slot.rating], 0)
		local item = show[n]
		for _, one in config.items do
			if one.id == item then
				Art.build("stage", slot.rating, plinth, 1, stage, roblox.Color3.fromHex(one.color))
				Art.build(item, "player", spot, 1, stage)
				for _, piece in Art.aura(item) do
					for _, s in piece.shapes do
						Art.part(s, spot, 1, stage)
					end
				end
			end
		end
		if not item then
			Art.build("stage", slot.rating, plinth, 1, stage, roblox.Color3.fromHex("#FFE3B0"))
			Art.build("stage", "empty", spot, 1, stage)
		end
	end
end
save("stage", stage)
save("statues", statues)
save("tools", tools)

-- One picture of each, seen as in the shop (client/ui/ModelThumb), for tools/screen: thumbs.json and, for look.py,
-- the cameras in thumbs.txt.
local thumbs, shots = roblox.Instance.new("Folder"), {}
local VIEW = roblox.Vector3.new(-0.62, 0.36, -0.7).Unit
local function thumb(name, part, prop)
	local model = prop or Art.model(name, part)
	local box, size = model:GetBoundingBox()
	local x = #shots * 60
	model:PivotTo(CFrame.new(roblox.Vector3.new(x, 0, 0) - box.Position))
	model.Parent = thumbs
	local across = math.sqrt(size.X ^ 2 + size.Z ^ 2) / 2
	local reach = math.max(across, size.Y / 2 + (if part == "player" then across * 0.36 else 0))
	local at = VIEW * (reach / math.tan(math.rad(10)) * 1.02 + across)
	table.insert(
		shots,
		string.format(
			"model_%s_%s.png %.2f %.2f %.2f %.2f 0 0 102 420 420",
			name,
			part,
			x + at.X,
			at.Y,
			at.Z,
			x
		)
	)
end
for _, item in config.items do
	thumb(item.id, "tool")
	thumb(item.id, "player")
end
for _, case in config.cases do
	thumb("case_" .. case.art, "closed")
	thumb("case_" .. case.art, "open")
end
local StoreProps = env.require("shared/ui/StoreProps")
local UiModels = env.require("shared/ui/UiModels")
for _, section in env.require("shared/config/store").sections do -- the cards of the Music Store
	for _, item in section.items do
		local prop = item.prop or UiModels.propOf(UiModels.device(item.ref, 2) or "")
		if prop then
			thumb("item", item.id, StoreProps.build(prop))
		end
	end
end
-- The colour icons, each far from the others, seen by their own camera.
local Stickers = env.require("shared/ui/Stickers")
local names = {}
for _, file in fs.readDir("src/shared/ui/stickers") do
	table.insert(names, (string.gsub(file, "%.luau$", "")))
end
table.sort(names)
local icons, looks = roblox.Instance.new("Folder"), {}
for i, key in names do
	local at = roblox.Vector3.new(i * 60, 0, 0)
	local model = Stickers.model(key, true)
	for _, p in model:GetChildren() do
		p.CFrame += at
	end
	model.Parent = icons
	local eye = Stickers.CAMERA.Position + at
	table.insert(
		looks,
		string.format("model_icon_%s.png %.3f %.3f %.3f %.3f 0 0 95 200 200", key, eye.X, eye.Y, eye.Z, at.X)
	)
end
save("icons", icons)
fs.writeFile(out .. "/icons.txt", table.concat(looks, " + "))
save("thumbs", thumbs)
fs.writeFile(out .. "/thumbs.txt", table.concat(shots, " + "))
save("cases", cases)
