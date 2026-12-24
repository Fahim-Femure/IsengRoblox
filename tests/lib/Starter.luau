-- Test fixture: a save right after the opening (D35): plot claimed, first gear bought and placed in
-- the Garage Booth. Item ids: i1 mic, i2 mixer, i3 speaker, i4 power strip, i5 guitar.
local Actions = require("../../src/shared/game/Actions")
local Schema = require("../../src/shared/save/Schema")

local ORDER = {
	{ shop = "buy_mic_dynamic", slot = "src1" },
	{ shop = "buy_mixer_2ch", slot = "rack1" },
	{ shop = "buy_speaker_small", slot = "out1" },
	{ shop = "buy_power_strip_4", slot = "pwr1" },
	{ shop = "buy_guitar_acoustic", slot = "src2" },
}

local Starter = {}
Starter.ITEMS = #ORDER

function Starter.furnished(ctx)
	local data = Schema.template()
	Actions.claim(data, ctx, 0)
	for _, entry in ORDER do
		local bought, err = Actions.buy(data, ctx, entry.shop)
		assert(bought, entry.shop .. ": " .. tostring(err))
		assert(Actions.place(data, ctx, bought.itemId, "garage_booth", entry.slot))
	end
	return data
end

return Starter
