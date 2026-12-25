--!strict
-- How large amounts of Cash are for a player (D54). Every larger studio pays many times what the one before did,
-- and every city many times what the last one did, so whatever is not bought in a shop at a price of its own (quest
-- rewards, the gear of special bands, packs of Cash, another style) grows with the player by these numbers.
local City = require("../city/City")
local Studios = require("../studio/Studios")
local economy = require("../config/economy")

local Scale = {}

function Scale.of(data: { studios: { [string]: any }, city: any }): number
	local stage = math.clamp(Studios.stage(data.studios), 1, #economy.scale)
	return economy.scale[stage] * City.scale(data.city)
end

return Scale
