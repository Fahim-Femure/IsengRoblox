--!strict
-- The aura round a piece of band gear on its pedestal (D54), by grade (config/bands): the rarer, the more there is
-- of it. client/world/Aura draws it. It is round the piece, never on it: the pieces have colours of their own (D76).
export type Aura = {
	waves: number, -- rings of light that run out over the ground
	sparks: number, -- that rise, per second
	orbs: number, -- lights with a tail that circle the piece
	halo: number, -- pieces of a ring that turns over it, 0 = none
	rays: number, -- of light behind it
	light: number, -- brightness of its lamp: more than this, and everything near by has the colour of the grade
	range: number, -- studs
	speed: number, -- of everything that turns
	shift: number, -- how far its colour wanders, as a share of the colour wheel
}

local auras: { [string]: Aura } = {
	rare = {
		waves = 1,
		sparks = 5,
		orbs = 1,
		halo = 0,
		rays = 0,
		light = 0.1,
		range = 9,
		speed = 0.8,
		shift = 0,
	},
	epic = {
		waves = 2,
		sparks = 10,
		orbs = 2,
		halo = 0,
		rays = 0,
		light = 0.16,
		range = 12,
		speed = 1,
		shift = 0,
	},
	legendary = {
		waves = 2,
		sparks = 16,
		orbs = 3,
		halo = 12,
		rays = 0,
		light = 0.24,
		range = 15,
		speed = 1.2,
		shift = 0.03,
	},
	mythical = {
		waves = 3,
		sparks = 26,
		orbs = 5,
		halo = 16,
		rays = 8,
		light = 0.34,
		range = 22,
		speed = 1.4,
		shift = 0.09,
	},
}

return auras
