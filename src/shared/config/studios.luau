--!strict
-- M1 studios (GDD 5.2, D25 sizes, D27 K3 fixed rack slots). Slot positions are x, z inside the
-- studio (0,0 = front-left corner facing the promenade). Starting values: tune in the greybox.
local Types = require("../types")

local studios: { Types.StudioDef } = {
	{
		id = "garage_booth",
		displayName = "Garage Booth",
		stage = 1,
		price = 0,
		minReputation = 0,
		size = { 24, 24 },
		slots = {
			{ id = "src1", kind = "source", position = { 6, 14 } },
			{ id = "src2", kind = "source", position = { 12, 14 } },
			{ id = "src3", kind = "source", position = { 18, 14 } },
			{ id = "rack1", kind = "rack", position = { 8, 20 } },
			{ id = "rack2", kind = "rack", position = { 16, 20 } },
			{ id = "out1", kind = "output", position = { 21, 20 } },
			{ id = "pwr1", kind = "power", position = { 12, 22 } },
			{ id = "dec1", kind = "decor", position = { 3, 4 } },
			{ id = "dec2", kind = "decor", position = { 21, 4 } },
		},
	},
	{
		id = "practice_room",
		displayName = "Practice Room",
		stage = 2,
		price = 1200,
		minReputation = 10,
		size = { 28, 24 },
		slots = {
			{ id = "src1", kind = "source", position = { 6, 13 } },
			{ id = "src2", kind = "source", position = { 11, 13 } },
			{ id = "src3", kind = "source", position = { 16, 13 } },
			{ id = "src4", kind = "source", position = { 21, 13 } },
			{ id = "rack1", kind = "rack", position = { 7, 20 } },
			{ id = "rack2", kind = "rack", position = { 14, 20 } },
			{ id = "rack3", kind = "rack", position = { 21, 20 } },
			{ id = "out1", kind = "output", position = { 3, 20 } },
			{ id = "out2", kind = "output", position = { 25, 20 } },
			{ id = "pwr1", kind = "power", position = { 14, 22 } },
			{ id = "dec1", kind = "decor", position = { 3, 4 } },
			{ id = "dec2", kind = "decor", position = { 14, 4 } },
			{ id = "dec3", kind = "decor", position = { 25, 4 } },
		},
	},
}

return studios
