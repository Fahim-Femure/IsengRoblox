--!strict
-- What a studio can be known for (GDD 5.3, M2 K6, D43), chosen per studio. Clients who like the style pay
-- more there and bring one more change; everyone else plays as before. Starting values: tune with
-- tools/pace.
local Types = require("../types")

local list: { Types.StyleDef } = {
	{
		id = "rock",
		displayName = "Rock",
		accent = "#DE5A3E",
		icon = "guitar",
		likes = { "garage_duo", "punk_trio", "cover_band", "metal_four", "organ_trio" },
		pay = 1.3,
		text = { "From garage, punk, cover, metal, organ.", "Their signal goal is 8 lower." },
		targetSignal = -8,
	},
	{
		id = "acoustic",
		displayName = "Acoustic",
		accent = "#B9844F",
		icon = "lamp",
		likes = { "solo_acoustic", "string_duo", "sax_trio", "jazz_quartet", "vibes_duo" },
		pay = 1.4,
		text = { "From solo, strings, sax, jazz, vibes.", "They need 2 comfort less." },
		environmentTarget = -2,
	},
	{
		id = "electronic",
		displayName = "Electronic",
		accent = "#2E8C86",
		icon = "mixer",
		likes = { "synth_duo", "pop_group", "theremin_duo", "keytar_duo" },
		pay = 1.4,
		text = { "From synth, pop, theremin, keytar.", "+2% more for each point above their goal." },
		overshoot = { perPoint = 0.02, max = 0.2 },
	},
	{
		id = "podcast",
		displayName = "Podcast",
		accent = "#E9C24A",
		icon = "mic",
		likes = { "podcast_duo" },
		pay = 1.5,
		text = { "From podcasts.", "Their sessions are 30% shorter." },
		sessionSeconds = 0.7,
	},
}

return {
	list = list,
	unlockStage = 3, -- they open with this studio
	-- The first choice is free. Another one costs a share of the studio's price, and at least this much, which grows
	-- with the player (economy/Scale).
	switchShare = 0.2,
	switchMin = 80,
	-- How much likelier a client is to come if one of the studios is known for their music.
	draw = 2,
}
