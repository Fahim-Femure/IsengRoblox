--!strict
-- M1 shop (GDD 7.3, D27 K1). Prices are server-authoritative; the client copy is display only.
-- Device/decor price for the next copy = baseCost * growth ^ owned (GDD 7.2).
local Types = require("../types")
local furnishings = require("./furnishings")
local instruments = require("./instruments")

local shop: { Types.ShopItem } = {
	-- Devices
	{
		id = "buy_mic_dynamic",
		kind = "device",
		refId = "mic_dynamic",
		baseCost = 50,
		growth = 1.25,
		minReputation = 0,
	},
	{
		id = "buy_guitar_acoustic",
		kind = "device",
		refId = "guitar_acoustic",
		baseCost = 100,
		growth = 1.25,
		minReputation = 0,
	},
	{
		id = "buy_guitar_basic",
		kind = "device",
		refId = "guitar_basic",
		baseCost = 150,
		growth = 1.25,
		minReputation = 8,
	},
	{
		id = "buy_amp_basic",
		kind = "device",
		refId = "amp_basic",
		baseCost = 120,
		growth = 1.25,
		minReputation = 8,
	},
	{
		id = "buy_mixer_2ch",
		kind = "device",
		refId = "mixer_2ch",
		baseCost = 80,
		growth = 1.3,
		minReputation = 0,
	},
	{
		id = "buy_mixer_4ch",
		kind = "device",
		refId = "mixer_4ch",
		baseCost = 400,
		growth = 1.3,
		minReputation = 8,
	},
	{
		id = "buy_speaker_small",
		kind = "device",
		refId = "speaker_small",
		baseCost = 90,
		growth = 1.3,
		minReputation = 0,
	},
	{
		id = "buy_power_strip_4",
		kind = "device",
		refId = "power_strip_4",
		baseCost = 40,
		growth = 1.3,
		minReputation = 0,
	},
	-- Band Room gear (D42)
	{
		id = "buy_drum_kit",
		kind = "device",
		refId = "drum_kit",
		baseCost = 2200,
		growth = 1.3,
		minReputation = 150,
	},
	{
		id = "buy_bass",
		kind = "device",
		refId = "bass",
		baseCost = 800,
		growth = 1.25,
		minReputation = 150,
	},
	{
		id = "buy_keyboard",
		kind = "device",
		refId = "keyboard",
		baseCost = 1400,
		growth = 1.25,
		minReputation = 150,
	},
	{
		id = "buy_mixer_8ch",
		kind = "device",
		refId = "mixer_8ch",
		baseCost = 2400,
		growth = 1.3,
		minReputation = 150,
	},
	{
		id = "buy_power_strip_6",
		kind = "device",
		refId = "power_strip_6",
		baseCost = 400,
		growth = 1.3,
		minReputation = 150,
	},
	-- Better mics, electronics and the piano (D43)
	{
		id = "buy_mic_broadcast",
		kind = "device",
		refId = "mic_broadcast",
		baseCost = 2500,
		growth = 1.25,
		minReputation = 40,
	},
	{
		id = "buy_mic_condenser",
		kind = "device",
		refId = "mic_condenser",
		baseCost = 1800,
		growth = 1.25,
		minReputation = 150,
	},
	{
		id = "buy_synth",
		kind = "device",
		refId = "synth",
		baseCost = 350,
		growth = 1.25,
		minReputation = 60,
	},
	{
		id = "buy_controller",
		kind = "device",
		refId = "controller",
		baseCost = 250,
		growth = 1.25,
		minReputation = 60,
	},
	{
		id = "buy_piano",
		kind = "device",
		refId = "piano",
		baseCost = 5000,
		growth = 1.3,
		minReputation = 250,
	},
	-- Recording Studio and Pro Studio gear (D44)
	{
		id = "buy_monitor",
		kind = "device",
		refId = "monitor",
		baseCost = 20000,
		growth = 1.25,
		minReputation = 550,
	},
	{
		id = "buy_mixer_16ch",
		kind = "device",
		refId = "mixer_16ch",
		baseCost = 120000,
		growth = 1.3,
		minReputation = 550,
	},
	{
		id = "buy_backing_player",
		kind = "device",
		refId = "backing_player",
		baseCost = 16000,
		growth = 1.25,
		minReputation = 550,
	},
	{
		id = "buy_patch_panel",
		kind = "device",
		refId = "patch_panel",
		baseCost = 400000,
		growth = 1.3,
		minReputation = 1500,
	},
	-- Cables: one purchase unlocks the type (D27 K1)
	{
		id = "unlock_xlr_premium",
		kind = "cable",
		refId = "xlr_premium",
		baseCost = 80,
		growth = 1,
		minReputation = 3,
	},
	{
		id = "unlock_ts_premium",
		kind = "cable",
		refId = "ts_premium",
		baseCost = 70,
		growth = 1,
		minReputation = 3,
	},
	-- Decor
	{
		id = "buy_poster_band",
		kind = "decor",
		refId = "poster_band",
		baseCost = 30,
		growth = 1.2,
		minReputation = 0,
	},
	{
		id = "buy_rug_round",
		kind = "decor",
		refId = "rug_round",
		baseCost = 60,
		growth = 1.2,
		minReputation = 2,
	},
	{
		id = "buy_lamp_floor",
		kind = "decor",
		refId = "lamp_floor",
		baseCost = 45,
		growth = 1.2,
		minReputation = 2,
	},
	{
		id = "buy_bass_trap",
		kind = "decor",
		refId = "bass_trap",
		baseCost = 14000,
		growth = 1.15,
		minReputation = 550,
	},
	{
		id = "buy_diffuser",
		kind = "decor",
		refId = "diffuser",
		baseCost = 12000,
		growth = 1.15,
		minReputation = 550,
	},
}

for _, item in instruments.list do
	table.insert(
		shop,
		{
			id = "buy_" .. item.id,
			kind = "device",
			refId = item.id,
			baseCost = item.price,
			growth = instruments.growth,
			minReputation = item.minReputation or instruments.levelOf[item.level].minReputation,
			city = instruments.kindOf[item.kind].city,
		} :: Types.ShopItem
	)
end

for _, item in furnishings.list do
	table.insert(
		shop,
		{
			id = "buy_" .. item.id,
			kind = "decor",
			refId = item.id,
			baseCost = item.price,
			growth = furnishings.growth,
			minReputation = item.minReputation,
		} :: Types.ShopItem
	)
end

return shop
