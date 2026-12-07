--!strict
-- M0 dummy client. Weights: vocal sources count more (GDD 3.4).
local Types = require("../types")

local clients: { Types.ClientRequirement } = {
	{
		id = "solo_acoustic_dummy",
		displayName = "Solo Acoustic (dummy)",
		items = {
			{ defId = "mic_dynamic", weight = 2 },
			{ defId = "guitar_basic", weight = 1 },
		},
	},
}

return clients
