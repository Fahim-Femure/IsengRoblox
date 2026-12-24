--!strict
-- Studios (GDD 5.2, D25 sizes). Gear stands anywhere inside (D36, studio/Layout). Starting values:
-- tune in the greybox.
local Types = require("../types")

local studios: { Types.StudioDef } = {
	{
		id = "garage_booth",
		displayName = "Garage Booth",
		short = "Garage",
		stage = 1,
		price = 0,
		minReputation = 0,
		size = { 24, 24 },
		guide = "solo_acoustic",
	},
	{
		id = "practice_room",
		displayName = "Practice Room",
		short = "Practice",
		stage = 2,
		price = 1200,
		minReputation = 10,
		size = { 28, 24 },
		guide = "garage_duo",
	},
	{
		id = "band_room",
		displayName = "Band Room",
		short = "Band",
		stage = 3,
		price = 6000,
		minReputation = 150,
		size = { 32, 28 },
		guide = "punk_trio",
	},
	{
		id = "recording_studio",
		displayName = "Recording Studio",
		short = "Record",
		stage = 4,
		price = 25000,
		minReputation = 700,
		size = { 40, 32 },
		guide = "pop_group",
		control = 12,
		pay = 1.2,
		walls = { { 0.6, 12, 14, 12.5 }, { 26, 12, 39.4, 12.5 } },
	},
	{
		id = "pro_studio",
		displayName = "Pro Studio",
		short = "Pro",
		stage = 5,
		price = 90000,
		minReputation = 1500,
		size = { 48, 36 },
		guide = "pop_group",
		control = 13,
		pay = 1.5,
		walls = { { 0.6, 13, 17, 13.5 }, { 31, 13, 47.4, 13.5 } },
	},
}

return studios
