--!strict
-- Decor (GDD 4.2 environmentFit, ART §7.2). Comfort points add up per studio, and so does what acoustic
-- treatment does for the signal, up to economy.acoustics (D44).
local Types = require("../types")
local furnishings = require("./furnishings")

local decor: { Types.DecorDef } = {
	{ id = "poster_band", displayName = "Band Poster", comfort = 1 },
	{ id = "rug_round", displayName = "Round Rug", comfort = 2 },
	{ id = "lamp_floor", displayName = "Floor Lamp", comfort = 1 },
	{ id = "bass_trap", displayName = "Bass Trap", comfort = 1, signal = 0.03 },
	{ id = "diffuser", displayName = "Wall Diffuser", comfort = 1, signal = 0.03 },
}

for _, item in furnishings.list do
	table.insert(decor, { id = item.id, displayName = item.name, comfort = item.comfort } :: Types.DecorDef)
end

return decor
