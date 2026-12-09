--!strict
-- M1 client archetypes (GDD 4.1, D11). Starting values: tune from playtest.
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
		sessionSeconds = 45,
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
		sessionSeconds = 45,
		minReputation = 5,
	},
	{
		-- D11: electric guitar through the amp + one vocal mic; needs the 4-channel mixer.
		id = "garage_duo",
		displayName = "Garage Duo",
		items = {
			{ defId = "mic_dynamic", weight = 2 },
			{ defId = "guitar_basic", weight = 1 },
		},
		targetSignal = 50,
		environmentTarget = 3,
		basePay = 70,
		sessionSeconds = 45,
		minReputation = 12,
	},
}

return archetypes
