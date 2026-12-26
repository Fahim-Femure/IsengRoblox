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

	-- What the Music Store gives back for a piece of gear, as a share of its price.
	gearBack = 0.5,

	-- How many of one thing the Music Store sells at once.
	buyMost = 20,
	-- How many things "Place all" in the inventory puts in a studio at once.
	placeMost = 60,

	-- Where "Set up" puts that gear (x, z in the studio, see studio/Layout), or as near as there is room.
	firstSpots = {
		mic_dynamic = { 11, 19 },
		guitar_acoustic = { 18, 19 },
		mixer_2ch = { 13, 26 },
		speaker_small = { 29, 25 },
		power_strip_4 = { 21, 28 },
	} :: { [string]: { number } },

	-- How much larger amounts are with the player's largest studio of each stage (economy/Scale): what they earn
	-- in a minute there, against the numbers in config/quests, bands and robux. Measured with tools/pace.
	scale = { 1, 3, 35, 600, 7000 },

	-- satisfaction 0..1 maps linearly onto this payout multiplier (GDD 7.2).
	satisfactionMult = { min = 0.5, max = 1.5 },

	-- satisfaction = sum(weight * fit) (GDD 4.2)
	weights = { signal = 0.5, equipment = 0.3, environment = 0.2 },

	-- tiers (GDD 4.2): >= bonus -> bonus, >= normal -> normal, below -> poor
	thresholds = { bonus = 0.85, normal = 0.60 },

	-- reputation change per finished session, by tier
	reputation = { bonus = 3, normal = 1, poor = -2 },
	-- A band of `from` people or more brings that much on top (clients/Fame); special bands have their own number
	-- in config/bands.
	bigBand = { from = 3, more = 1 },

	queue = {
		maxSize = 3,
		firstArrivalSeconds = 2, -- then they still have to walk here (config/plot visitors)
		arrivalSeconds = 25, -- gap between arrivals while the queue has room, divided by the studios
		minArrivalSeconds = 4,
		patienceSeconds = 120, -- an untaken client leaves after this
	},

	-- Seconds between two clients in the same studio in which nobody plays: one walks out, the next one in, cables
	-- (clients/Income). Measured with tools/pace, with staff.
	changeSeconds = 14,

	-- What the room does for the signal (studio/Acoustics): the most that treatment (config/decor) can add,
	-- and a control room that all mixers and speakers of the studio stand in.
	acoustics = { maxTreatment = 0.15, controlRoom = 0.05 },

	-- D27 K2: power cords plug themselves in when true. Stays false (manual, as in M0) until the
	-- M0 playtest answers Q5; flip to true if players find plugging power a chore (Q5 >= 4).
	autoPower = false,

	-- Cables unlocked from the start (D27 K1: one purchase unlocks a type).
	starterCables = { "xlr_basic", "ts_basic", "trs_basic", "power_cord" },
}

return economy
