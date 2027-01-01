--!strict
-- Builds the special bands that are made out of plain parts (D75, config/bands `made`), so nothing has to be uploaded to
-- Roblox: the people, what they sell, and how that stands in front of a plot. The shapes come from art/bands, written as
-- text into the folder "bands" beside this file: one file for each band, one field for each of them.
--
-- The names are those of the imported models: CH_<model>_<name> with parts named after the R15 limb they move with, the
-- gear as in config/bands, SM_Display_<model>. Pivot at the middle of the ground, front to -Z.
local Art = require(script.Parent.Parent:WaitForChild("cases"):WaitForChild("Art") :: ModuleScript) :: any
local Neon = require(script.Parent:WaitForChild("Neon") :: ModuleScript) :: any
local config =
	require(script.Parent.Parent:WaitForChild("config"):WaitForChild("bands") :: ModuleScript) :: any
local folder = script.Parent:WaitForChild("bands")

local BandArt = {}

-- Attributes of what is built here.
BandArt.LIVE = "Live" -- of a part: what it does by itself (client/world/Live)
BandArt.RIG = "Rig" -- of a figure: where its joints are (client/world/Pose)
BandArt.TOP = "Top" -- of a figure: how high it reaches, hat and all
BandArt.COUNT = "Parts" -- of a figure: how many parts it has

type Where = { file: string, field: string, isFigure: boolean }
type Group = { limb: string, live: string?, shapes: { any } }
type Read = { groups: { Group }, rig: string?, top: number? }

local index: { [string]: Where } = {}
for _, band in config.list do
	if band.made then
		for _, member in band.members do
			index["CH_" .. band.model .. "_" .. member.name] =
				{ file = band.id, field = member.name, isFigure = true }
		end
		index[band.item.asset] = { file = band.id, field = "gear", isFigure = false }
		index["SM_Display_" .. band.model] = { file = band.id, field = "display", isFigure = false }
	end
end

local files: { [string]: any } = {}
local read: { [string]: Read } = {}

function BandArt.has(name: string): boolean
	return index[name] ~= nil
end

-- What is written about a model: "@rig" and "@top" on lines of their own, then the shapes in groups, each after a line
-- "#<limb> <what they do by themselves>".
function BandArt.read(name: string): Read
	local known = read[name]
	if known then
		return known
	end
	local where = index[name]
	assert(where, "no such model: " .. name)
	local file = files[where.file]
	if not file then
		file = Art.read(require(folder:WaitForChild(where.file) :: ModuleScript) :: any)
		files[where.file] = file
	end
	local result: Read = { groups = {}, rig = nil, top = nil }
	local limb, live, lines = "", nil :: string?, {} :: { string }
	local function close()
		if #lines > 0 then
			local shapes = Art.shapesIn({ palette = file.palette, text = table.concat(lines, "\n") }, "text")
			table.insert(result.groups, { limb = limb, live = live, shapes = shapes })
			lines = {}
		end
	end
	for line in string.gmatch(file[where.field], "[^\n]+") do
		local mark = string.sub(line, 1, 1)
		if mark == "#" then
			close()
			local name_, what = string.match(line, "^#(%S+)%s*(.*)$")
			limb = name_ or ""
			live = if what ~= "" then what else nil
		elseif mark == "@" then
			local key, value = string.match(line, "^@(%a+) (.+)$")
			if key == "rig" then
				result.rig = value
			elseif key == "top" then
				result.top = tonumber(value)
			end
		else
			table.insert(lines, line)
		end
	end
	close()
	read[name] = result
	return result
end

-- A new model. `picture`: for a card, where what glows has the colour it was given (ui/Neon): "whole", or "bust" for only
-- the head and the chest of somebody.
function BandArt.model(name: string, picture: ("whole" | "bust")?): Model
	local where, data = index[name], BandArt.read(name)
	local model = Instance.new("Model")
	model.Name = name
	local count, lives = 0, false
	for _, group in data.groups do
		if picture ~= "bust" or group.limb == "Head" or group.limb == "UpperTorso" then
			for _, shape in group.shapes do
				local part = Art.part(shape, CFrame.identity, 1, model)
				part.Name = name .. "_" .. (if where.isFigure then group.limb else "Part")
				if not picture and part.Material == Enum.Material.Neon then
					part.Color = Neon.color(part.Color)
				end
				if group.live then
					part:SetAttribute(BandArt.LIVE, group.live)
					lives = true
				end
				count += 1
			end
		end
	end
	if where.isFigure then
		model:SetAttribute(BandArt.RIG, data.rig)
		model:SetAttribute(BandArt.TOP, data.top)
		model:SetAttribute(BandArt.COUNT, count)
	elseif lives then
		model:SetAttribute(BandArt.LIVE, true)
	end
	model.WorldPivot = CFrame.identity
	return model
end

return BandArt
