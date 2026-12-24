-- Test fixture: a save right after the opening (D35): plot claimed, first gear bought and placed in
-- the Garage Booth. Item ids: i1 mic, i2 mixer, i3 speaker, i4 power strip, i5 guitar.
local Actions = require("../../src/shared/game/Actions")
local Schema = require("../../src/shared/save/Schema")

local ORDER = {
	{ shop = "buy_mic_dynamic", at = { 6, 14 } },
	{ shop = "buy_mixer_2ch", at = { 8, 20 } },
	{ shop = "buy_speaker_small", at = { 21, 20 } },
	{ shop = "buy_power_strip_4", at = { 13, 22 } },
	{ shop = "buy_guitar_acoustic", at = { 12, 14 } },
}

local Starter = {}
Starter.ITEMS = #ORDER

function Starter.furnished(ctx)
	local data = Schema.template()
	Actions.claim(data, ctx, 0)
	for _, entry in ORDER do
		local bought, err = Actions.buy(data, ctx, entry.shop)
		assert(bought, entry.shop .. ": " .. tostring(err))
		assert(Actions.place(data, ctx, bought.itemId, "garage_booth", entry.at[1], entry.at[2], 0))
	end
	return data
end

return Starter
