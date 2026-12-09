--!strict
-- M1 decor (GDD 4.2 environmentFit, ART §7.2). Comfort points add up per studio.
local Types = require("../types")

local decor: { Types.DecorDef } = {
	{ id = "poster_band", displayName = "Band Poster", comfort = 1 },
	{ id = "rug_round", displayName = "Round Rug", comfort = 2 },
	{ id = "lamp_floor", displayName = "Floor Lamp", comfort = 1 },
}

return decor
