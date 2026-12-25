--!strict
-- M1 first-5-minutes tutorial (GDD 9, D35). A step is done once its condition holds; the current step
-- is the first one not done. What it says and points at is in tutorial/Guide (D52).
local Types = require("../types")
local economy = require("./economy")

local steps: { Types.TutorialStep } = {
	{
		id = "claim_plot",
		condition = { kind = "claimed" },
	},
	{
		id = "build_studio",
		condition = { kind = "built" },
	},
	{
		id = "buy_gear",
		condition = { kind = "ownsAll", defIds = economy.firstGear },
	},
	{
		id = "place_gear",
		button = "Set up",
		condition = { kind = "placedAll", defIds = economy.firstGear },
	},
	{
		id = "accept_client",
		condition = { kind = "accepted", min = 1 },
	},
	{
		id = "wire_up",
		condition = { kind = "ready" }, -- every device the client needs reaches the speaker
	},
	{
		id = "first_session",
		condition = { kind = "sessions", min = 1 },
	},
}

return steps
