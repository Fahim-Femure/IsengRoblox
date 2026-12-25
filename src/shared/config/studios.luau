--!strict
-- The kinds of studio (GDD 5.2, D25 sizes, D54). A player builds as many of each as fit on their plot, in any order.
-- `price` is for the first one of a kind; the next cost `again`, and `growth` times more each. Gear stands
-- anywhere inside (D36, studio/Layout).
local Types = require("../types")

local studios: { Types.StudioDef } = {
	{
		id = "garage_booth",
		displayName = "Garage Booth",
		short = "Garage",
		stage = 1,
		price = 0,
		again = 250,
		growth = 1.6,
		size = { 24, 24 },
		guide = "solo_acoustic",
	},
	{
		id = "practice_room",
		displayName = "Practice Room",
		short = "Practice",
		stage = 2,
		price = 400,
		again = 1500,
		growth = 1.6,
		pay = 5,
		size = { 28, 24 },
		guide = "garage_duo",
	},
	{
		id = "band_room",
		displayName = "Band Room",
		short = "Band",
		stage = 3,
		price = 16000,
		again = 36000,
		growth = 1.6,
		pay = 40,
		size = { 32, 28 },
		guide = "punk_trio",
	},
	{
		id = "recording_studio",
		displayName = "Recording Studio",
		short = "Record",
		stage = 4,
		price = 500000,
		again = 1100000,
		growth = 1.6,
		size = { 40, 32 },
		guide = "pop_group",
		control = 12,
		pay = 600,
		walls = { { 0.6, 12, 14, 12.5 }, { 26, 12, 39.4, 12.5 } },
	},
	{
		id = "pro_studio",
		displayName = "Pro Studio",
		short = "Pro",
		stage = 5,
		price = 14000000,
		again = 45000000,
		growth = 1.6,
		size = { 48, 36 },
		guide = "pop_group",
		control = 13,
		pay = 10000,
		walls = { { 0.6, 13, 17, 13.5 }, { 31, 13, 47.4, 13.5 } },
	},
}

return studios
