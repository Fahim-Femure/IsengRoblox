--!strict
-- Greybox look of each placeable item (M1). Studs; colours {r, g, b}. Final meshes replace this (ART.md).
export type Visual = { size: { number }, elevation: number, color: { number } }

local visuals: { [string]: Visual } = {
	mic_dynamic = { size = { 1.2, 5.5, 1.2 }, elevation = 0, color = { 0x3A, 0x3A, 0x40 } },
	guitar_basic = { size = { 1.6, 4, 0.6 }, elevation = 0, color = { 0x9C, 0x5B, 0x2E } },
	guitar_acoustic = { size = { 1.8, 4.2, 0.8 }, elevation = 0, color = { 0xC9, 0x8E, 0x55 } },
	amp_basic = { size = { 4, 3.5, 2 }, elevation = 0, color = { 0x2B, 0x2A, 0x2E } },
	mixer_2ch = { size = { 4, 1.2, 2.4 }, elevation = 2.5, color = { 0x6E, 0x74, 0x7C } },
	mixer_4ch = { size = { 7, 1.4, 3 }, elevation = 2.5, color = { 0x5C, 0x62, 0x6B } },
	speaker_small = { size = { 2.6, 4, 2.4 }, elevation = 0, color = { 0x1E, 0x1E, 0x22 } },
	power_strip_4 = { size = { 6, 0.8, 1.4 }, elevation = 0, color = { 0xE8, 0xE4, 0xDA } },
	poster_band = { size = { 3, 4, 0.2 }, elevation = 3, color = { 0xD9, 0x4A, 0x3A } },
	rug_round = { size = { 6, 0.2, 6 }, elevation = 0, color = { 0x7B, 0x4B, 0x8C } },
	lamp_floor = { size = { 1, 6, 1 }, elevation = 0, color = { 0xE8, 0xB0, 0x3A } },
}

return visuals
