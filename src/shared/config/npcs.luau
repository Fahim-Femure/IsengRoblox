--!strict
-- Regular client NPCs for the M1 archetypes (D28; source: art/concept/common/ROSTER_COMMON.md,
-- c01-c15). Shown as the model CH_<id>_<name> from the Assets folder (D31); the colours are for the
-- plain rig used when that model is not imported: torso/arms = top, legs = bottom, head = skin.
export type NpcDef = {
	id: string,
	name: string,
	archetypeId: string,
	skin: string, -- hex, COMMON_SKIN_TONES S1-S6
	top: string, -- hex, from T_Palette_512
	bottom: string,
}

local npcs: { NpcDef } = {
	{
		id = "c01",
		name = "Ava",
		archetypeId = "solo_acoustic",
		skin = "#F1D3BD",
		top = "#B9844F",
		bottom = "#45434A",
	},
	{
		id = "c02",
		name = "Milo",
		archetypeId = "solo_acoustic",
		skin = "#E2B796",
		top = "#6F4429",
		bottom = "#45434A",
	},
	{
		id = "c03",
		name = "Nora",
		archetypeId = "solo_acoustic",
		skin = "#C99872",
		top = "#2E8C86",
		bottom = "#2E8C86",
	},
	{
		id = "c04",
		name = "Felix",
		archetypeId = "solo_acoustic",
		skin = "#A87752",
		top = "#45434A",
		bottom = "#45434A",
	},
	{
		id = "c05",
		name = "Clara",
		archetypeId = "solo_acoustic",
		skin = "#7E573B",
		top = "#FAF6EF",
		bottom = "#45434A",
	},
	{
		id = "c06",
		name = "Owen",
		archetypeId = "podcast_duo",
		skin = "#5B3D2A",
		top = "#6E6A74",
		bottom = "#45434A",
	},
	{
		id = "c07",
		name = "Maya",
		archetypeId = "podcast_duo",
		skin = "#F1D3BD",
		top = "#3D3A5A",
		bottom = "#45434A",
	},
	{
		id = "c08",
		name = "Hugo",
		archetypeId = "podcast_duo",
		skin = "#E2B796",
		top = "#2B2A2E",
		bottom = "#45434A",
	},
	{
		id = "c09",
		name = "Lucy",
		archetypeId = "podcast_duo",
		skin = "#C99872",
		top = "#45434A",
		bottom = "#45434A",
	},
	{
		id = "c10",
		name = "Omar",
		archetypeId = "podcast_duo",
		skin = "#A87752",
		top = "#BDB8B1",
		bottom = "#6E6A74",
	},
	{
		id = "c11",
		name = "Eli",
		archetypeId = "garage_duo",
		skin = "#7E573B",
		top = "#A55642",
		bottom = "#45434A",
	},
	{
		id = "c12",
		name = "Sofia",
		archetypeId = "garage_duo",
		skin = "#5B3D2A",
		top = "#DE5A3E",
		bottom = "#45434A",
	},
	{
		id = "c13",
		name = "Jonah",
		archetypeId = "garage_duo",
		skin = "#F1D3BD",
		top = "#2B2A2E",
		bottom = "#45434A",
	},
	{
		id = "c14",
		name = "Ines",
		archetypeId = "garage_duo",
		skin = "#E2B796",
		top = "#2E8C86",
		bottom = "#B9844F",
	},
	{
		id = "c15",
		name = "Mateo",
		archetypeId = "garage_duo",
		skin = "#C99872",
		top = "#6F4429",
		bottom = "#6F4429",
	},
}

return npcs
