--!strict
-- Which imported models the client needs itself: the small pictures in the HUD and the plugs on its
-- cables. The server copies exactly these to ReplicatedStorage.UiModels (UiModelService); the HUD draws
-- them in ViewportFrames, so it needs no uploaded images. A missing model only leaves an empty picture.
local archetypes = require("../config/archetypes")
local npcs = require("../config/npcs")
local visuals = require("../config/deviceVisuals")

local UiModels = {}

UiModels.FOLDER = "UiModels"

-- Plug on the end of a cable, by connector (config/portStyles).
UiModels.plugs = {
	XLR = "SM_Plug_XLR",
	TS_QUARTER = "SM_Plug_TS",
	TRS_QUARTER = "SM_Plug_TRS",
	POWER = "SM_Plug_Power",
} :: { [string]: string }

-- Model name of a device, in the look of the first studio (tier 1).
function UiModels.device(defId: string): string?
	local v = (visuals :: any)[defId]
	if not v then
		return nil
	end
	return if v.tiered then v.asset .. "_T1" else v.asset
end

-- Model name of a client NPC by the name the server sends.
function UiModels.npc(name: string, archetypeId: string): string?
	for _, npc in npcs do
		if npc.name == name and npc.archetypeId == archetypeId then
			return "CH_" .. npc.id .. "_" .. npc.name
		end
	end
	return nil
end

function UiModels.isNpc(modelName: string): boolean
	return string.sub(modelName, 1, 3) == "CH_"
end

-- Every model the HUD can ask for.
function UiModels.all(): { string }
	local seen: { [string]: boolean } = {}
	local list: { string } = {}
	local function add(name: string?)
		if name and not seen[name] then
			seen[name] = true
			table.insert(list, name)
		end
	end
	for _, archetype in archetypes do
		for _, item in archetype.items do
			add(UiModels.device(item.defId))
		end
	end
	for _, npc in npcs do
		add(UiModels.npc(npc.name, npc.archetypeId))
	end
	for _, name in UiModels.plugs do
		add(name)
	end
	return list
end

return UiModels
