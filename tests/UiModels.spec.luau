-- The HUD's model pictures: every device a client can ask for and every NPC has a model name.
local UiModels = require("../src/shared/ui/UiModels")
local archetypes = require("../src/shared/config/archetypes")
local npcs = require("../src/shared/config/npcs")
local shop = require("../src/shared/config/shop")

return function(T)
	T.describe("UiModels", function()
		T.it("uses the tier 1 look for devices", function()
			T.eq(UiModels.device("mic_dynamic"), "SM_Mic_Dynamic_T1")
			T.eq(UiModels.device("poster_band"), "SM_Decor_Poster")
			T.eq(UiModels.device("nope"), nil)
			T.eq(UiModels.device("mic_dynamic", 2), "SM_Mic_Dynamic_T2")
			T.eq(UiModels.device("poster_band", 2), "SM_Decor_Poster")
			T.eq(UiModels.device("drum_kit"), "SM_DrumKit_T3", "comes with the third studio")
			T.eq(UiModels.device("drum_kit", 4), "SM_DrumKit_T4")
			T.eq(UiModels.propOf("SM_DrumKit_T3"), "drums")
			T.eq(UiModels.propOf("SM_Mic_Dynamic_T1"), nil)
			T.eq(#UiModels.desks(2.9), 1)
			T.eq(#UiModels.desks(5.8), 2)
			T.eq(UiModels.device("guitar_club", 2), "SM_Guitar_Club", "the same in every studio")
			T.eq(UiModels.propOf("SM_Guitar_Club"), "guitar_club", "and every screen makes it itself")
			T.eq(UiModels.plugOf("xlr_premium"), "SM_Plug_XLR")
			T.eq(UiModels.plugOf("nope"), nil)
		end)

		T.it("finds an NPC by the name and archetype the server sends", function()
			T.eq(UiModels.npc("Ava", "solo_acoustic"), "CH_c01_Ava")
			T.eq(UiModels.npc("Ava", "podcast_duo"), nil)
			T.eq(UiModels.npc("Client", "solo_acoustic"), nil)
		end)

		T.it("lists every required device and NPC exactly once", function()
			local count: { [string]: number } = {}
			for _, name in UiModels.all() do
				count[name] = (count[name] or 0) + 1
			end
			for _, archetype in archetypes do
				for _, item in archetype.items do
					local name = UiModels.device(item.defId)
					T.eq(name and count[name], if UiModels.isMade(item.defId) then nil else 1, item.defId)
				end
			end
			for _, npc in npcs do
				local name = UiModels.npc(npc.name, npc.archetypeId)
				T.eq(name and count[name], 1, npc.name)
				T.truthy(name and UiModels.isNpc(name), npc.name)
			end
		end)

		T.it("has everything the shop sells, with what it stands on", function()
			local listed = UiModels.all()
			for _, item in shop do
				if item.kind == "device" or item.kind == "decor" then
					local there = table.find(listed, UiModels.device(item.refId) or "") ~= nil
					T.eq(there, not UiModels.isMade(item.refId), item.refId)
				end
			end
			T.eq(UiModels.stand("mic_dynamic"), "SM_MicStand_T1")
			T.eq(UiModels.stand("amp_basic"), nil)
			T.truthy(table.find(listed, "SM_MicStand_T1"))
			T.truthy(table.find(listed, UiModels.DESK))
		end)

		T.it("lists the pictures on the Clients and Shop keys", function()
			local listed = UiModels.all()
			T.truthy(table.find(listed, UiModels.npc("Owen", "podcast_duo") or ""))
			T.truthy(table.find(listed, UiModels.device("guitar_acoustic") or ""))
		end)
	end)
end
