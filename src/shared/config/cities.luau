--!strict
-- The cities a player moves through (GDD 6, M3 K6-K8), and the bonuses that stay for good. The town itself
-- is the same for everyone on a server; a city is the trim of the player's own plot, and the sky and the
-- light on their own screen.
export type Sky = {
	clock: number, -- hour of the day
	brightness: number,
	ambient: string, -- hex, in the shade
	outdoor: string,
	air: string, -- colour of the haze
	horizon: string, -- colour of the air near the sun and far away
	haze: number,
	tint: string, -- over the whole picture; close to white, so the ports keep their colours (D17)
}
export type City = {
	id: string,
	name: string,
	likes: { string }, -- archetypes that come twice as often (config/styles draw)
	about: string, -- on the board
	accent: string, -- trim of the plot
	sky: Sky,
}
export type Bonus = {
	id: string,
	name: string,
	each: number?, -- per level; the crew has `crew` instead
	crew: { { [string]: number } }?, -- by level: who works from the start, at what level
}

-- In this order the first time round; whoever has been everywhere chooses freely.
local list: { City } = {
	{
		id = "rock",
		name = "Rock City",
		likes = { "garage_duo", "punk_trio", "cover_band", "metal_four", "organ_trio" },
		about = "Loud nights. Garage, punk, cover and metal bands come twice as often.",
		accent = "#2E8C86",
		sky = {
			clock = 15.2,
			brightness = 2.6,
			ambient = "#8A868F",
			outdoor = "#8C8A96",
			air = "#C9D6E2",
			horizon = "#A9B7C6",
			haze = 1.2,
			tint = "#FFFFFF",
		},
	},
	{
		id = "jazz",
		name = "Jazz City",
		likes = { "solo_acoustic", "jazz_quartet", "vibes_duo" },
		about = "It is always early evening. Solo and jazz players come twice as often.",
		accent = "#C98A2B",
		sky = {
			clock = 17.6,
			brightness = 2.3,
			ambient = "#968980",
			outdoor = "#9C8C84",
			air = "#F0CFA6",
			horizon = "#E39A5C",
			haze = 2,
			tint = "#FFF6EA",
		},
	},
	{
		id = "electronic",
		name = "Electro City",
		likes = { "synth_duo", "theremin_duo" },
		about = "The lights never go out. Synth duos come twice as often.",
		accent = "#58A6EE",
		sky = {
			clock = 18.1, -- just after sunset: at night nobody finds a black cable on a grey floor
			brightness = 2.4,
			ambient = "#A3AEBB",
			outdoor = "#AFBAC6",
			air = "#7FB4D6",
			horizon = "#5A6FC0",
			haze = 1.8,
			tint = "#F2FAFF",
		},
	},
	{
		id = "pop",
		name = "Pop City",
		likes = { "pop_group", "podcast_duo", "keytar_duo" },
		about = "Bright and busy. Pop groups and podcasts come twice as often.",
		accent = "#E2607A",
		sky = {
			clock = 10.5,
			brightness = 2.9,
			ambient = "#9A9296",
			outdoor = "#A09AA0",
			air = "#FFD9DE",
			horizon = "#FFC2B0",
			haze = 1.4,
			tint = "#FFFAFA",
		},
	},
}

local bonuses: { Bonus } = {
	{ id = "pay", name = "Good name", each = 0.08 }, -- share more Cash and reputation from clients
	{ id = "start", name = "Savings", each = 1500 }, -- Cash to begin with
	{
		id = "crew",
		name = "Loyal crew",
		crew = {
			{ technician = 1 },
			{ technician = 2 },
			{ technician = 2, receptionist = 1 },
			{ technician = 3, receptionist = 1 },
			{ technician = 3, receptionist = 2 },
		},
	},
	{ id = "prices", name = "Friends in the store", each = 0.04 }, -- share off gear, decor and cables
	{ id = "buzz", name = "Word of mouth", each = 0.05 }, -- share off the time between two clients
}

return {
	list = list,
	bonuses = bonuses,
	costs = { 1, 2, 3, 4, 5 }, -- Brand Equity for each level of a bonus
	-- What it takes to move on; sessions count from the last move.
	needs = { studios = 4, reputation = 1500, sessions = 300 },
	-- Everything costs and pays this many times as much in every further city, `mostMoves` times at most (D54).
	scale = 1000,
	mostMoves = 8,
	-- Brand Equity = (the Cash clients paid in this city, without its scale, divided by `per`) ^ `power`.
	equity = { per = 1000, power = 0.22 },
}
