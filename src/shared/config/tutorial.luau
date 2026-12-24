--!strict
-- M1 first-5-minutes tutorial (GDD 9). A step is done once its condition holds; the current step
-- is the first one not done. Text is English (GDD 10.3).
local Types = require("../types")

local steps: { Types.TutorialStep } = {
	{
		id = "welcome",
		text = "Welcome to your Garage Booth! Bands rent it to play. Let's get it ready.",
		condition = { kind = "ack" },
	},
	{
		id = "buy_guitar",
		text = "Your first client plays acoustic guitar. Buy an Acoustic Guitar in the Shop.",
		condition = { kind = "owns", defId = "guitar_acoustic", min = 1 },
	},
	{
		id = "place_guitar",
		text = "Tap an empty instrument slot in the Garage Booth and place the guitar.",
		condition = { kind = "placed", defId = "guitar_acoustic", min = 1 },
	},
	{
		id = "accept_client",
		text = "A client is waiting. Open the queue and accept them.",
		condition = { kind = "accepted", min = 1 },
	},
	{
		id = "wire_up",
		text = "Connect the mic and guitar to the mixer, the mixer to the speaker, and plug in power.",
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
