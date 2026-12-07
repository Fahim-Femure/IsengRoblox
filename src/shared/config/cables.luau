--!strict
-- M0 cable catalog. Starting values, tune after playtest (GDD 7.3).
local Types = require("../types")

local cables: { Types.CableDef } = {
	{
		id = "xlr_basic",
		displayName = "XLR Cable",
		tier = 1,
		connectorA = "XLR",
		connectorB = "XLR",
		noiseFactor = 0.15,
		cost = 10,
	},
	{
		id = "xlr_premium",
		displayName = "Premium XLR Cable",
		tier = 2,
		connectorA = "XLR",
		connectorB = "XLR",
		noiseFactor = 0.05,
		cost = 80,
	},
	{
		id = "ts_basic",
		displayName = "Instrument Cable",
		tier = 1,
		connectorA = "TS_QUARTER",
		connectorB = "TS_QUARTER",
		noiseFactor = 0.12,
		cost = 10,
	},
	{
		id = "ts_premium",
		displayName = "Premium Instrument Cable",
		tier = 2,
		connectorA = "TS_QUARTER",
		connectorB = "TS_QUARTER",
		noiseFactor = 0.04,
		cost = 70,
	},
	{
		id = "trs_basic",
		displayName = "Balanced Line Cable",
		tier = 1,
		connectorA = "TRS_QUARTER",
		connectorB = "TRS_QUARTER",
		noiseFactor = 0.1,
		cost = 12,
	},
	{
		id = "power_cord",
		displayName = "Power Cord",
		tier = 1,
		connectorA = "POWER",
		connectorB = "POWER",
		noiseFactor = 0,
		cost = 5,
	},
}

return cables
