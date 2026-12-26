--!strict
-- Client archetypes (GDD 4.1, D11, D42). Starting values: tune with tools/pace and playtests.
-- In a band, items are in the order the hints wire them: what fits only one kind of input goes first.
local Types = require("../types")

local archetypes: { Types.Archetype } = {
	{
		id = "solo_acoustic",
		displayName = "Solo Acoustic",
		items = {
			{ defId = "mic_dynamic", weight = 2 },
			{ defId = "guitar_acoustic", weight = 1 },
		},
		targetSignal = 55,
		environmentTarget = 2,
		basePay = 40,
		sessionSeconds = 20,
		minReputation = 0,
	},
	{
		id = "podcast_duo",
		displayName = "Podcast Duo",
		items = {
			{ defId = "mic_dynamic", weight = 1 },
			{ defId = "mic_dynamic", weight = 1 },
		},
		targetSignal = 60,
		environmentTarget = 2,
		basePay = 45,
		sessionSeconds = 20,
		minReputation = 5,
		several = true,
		members = {
			{ at = "mic_dynamic", npcs = { "c07", "c08" } },
			{ at = "mic_dynamic", npcs = { "c06", "c09", "c24" } },
		},
	},
	{
		-- D11: electric guitar + one vocal mic. The 2-channel mixer takes both, the 4-channel mixer wants an amp for
		-- the guitar.
		id = "garage_duo",
		displayName = "Garage Duo",
		items = {
			{ defId = "mic_dynamic", weight = 2 },
			{ defId = "guitar_basic", weight = 1 },
		},
		targetSignal = 50,
		environmentTarget = 3,
		basePay = 70,
		sessionSeconds = 20,
		minReputation = 12,
		several = true,
		members = {
			{ at = "mic_dynamic", npcs = { "c12", "c13", "c14" } },
			{ at = "guitar_basic", npcs = { "c11", "c15", "c16" } },
		},
	},
	{
		id = "punk_trio",
		displayName = "Punk Trio",
		items = {
			{ defId = "drum_kit", weight = 2 },
			{ defId = "mic_dynamic", weight = 2 },
			{ defId = "bass", weight = 1 },
			{ defId = "guitar_basic", weight = 1 },
			{ defId = "guitar_basic", weight = 1 },
		},
		targetSignal = 55,
		environmentTarget = 4,
		basePay = 170,
		sessionSeconds = 20,
		minReputation = 150,
		members = {
			{ at = "mic_dynamic", npcs = { "c16", "c17", "c20" } },
			{ at = "drum_kit", npcs = { "c18" } },
			{ at = "bass", npcs = { "c19" } },
		},
	},
	{
		id = "cover_band",
		displayName = "Cover Band",
		items = {
			{ defId = "drum_kit", weight = 2 },
			{ defId = "mic_dynamic", weight = 2 },
			{ defId = "mic_dynamic", weight = 1 },
			{ defId = "keyboard", weight = 1 },
			{ defId = "bass", weight = 1 },
			{ defId = "guitar_basic", weight = 1 },
		},
		targetSignal = 58,
		environmentTarget = 5,
		basePay = 200,
		sessionSeconds = 20,
		minReputation = 250,
		members = {
			{ at = "mic_dynamic", npcs = { "c21", "c24" } },
			{ at = "keyboard", npcs = { "c22" } },
			{ at = "drum_kit", npcs = { "c23" } },
			{ at = "bass", npcs = { "c25" } },
		},
	},
	{
		id = "metal_four",
		displayName = "Metal Four-piece",
		items = {
			{ defId = "drum_kit", weight = 2 },
			{ defId = "mic_dynamic", weight = 2 },
			{ defId = "bass", weight = 1 },
			{ defId = "guitar_basic", weight = 1 },
			{ defId = "guitar_basic", weight = 1 },
		},
		targetSignal = 60,
		environmentTarget = 4,
		basePay = 230,
		sessionSeconds = 20,
		minReputation = 400,
		members = {
			{ at = "mic_dynamic", npcs = { "c37" } },
			{ at = "guitar_basic", npcs = { "c35" } },
			{ at = "drum_kit", npcs = { "c36" } },
			{ at = "bass", npcs = { "c19", "c25" } },
		},
	},
	{
		id = "synth_duo",
		displayName = "Synth Duo",
		items = {
			{ defId = "synth", weight = 2 },
			{ defId = "controller", weight = 1 },
			{ defId = "mic_dynamic", weight = 1 },
		},
		targetSignal = 58,
		environmentTarget = 3,
		basePay = 140,
		sessionSeconds = 20,
		minReputation = 60,
		members = {
			{ at = "synth", npcs = { "c26", "c29" } },
			{ at = "controller", npcs = { "c27", "c30", "c28" } },
		},
	},
	{
		id = "jazz_quartet",
		displayName = "Jazz Quartet",
		items = {
			{ defId = "piano", weight = 2 },
			{ defId = "mic_condenser", weight = 2 },
			{ defId = "drum_kit", weight = 1 },
			{ defId = "bass", weight = 1 },
		},
		targetSignal = 64,
		environmentTarget = 6,
		basePay = 290,
		sessionSeconds = 20,
		minReputation = 320,
		members = {
			{ at = "mic_condenser", npcs = { "c32", "c31" } },
			{ at = "piano", npcs = { "c34" } },
			{ at = "bass", npcs = { "c33" } },
			{ at = "drum_kit", npcs = { "c23", "c36" } },
		},
	},
	{
		-- D57: the violin and the saxophone, which are only sold for Cash.
		id = "string_duo",
		displayName = "String Duo",
		items = {
			{ defId = "violin_club", weight = 2 },
			{ defId = "guitar_acoustic", weight = 1 },
		},
		targetSignal = 60,
		environmentTarget = 4,
		basePay = 110,
		sessionSeconds = 20,
		minReputation = 90,
		members = {
			{ at = "violin_club", npcs = { "c41" } },
			{ at = "guitar_acoustic", npcs = { "c42" } },
		},
	},
	{
		id = "sax_trio",
		displayName = "Sax Trio",
		items = {
			{ defId = "piano", weight = 1 },
			{ defId = "sax_club", weight = 2 },
			{ defId = "bass", weight = 1 },
		},
		targetSignal = 62,
		environmentTarget = 5,
		basePay = 270,
		sessionSeconds = 20,
		minReputation = 300,
		members = {
			{ at = "sax_club", npcs = { "c43" } },
			{ at = "piano", npcs = { "c34" } },
			{ at = "bass", npcs = { "c33" } },
		},
	},
	{
		-- The VIPs (GDD 4.1): little gear, but it has to sound great.
		id = "pop_group",
		displayName = "Pop Group",
		items = {
			{ defId = "keyboard", weight = 1 },
			{ defId = "backing_player", weight = 1 },
			{ defId = "mic_dynamic", weight = 2 },
			{ defId = "mic_dynamic", weight = 1 },
			{ defId = "mic_dynamic", weight = 1 },
			{ defId = "mic_dynamic", weight = 1 },
		},
		targetSignal = 78,
		environmentTarget = 8,
		basePay = 650,
		sessionSeconds = 20,
		minReputation = 700,
		members = {
			{ at = "mic_dynamic", npcs = { "c38" } },
			{ at = "mic_dynamic", npcs = { "c39" } },
			{ at = "mic_dynamic", npcs = { "c40" } },
			{ at = "keyboard", npcs = { "c22" } },
		},
	},
}

return archetypes
