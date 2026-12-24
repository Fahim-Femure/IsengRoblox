--!strict
-- Look of each placeable item. `size` (studs) is the block used for taps, reach and collision; it
-- matches the model at `scale` and is what shows if the model is not imported. `asset` is the model
-- name in the Assets folder; with `tiered` the studio's stage is added (SM_Amp_Basic_T1, D8).
-- Models are enlarged (D31): at the size of a real amp or mixer the plugs are too small to tap.
export type Visual = {
	size: { number },
	elevation: number, -- on a desk this high; 0 = on the floor
	color: { number },
	asset: string,
	scale: number,
	tiered: boolean?,
	stand: string?, -- second model below the main one (the mic's stand), same scale
	standHeight: number?, -- height of the main model's pivot on that stand, before scaling
	wall: boolean?, -- hangs on the nearest wall
	flat: boolean?, -- lies on the floor under everything else
}

local visuals: { [string]: Visual } = {
	mic_dynamic = {
		size = { 1.4, 5.6, 1.4 },
		elevation = 0,
		color = { 0x3A, 0x3A, 0x40 },
		asset = "SM_Mic_Dynamic",
		tiered = true,
		scale = 1.25,
		stand = "SM_MicStand",
		standHeight = 3.66,
	},
	guitar_basic = {
		size = { 1.6, 4.3, 0.6 },
		elevation = 0,
		color = { 0x9C, 0x5B, 0x2E },
		asset = "SM_Guitar_SStyle",
		tiered = true,
		scale = 1.5,
	},
	guitar_acoustic = {
		size = { 1.9, 4.1, 0.6 },
		elevation = 0,
		color = { 0xC9, 0x8E, 0x55 },
		asset = "SM_Guitar_Acoustic",
		tiered = true,
		scale = 1.5,
	},
	amp_basic = {
		size = { 3.5, 3, 1.9 },
		elevation = 0,
		color = { 0x2B, 0x2A, 0x2E },
		asset = "SM_Amp_Basic",
		tiered = true,
		scale = 1.7,
	},
	mixer_2ch = {
		size = { 2.1, 0.6, 1.7 },
		elevation = 2.5,
		color = { 0x6E, 0x74, 0x7C },
		asset = "SM_Mixer_2ch",
		tiered = true,
		scale = 2.3,
	},
	mixer_4ch = {
		size = { 2.9, 0.7, 2 },
		elevation = 2.5,
		color = { 0x5C, 0x62, 0x6B },
		asset = "SM_Mixer_4ch",
		tiered = true,
		scale = 1.8,
	},
	speaker_small = {
		size = { 2, 3.1, 1.7 },
		elevation = 0,
		color = { 0x1E, 0x1E, 0x22 },
		asset = "SM_Speaker_Small",
		tiered = true,
		scale = 2.2,
	},
	power_strip_4 = {
		size = { 4, 0.5, 0.9 },
		elevation = 0,
		color = { 0xE8, 0xE4, 0xDA },
		asset = "SM_PowerStrip_4",
		tiered = true,
		scale = 2.4,
	},
	poster_band = {
		size = { 2.3, 3.2, 0.2 },
		elevation = 3,
		color = { 0xD9, 0x4A, 0x3A },
		asset = "SM_Decor_Poster",
		scale = 1.5,
		wall = true,
	},
	rug_round = {
		size = { 6, 0.2, 4.5 },
		elevation = 0,
		color = { 0x7B, 0x4B, 0x8C },
		asset = "SM_Decor_Rug",
		scale = 1.5,
		flat = true,
	},
	lamp_floor = {
		size = { 1.4, 5.5, 1.4 },
		elevation = 0,
		color = { 0xE8, 0xB0, 0x3A },
		asset = "SM_Decor_FloorLamp",
		scale = 1.6,
	},
}

return visuals
