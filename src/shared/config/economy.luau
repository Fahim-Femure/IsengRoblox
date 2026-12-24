--!strict
-- M1 economy (GDD 7, D27). Starting values: measure, don't trust (GDD 7.3).
local economy = {
	startingCash = 150,

	-- The purchase the first client depends on. Until the player owns it, a purchase that would
	-- leave too little Cash for it is refused: without it there is no way to earn (Actions.buy).
	firstPurchase = "buy_guitar_acoustic",

	-- satisfaction 0..1 maps linearly onto this payout multiplier (GDD 7.2).
	satisfactionMult = { min = 0.5, max = 1.5 },

	-- satisfaction = sum(weight * fit) (GDD 4.2)
	weights = { signal = 0.5, equipment = 0.3, environment = 0.2 },

	-- tiers (GDD 4.2): >= bonus -> bonus, >= normal -> normal, below -> poor
	thresholds = { bonus = 0.85, normal = 0.60 },

	-- reputation change per finished session, by tier
	reputation = { bonus = 3, normal = 1, poor = -2 },

	queue = {
		maxSize = 3,
		firstArrivalSeconds = 5,
		arrivalSeconds = 25, -- gap between arrivals while the queue has room
		patienceSeconds = 120, -- an untaken client leaves after this
	},

	-- D27 K2: power cords plug themselves in when true. Stays false (manual, as in M0) until the
	-- M0 playtest answers Q5; flip to true if players find plugging power a chore (Q5 >= 4).
	autoPower = false,

	-- Given at the first join and placed in the Garage Booth (D27 K3).
	starterKit = {
		{ defId = "mic_dynamic", studioId = "garage_booth", slotId = "src1" },
		{ defId = "mixer_2ch", studioId = "garage_booth", slotId = "rack1" },
		{ defId = "speaker_small", studioId = "garage_booth", slotId = "out1" },
		{ defId = "power_strip_4", studioId = "garage_booth", slotId = "pwr1" },
	},
	-- Cables unlocked from the start (D27 K1: one purchase unlocks a type).
	starterCables = { "xlr_basic", "ts_basic", "trs_basic", "power_cord" },
}

return economy
