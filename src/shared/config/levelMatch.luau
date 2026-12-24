--!strict
-- D1: levelMatch[sourceClass][inputClass]. 1 = proper match; below 1 = accepted with a
-- LEVEL_MISMATCH warning and a lower path score; missing pair = LEVEL_INCOMPATIBLE.
-- SPEAKER_LEVEL into anything but a speaker input is rejected separately (SPEAKER_TO_NON_SPEAKER).
local Types = require("../types")

local levelMatch: Types.LevelMatchTable = {
	MIC = { MIC = 1.0, INSTRUMENT = 0.5, LINE = 0.4 },
	INSTRUMENT = { MIC = 0.6, INSTRUMENT = 1.0, LINE = 0.6 },
	LINE = { MIC = 0.5, INSTRUMENT = 0.8, LINE = 1.0 },
	SPEAKER_LEVEL = { SPEAKER_LEVEL = 1.0 },
}

return levelMatch
