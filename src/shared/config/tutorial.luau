--!strict
-- M1 first-5-minutes tutorial (GDD 9, D35). A step is done once its condition holds; the current step
-- is the first one not done. Text is English (GDD 10.3). Steps that count things show "(2/5)".
local Types = require("../types")
local economy = require("./economy")

local steps: { Types.TutorialStep } = {
	{
		id = "claim_plot",
		text = "Welcome! Look around and pick a free plot for your studio.",
		condition = { kind = "claimed" },
	},
	{
		id = "welcome",
		text = string.format(
			"This plot is yours! You have %d Cash to furnish your Garage Booth.",
			economy.startingCash
		),
		condition = { kind = "ack" },
	},
	{
		id = "buy_gear",
		text = "Go to the Music Store. Buy a mic, guitar, mixer, speaker and power strip.",
		condition = { kind = "ownsAll", defIds = economy.firstGear },
	},
	{
		id = "place_gear",
		text = "Back in your studio, tap Gear and place everything wherever you like.",
		condition = { kind = "placedAll", defIds = economy.firstGear },
	},
	{
		id = "accept_client",
		text = "Your first client is walking up. Open Clients and accept them.",
		condition = { kind = "accepted", min = 1 },
	},
	{
		id = "wire_up",
		text = "Tap Wire. Drag cables: mic and guitar to mixer, mixer to speaker, power to both.",
		condition = { kind = "ready" }, -- every device the client needs reaches the speaker
	},
	{
		id = "first_session",
		text = "Press Start session and let them play!",
		playingText = "They're playing! You get paid when the song ends.",
		condition = { kind = "sessions", min = 1 },
	},
}

return steps
