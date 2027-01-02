--!strict
-- How the music of a session sounds (PLAN_MUSIK.md). Gains in dB: Roblox takes -80 to 10.
return {
	volume = 0.35, -- in the room, next to config/sounds
	outside = 0.45, -- of that, right at the wall
	far = 60, -- studs from the studio at which it is gone
	nearer = 6, -- studs another studio has to be nearer before it is heard instead

	fadeIn = 0.5, -- seconds
	fadeOut = 0.7,

	walls = { low = -2, mid = -14, high = -36 }, -- what is left of it outside

	-- What a weak signal does to it. `good`: the share of what the client wants from which on nothing is wrong; `bad`:
	-- the share at which it cannot get worse.
	good = 0.95,
	bad = 0.35,
	weak = { low = -14, mid = 2, high = -26, distortion = 0.55, volume = 0.75 },
}
