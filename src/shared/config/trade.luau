--!strict
-- Trading between players (GDD 16.3, D13): the gear of special bands for other gear or for Cash. Starting values.
return {
	mostItems = 4, -- pieces one side can put on the table

	-- Before that much play nobody trades: a second account should not be worth making.
	minSeconds = 60 * 60,
	perDay = 10, -- trades of one player; days change at 00:00 UTC

	-- Cash is only there to pay for a piece: at most this many times what the pieces are worth (collection/Collection),
	-- and that much a day. Both count in the Cash of who gets it (economy/Scale), so somebody far ahead cannot carry a
	-- beginner to the last studio.
	mostTimes = 2,
	cashPerDay = 5000000, -- what a mythical piece is worth

	inviteSeconds = 30, -- to answer
	askAgainSeconds = 60, -- before the same player can be asked again after a no
	reviewSeconds = 3, -- both look at what they agreed on for that long at least

	keepLog = 10, -- trades a save remembers
}
