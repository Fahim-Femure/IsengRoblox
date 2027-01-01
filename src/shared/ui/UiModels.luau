--!strict
-- Which imported models the client needs itself: the small pictures in the HUD, the gear the player is
-- placing, and the plugs on cables. The server copies exactly these to ReplicatedStorage.UiModels (UiModelService); the HUD draws
-- them in ViewportFrames, so it needs no uploaded images. A missing model only leaves an empty picture.
local Bands = require("../clients/Bands")
local archetypes = require("../config/archetypes")
local bands = require("../config/bands")
local cables = require("../config/cables")
local npcs = require("../config/npcs")
local shop = require("../config/shop")
local staff = require("../config/staff")
local visuals = require("../config/deviceVisuals")

local UiModels = {}

UiModels.FOLDER = "UiModels"

local DESK_WIDTH = 3 -- studs, on the scale it has under a mixer (studio/Layout.DESK)

-- Plug on the end of a cable, by connector (config/portStyles).
UiModels.plugs = {
	XLR = "SM_Plug_XLR",
	TS_QUARTER = "SM_Plug_TS",
	TRS_QUARTER = "SM_Plug_TRS",
	POWER = "SM_Plug_Power",
} :: { [string]: string }

-- Model name of a device in the look of a studio stage (D8). Without `tier`: the first studio's. The
-- Music Store sells everything new, in the look of the second.
function UiModels.device(defId: string, tier: number?): string?
	local v = (visuals :: any)[defId]
	if not v then
		return nil
	end
	return if v.tiered then v.asset .. "_T" .. math.max(tier or 1, v.fromTier or 1) else v.asset
end

-- What to show for a model that is not imported yet: a name for ui/StoreProps (deviceVisuals `prop`).
function UiModels.propOf(modelName: string): string?
	for _, v in visuals :: any do
		if v.prop and (modelName == v.asset or string.match(modelName, "^(.-)_T%d$") == v.asset) then
			return v.prop
		end
	end
	return nil
end

-- Model name of the plug on a cable.
function UiModels.plugOf(cableId: string): string?
	for _, cable in cables do
		if cable.id == cableId then
			return UiModels.plugs[cable.connectorA]
		end
	end
	return nil
end

-- Model name of the stand below a device (a mic's), in the same look.
function UiModels.stand(defId: string): string?
	local v = (visuals :: any)[defId]
	return if v and v.stand then v.stand .. "_T1" else nil
end

-- The desk under a mixer, and its height at scale 1.
UiModels.DESK = "SM_Rack_Slot_T1"
UiModels.DESK_HEIGHT = 2.42

-- Where the desks stand under something this wide, from its middle: side by side if it takes two.
function UiModels.desks(width: number): { number }
	local count = math.max(1, math.round(width / DESK_WIDTH))
	local list = {}
	for i = 1, count do
		table.insert(list, (i - (count + 1) / 2) * DESK_WIDTH)
	end
	return list
end

-- Model name of a kind of studio (config/studios), as it stands on the plot.
function UiModels.studio(typeId: string): string
	return "ST_" .. typeId
end

-- Model name of a client NPC by the name the server sends.
function UiModels.npc(name: string, archetypeId: string): string?
	for _, npc in npcs do
		if npc.name == name and npc.archetypeId == archetypeId then
			return npc.model or "CH_" .. npc.id .. "_" .. npc.name
		end
	end
	for _, npc in Bands.npcs do
		if npc.name == name and npc.archetypeId == archetypeId then
			return npc.model
		end
	end
	return nil
end

-- Model name of the gear a special band sells.
function UiModels.gear(bandId: string): string?
	for _, band in bands.list do
		if band.id == bandId then
			return band.item.asset
		end
	end
	return nil
end

-- Model name of a client of this kind; of a band, one who speaks for it.
function UiModels.speaker(archetypeId: string): string?
	for _, archetype in archetypes do
		if archetype.id == archetypeId then
			local first = if archetype.members then archetype.members[1].npcs[1] else nil
			for _, npc in npcs do
				if npc.archetypeId == archetypeId and (first == nil or npc.id == first) then
					return npc.model or "CH_" .. npc.id .. "_" .. npc.name
				end
			end
		end
	end
	return nil
end

-- Model name of somebody who works for the player (config/staff).
function UiModels.staff(staffId: string): string?
	for _, person in staff do
		if person.id == staffId then
			return "CH_" .. person.npc.id .. "_" .. person.npc.name
		end
	end
	return nil
end

function UiModels.isNpc(modelName: string): boolean
	return string.sub(modelName, 1, 3) == "CH_"
end

-- Whether a screen builds this one itself instead of taking a copy (deviceVisuals `made`).
function UiModels.isMade(defId: string): boolean
	local v = (visuals :: any)[defId]
	return v ~= nil and v.made == true
end

-- Every model the client can ask for, without those it makes itself (instruments for Cash, and bands out of plain parts:
-- ui/BandArt).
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
			if not UiModels.isMade(item.defId) then
				add(UiModels.device(item.defId))
			end
		end
	end
	for _, item in shop do
		if (item.kind == "device" or item.kind == "decor") and not UiModels.isMade(item.refId) then
			add(UiModels.device(item.refId))
			add(UiModels.device(item.refId, 2))
			add(UiModels.stand(item.refId))
		end
	end
	add(UiModels.DESK)
	for _, npc in npcs do
		add(UiModels.npc(npc.name, npc.archetypeId))
	end
	local spoken: { [string]: boolean } = {}
	for _, band in bands.list do
		spoken[band.id] = band.made
	end
	for _, npc in Bands.npcs do -- the first of each band speaks for it
		if not spoken[npc.archetypeId] then
			spoken[npc.archetypeId] = true
			add(npc.model)
		end
	end
	for _, band in bands.list do
		if not band.made then
			add(band.item.asset)
		end
	end
	for _, person in staff do
		add(UiModels.staff(person.id))
	end
	for _, name in UiModels.plugs do
		add(name)
	end
	return list
end

return UiModels
