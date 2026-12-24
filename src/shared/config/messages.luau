--!strict
-- Player-facing text for rule codes (English default, GDD 10.3; localisation later).
local messages = {
	errors = {
		UNKNOWN_DEVICE = "Something went wrong. Try again.",
		UNKNOWN_PORT = "Something went wrong. Try again.",
		UNKNOWN_CABLE = "You don't have a cable for that.",
		SAME_DEVICE = "Connect two different devices.",
		DIRECTION_INVALID = "Connect an output to an input.",
		CONNECTOR_MISMATCH = "These plugs don't fit. Match the colours and shapes.",
		PORT_OCCUPIED = "That port already has a cable. Tap it twice to unplug.",
		SPEAKER_TO_NON_SPEAKER = "Speaker-level signal only goes into a speaker.",
		LEVEL_INCOMPATIBLE = "These signal types can't connect.",
		CYCLE = "That would loop the signal back on itself.",
		POWER_OVERLOAD = "The power strip is overloaded.",
	} :: { [string]: string },
	warnings = {
		LEVEL_MISMATCH = "Connected, but the signal level doesn't match. Quality drops.",
	} :: { [string]: string },
	-- SaveNotice kinds. `seconds` keeps the message up until the next one can arrive.
	save = {
		LOAD_SLOW = {
			text = "Roblox is slow right now. Still loading your studio...",
			kind = "warn",
			seconds = 25,
		},
		LOAD_OK = { text = "Your studio is ready!", kind = "success" },
		SAVE_FAILED = {
			text = "Roblox can't save right now. Keep playing: we'll keep trying.",
			kind = "warn",
			seconds = 10,
		},
		SAVE_OK = { text = "Saved! Your progress is safe again.", kind = "success" },
	} :: { [string]: { text: string, kind: string, seconds: number? } },
}

return messages
