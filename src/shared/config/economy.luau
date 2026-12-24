--!strict
-- M1 economy (GDD 7, D27). Starting values: measure, don't trust (GDD 7.3).
local economy = {
	-- Handed out once, when the player claims their first plot (Actions.claim). Covers one of each
	-- `firstGear` with a little left over.
	startingCash = 400,

	-- The gear the first client needs; the studio starts empty (D35). Until all of it is owned, a
	-- purchase that would leave too little Cash for the rest is refused: without this gear there is
	-- no way to earn (Actions.buy).
	firstGear = { "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small", "power_strip_4" },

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
		firstArrivalSeconds = 2, -- then they still have to walk here (config/plot visitors)
		arrivalSeconds = 25, -- gap between arrivals while the queue has room, divided by the studios
		minArrivalSeconds = 6,
		patienceSeconds = 120, -- an untaken client leaves after this
	},

	-- D27 K2: power cords plug themselves in when true. Stays false (manual, as in M0) until the
	-- M0 playtest answers Q5; flip to true if players find plugging power a chore (Q5 >= 4).
	autoPower = false,

	-- How fast the staff works (config/staff): cables plugged or unplugged per second, and the seconds the
	-- receptionist takes for each client, once to let them in and once to start. Slower than a player who
	-- pays attention: the game must not play itself (GDD 7.4, checked with tools/pace).
	technicianSpeed = 2,
	receptionistSeconds = 15,

	-- Cables unlocked from the start (D27 K1: one purchase unlocks a type).
	starterCables = { "xlr_basic", "ts_basic", "trs_basic", "power_cord" },
}

return economy
