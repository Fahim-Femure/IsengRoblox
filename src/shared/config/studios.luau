--!strict
-- M1 studios (GDD 5.2, D25 sizes). Gear stands anywhere inside (D36, studio/Layout). Starting values:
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
	},
	{
		id = "practice_room",
		displayName = "Practice Room",
		short = "Practice",
		stage = 2,
		price = 1200,
		minReputation = 10,
		size = { 28, 24 },
	},
}

return studios
