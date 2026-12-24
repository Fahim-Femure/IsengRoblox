--!strict
-- Who may use the admin tools, and what they hand out (D53). The owner of the game is an admin without being
-- listed here, and in Studio everybody is: only people who can edit the game can test it there.
return {
	userIds = {} :: { number }, -- more admins, as Roblox user ids
	wallet = 99999999, -- what unlimited Cash keeps in the wallet
	cash = { 10000, 1000000 },
	reputation = { 100, 1000 },
	equity = 25,
	max = 1e9, -- nothing goes above this by adding

	fly = { speed = 55, fast = 150 }, -- studs per second; fast with Shift
	speeds = { 1, 2, 4 }, -- times the usual walking speed
}
