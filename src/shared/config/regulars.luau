--!strict
-- Clients who come back (GDD 4.3). Whoever had `visits` great sessions with the player in this city is known by that name
-- and pays the share `pay` more. Starting values: tune with tools/pace.
export type Level = { id: string, name: string, visits: number, pay: number, color: string, ink: string }

local levels: { Level } = {
	{ id = "regular", name = "Regular", visits = 3, pay = 0.1, color = "#2E8C86", ink = "#F3E7D1" },
	{ id = "friend", name = "Friend", visits = 8, pay = 0.2, color = "#E9C24A", ink = "#1B1A1D" },
	{ id = "superfan", name = "Superfan", visits = 20, pay = 0.3, color = "#F2A33A", ink = "#1B1A1D" },
}

return {
	levels = levels,
	-- One in so many times it is whoever knows the player best who comes; otherwise everybody takes turns.
	sooner = 2,
}
