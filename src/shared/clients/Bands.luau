--!strict
-- The special bands (config/bands) as clients: each is made from the kind of client it plays like, so the
-- line, the studios, the cables and the pay treat it as one of them.
local Types = require("../types")
local archetypes = require("../config/archetypes")
local config = require("../config/bands")

local Bands = {}

-- Everybody who can be a client, by id: the ordinary kinds and the bands.
Bands.directory = {} :: { [string]: Types.Archetype }
Bands.list = {} :: { Types.Archetype }

export type Npc = {
	id: string,
	name: string,
	archetypeId: string,
	model: string,
	skin: string, -- the colours are for the plain rig used when the model is not imported
	top: string,
	bottom: string,
}
Bands.npcs = {} :: { Npc }

local gradeById: { [string]: config.Grade } = {}
local gradeOfBand: { [string]: config.Grade } = {}

for _, archetype in archetypes do
	Bands.directory[archetype.id] = archetype
end
for _, grade in config.grades do
	gradeById[grade.id] = grade
end
for _, band in config.list do
	local grade = gradeById[band.grade]
	local base = Bands.directory[band.base]
	local archetype = table.clone(base)
	archetype.id = band.id
	archetype.displayName = band.name
	archetype.base = base.id
	archetype.basePay = math.floor(math.max(base.basePay, grade.minPay) * grade.pay + 0.5)
	archetype.minReputation = 0
	local members: { Types.Member } = {}
	for _, member in band.members do
		local npcId = band.id .. "_" .. string.lower(member.name)
		table.insert(members, { at = member.at, npcs = { npcId } })
		table.insert(Bands.npcs, {
			id = npcId,
			name = member.name,
			archetypeId = band.id,
			model = "CH_" .. band.model .. "_" .. member.name,
			skin = "#9A948C",
			top = grade.color,
			bottom = "#2B2A2E",
		})
	end
	archetype.members = members
	Bands.directory[band.id] = archetype
	table.insert(Bands.list, archetype)
	gradeOfBand[band.id] = grade
end

-- The grade of a band, nil for ordinary clients.
function Bands.gradeOf(archetypeId: string): config.Grade?
	return gradeOfBand[archetypeId]
end

-- The name of a band.
function Bands.nameOf(bandId: string): string
	local band = Bands.directory[bandId]
	return if band then band.displayName else bandId
end

-- The name of the gear a band sells.
function Bands.gearName(bandId: string): string
	for _, band in config.list do
		if band.id == bandId then
			return band.name .. " " .. band.item.word
		end
	end
	return bandId
end

-- Model name of the gear a band sells, on its pedestal.
function Bands.displayOf(bandId: string): string
	for _, band in config.list do
		if band.id == bandId then
			return "SM_Display_" .. band.model
		end
	end
	return "SM_Display_Pedestal"
end

-- The ordinary kind of client this one is, or plays like.
function Bands.kindOf(archetype: Types.Archetype): string
	return archetype.base or archetype.id
end

return Bands
