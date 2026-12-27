--!strict
-- The sections of the inventory (D63), in the order of its tabs. Each holds what these sections of the Music Store
-- (config/store) sell, so a thing is found under the same name as in the shop.
export type Section = { id: string, name: string, icon: string, accent: string, store: { string } }

local sections: { Section } = {
	{
		id = "instruments",
		name = "Instruments",
		icon = "guitar",
		accent = "#B9844F",
		store = { "guitars", "drums", "keys", "winds", "cities" },
	},
	{ id = "microphones", name = "Mics", icon = "mic", accent = "#2E8C86", store = { "microphones" } },
	{ id = "mixers", name = "Mixers & Amps", icon = "mixer", accent = "#7A75B0", store = { "mixers" } },
	{ id = "speakers", name = "Speakers", icon = "speaker", accent = "#D8C09C", store = { "speakers" } },
	{ id = "power", name = "Power", icon = "plug", accent = "#E9C24A", store = { "cables" } },
	{ id = "decor", name = "Decor", icon = "lamp", accent = "#DE5A3E", store = { "decor" } },
}

return sections
