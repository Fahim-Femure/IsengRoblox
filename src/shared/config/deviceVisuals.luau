--!strict
-- Look of each placeable item. `size` (studs) is the block used for taps, reach and collision; it
-- matches the model at `scale` and is what shows if the model is not imported. `asset` is the model
-- name in the Assets folder; with `tiered` the studio's stage is added (SM_Amp_Basic_T1, D8).
-- Models are enlarged (D31): at the size of a real amp or mixer the plugs are too small to tap.
local furnishings = require("./furnishings")
local instruments = require("./instruments")

export type Visual = {
	size: { number },
	elevation: number, -- on a desk this high; 0 = on the floor
	color: { number },
	asset: string,
	scale: number,
	tiered: boolean?,
	fromTier: number?, -- its first look, for gear that comes with a later studio (D11)
	prop: string?, -- ui/StoreProps: how it looks until its model is imported. Built at `size`, so `scale` is 1
	stand: string?, -- second model below the main one (the mic's stand), same scale
	standHeight: number?, -- height of the main model's pivot on that stand, before scaling
	wall: boolean?, -- hangs on the nearest wall
	flat: boolean?, -- lies on the floor under everything else
	turned: boolean?, -- its front looks away from its sockets, at whoever plays it
	made: boolean?, -- built from parts by every screen that needs a picture of it (ui/Instruments)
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
	-- Band Room gear (D42). No models yet: set `scale` when they are imported.
	drum_kit = {
		size = { 6.8, 4.5, 3.4 },
		elevation = 0,
		color = { 0x45, 0x43, 0x4A },
		asset = "SM_DrumKit",
		tiered = true,
		fromTier = 3,
		prop = "drums",
		scale = 1,
	},
	bass = {
		size = { 1.8, 5.2, 0.8 },
		elevation = 0,
		color = { 0x2E, 0x8C, 0x86 },
		asset = "SM_Bass",
		tiered = true,
		fromTier = 3,
		prop = "bass",
		scale = 1,
	},
	keyboard = {
		size = { 4.4, 3, 1.4 },
		elevation = 0,
		color = { 0x45, 0x43, 0x4A },
		asset = "SM_Keyboard",
		tiered = true,
		fromTier = 3,
		prop = "keys",
		scale = 1,
	},
	mixer_8ch = {
		size = { 5.8, 0.9, 2.4 },
		elevation = 2.5,
		color = { 0x5C, 0x62, 0x6B },
		asset = "SM_Mixer_8ch",
		tiered = true,
		fromTier = 3,
		prop = "mixer8",
		scale = 1,
	},
	power_strip_6 = {
		size = { 5.6, 0.5, 0.9 },
		elevation = 0,
		color = { 0xE8, 0xE4, 0xDA },
		asset = "SM_PowerStrip_6",
		tiered = true,
		fromTier = 3,
		prop = "strip6",
		scale = 1,
	},
	-- Wave C (D43), without models as well.
	mic_broadcast = {
		size = { 1.4, 5.4, 1.4 },
		elevation = 0,
		color = { 0x2B, 0x2A, 0x2E },
		asset = "SM_Mic_Broadcast",
		tiered = true,
		fromTier = 3,
		prop = "broadcast",
		scale = 1,
	},
	mic_condenser = {
		size = { 1.4, 5.8, 1.4 },
		elevation = 0,
		color = { 0xBD, 0xB8, 0xB1 },
		asset = "SM_Mic_Condenser",
		tiered = true,
		fromTier = 3,
		prop = "condenser",
		scale = 1,
	},
	synth = {
		size = { 3.6, 3.3, 1.5 },
		elevation = 0,
		color = { 0x3D, 0x3A, 0x5A },
		asset = "SM_Synth",
		tiered = true,
		fromTier = 3,
		prop = "synth",
		scale = 1,
	},
	controller = {
		size = { 2.4, 3, 1.5 },
		elevation = 0,
		color = { 0x45, 0x43, 0x4A },
		asset = "SM_Controller",
		tiered = true,
		fromTier = 3,
		prop = "pads",
		scale = 1,
	},
	piano = {
		size = { 5, 4.2, 2.2 },
		elevation = 0,
		color = { 0x6F, 0x44, 0x29 },
		asset = "SM_Piano",
		tiered = true,
		fromTier = 3,
		prop = "piano",
		scale = 1,
	},
	-- Wave D (D44), without models as well.
	monitor = {
		size = { 2, 4.6, 1.8 },
		elevation = 0,
		color = { 0x2B, 0x2A, 0x2E },
		asset = "SM_Monitor",
		tiered = true,
		fromTier = 4,
		prop = "monitor",
		scale = 1,
	},
	mixer_16ch = {
		size = { 9, 1.1, 2.8 },
		elevation = 2.5,
		color = { 0x2B, 0x2A, 0x2E },
		asset = "SM_Mixer_16ch",
		tiered = true,
		fromTier = 4,
		prop = "console",
		scale = 1,
	},
	backing_player = {
		size = { 2.2, 3.2, 1.5 },
		elevation = 0,
		color = { 0x2E, 0x8C, 0x86 },
		asset = "SM_BackingPlayer",
		tiered = true,
		fromTier = 4,
		prop = "backing",
		scale = 1,
	},
	patch_panel = {
		size = { 3.6, 2.2, 1.4 },
		elevation = 0,
		color = { 0x45, 0x43, 0x4A },
		asset = "SM_PatchPanel",
		tiered = true,
		fromTier = 5,
		prop = "patch",
		scale = 1,
	},
	-- Acoustic treatment (D44).
	bass_trap = {
		size = { 1.8, 6.5, 1.8 },
		elevation = 0,
		color = { 0x3D, 0x3A, 0x5A },
		asset = "SM_Decor_BassTrap",
		prop = "trap",
		scale = 1,
	},
	diffuser = {
		size = { 4, 2.6, 0.4 },
		elevation = 4,
		color = { 0xB9, 0x84, 0x4F },
		asset = "SM_Decor_Diffuser",
		prop = "diffuser",
		scale = 1,
		wall = true,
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

-- "guitar_club" -> "SM_Guitar_Club": the name a mesh for it would have.
local function assetOf(id: string): string
	local kind, level = string.match(id, "^(%l+)_(%l+)$")
	local function capital(word: string?): string
		return string.upper(string.sub(word or "", 1, 1)) .. string.sub(word or "", 2)
	end
	return "SM_" .. capital(kind) .. "_" .. capital(level)
end
for _, item in instruments.list do
	visuals[item.id] = {
		size = item.size,
		elevation = 0,
		color = { 0x45, 0x43, 0x4A },
		asset = assetOf(item.id),
		scale = 1,
		prop = item.id,
		turned = instruments.kindOf[item.kind].turned,
		made = true,
	}
end

for _, item in furnishings.list do
	visuals[item.id] = {
		size = item.size,
		elevation = item.hangs or 0,
		color = { 0x6F, 0x44, 0x29 },
		asset = assetOf(item.id),
		scale = 1,
		prop = item.id,
		wall = if item.hangs then true else nil,
		flat = item.flat,
		made = true,
	}
end

return visuals
