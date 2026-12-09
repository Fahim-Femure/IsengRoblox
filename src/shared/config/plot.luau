--!strict
-- Plot layout for the M1 greybox (MAP.md §7, D24-D25). Studs; x along the street (0..260),
-- z from the street edge (0..88). The full plot is reserved from the start; stages own a range.
local plot = {
	size = { 260, 88 },
	-- Owned land per stage, as an x range (stage n includes everything owned before it).
	stages = {
		{ stage = 1, xMin = 96, xMax = 176 }, -- 80 wide: lobby, shop, S1, spawn
		{ stage = 2, xMin = 96, xMax = 212 }, -- 116: + S2 on the right
		{ stage = 3, xMin = 56, xMax = 212 }, -- 156: + S3 on the left
		{ stage = 4, xMin = 56, xMax = 260 }, -- 204: + S4 on the right
		{ stage = 5, xMin = 0, xMax = 260 }, -- 260: + S5 on the left
	},
	-- Zones (D25 table): position = x, z of the front-left corner; size = x, z.
	zones = {
		frontYard = { position = { 0, 0 }, size = { 260, 20 } },
		promenade = { position = { 0, 20 }, size = { 260, 24 } },
		mythicSlot = { position = { 130, 4 }, size = { 12, 12 } },
		spawn = { position = { 128, 28 }, size = { 8, 8 } },
		lobby = { position = { 132, 44 }, size = { 28, 20 } },
		shop = { position = { 160, 44 }, size = { 12, 12 } },
	},
	-- Where each studio sits on the plot (D25).
	studios = {
		garage_booth = { position = { 100, 44 } },
		practice_room = { position = { 180, 44 } },
	},
	plotsPerServer = 6,
	plotGap = 16,
}

return plot
