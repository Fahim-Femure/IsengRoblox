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
	-- What a client says about the session, over their head next to what they paid (clients/Satisfaction.remark), and what
	-- to do about it, said twice at most.
	remarks = {
		great = "Loved it!",
		cables = "Missing cables",
		signal = "Weak signal",
		room = "Bare room",
		regular = "A regular now!", -- (config/regulars)
		friend = "A friend now!",
		superfan = "A superfan now!",
	} :: { [string]: string },
	advice = {
		cables = "They pay for what they hear. Connect every instrument before you start.",
		signal = "A stronger signal pays more. Better mics, mixers and cables help.",
		room = "A cosy room pays more. The Music Store has rugs, lamps and posters.",
		regular = "Whoever loved it three times is a regular. They come more often and pay 10% more.",
	} :: { [string]: string },
	-- Why a trade does not happen (trade/Swap, server/services/TradeService). "_THEM": it is about the other player. %s is
	-- their name.
	trade = {
		TRADE_LATER = "You can't trade just yet. Try again in a moment.",
		TRADE_BLOCKED = "Roblox does not allow trading for your account.",
		TRADE_NEW = "You can trade after one hour of play.",
		TRADE_ADMIN = "Turn off unlimited Cash first.",
		TRADE_SAVING = "Your last trade is still being saved. Try again in a moment.",
		TRADE_DAY = "You used all your trades for today. Come back tomorrow.",
		TRADE_BUSY = "They can't trade right now.",
		TRADE_ASKED = "You asked them a moment ago. Give them some time.",
		TRADE_NO = "%s does not want to trade right now.",
		TRADE_LEFT = "%s left the table. Nothing was traded.",
		TRADE_EMPTY = "Put something on the table first.",
		TRADE_EMPTY_THEM = "They have not put anything on the table yet.",
		TRADE_FULL = "Your side of the table is full.",
		TRADE_PRICE = "That is too much Cash for these pieces.",
		TRADE_PRICE_THEM = "Their Cash is too much for these pieces.",
		TRADE_BOUND = "This piece came out of the admin tools. It can't be traded.",
		TRADE_TWICE = "They have that very piece already.",
		NOT_OWNED = "That piece isn't yours.",
		NOT_OWNED_THEM = "They don't have that piece any more.",
		NOT_ENOUGH_CASH = "You don't have that much Cash any more.",
		NOT_ENOUGH_CASH_THEM = "They don't have that much Cash any more.",
		TRADE_UNDONE = "The trade did not go through. Everybody has their things back.",
		OTHER = "That can't be traded right now.",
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
