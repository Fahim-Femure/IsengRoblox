--!strict
-- Plot layout (MAP.md §7, D24-D25). Studs; x along the street (0 = left end as seen from the
-- street, 260 = right end), z from the street edge (0..88). The full plot is reserved from the
-- start; stages own a range. Model names refer to the Assets folder (D31).
local plot = {
	size = { 260, 88 },
	-- Owned land per stage, as an x range (stage n includes everything owned before it).
	stages = {
		{ stage = 1, xMin = 96, xMax = 176 }, -- 80 wide: S1, spawn, room for lobby and shop
		{ stage = 2, xMin = 96, xMax = 212 }, -- 116: + S2 on the right
		{ stage = 3, xMin = 56, xMax = 212 }, -- 156: + S3 on the left
		{ stage = 4, xMin = 56, xMax = 260 }, -- 204: + S4 on the right
		{ stage = 5, xMin = 0, xMax = 260 }, -- 260: + S5 on the left
	},
	-- The lot each stage adds: x of its left edge, and width. Index = stage.
	parcels = {
		{ x = 96, width = 80 },
		{ x = 176, width = 36 },
		{ x = 56, width = 40 },
		{ x = 212, width = 48 },
		{ x = 0, width = 56 },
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
	-- Front yard furniture (D25): paths = x range from street to promenade; pylons = x range.
	paths = { { 122, 130 }, { 142, 150 } },
	pylons = { { 118, 121 }, { 151, 154 } },
	pedestals = { x = { 102, 109.2, 116.4, 155.6, 162.8, 170 }, z = 10, asset = "SM_Display_Pedestal" },
	lobbyAsset = { name = "SM_Plot_Lobby", x = 146 }, -- x of the model's pivot
	-- Lobby and shop are built with this studio stage; until then their place is an empty lot (D35).
	lobbyStage = 2,
	emptyLot = { position = { 132, 44 }, size = { 40, 20 } },
	-- Where each studio sits on the plot (D25) and its materials (D10, D25). `panels` = acoustic
	-- panels on the back wall.
	studios = {
		garage_booth = {
			position = { 100, 44 },
			wall = "#A55642",
			trim = "#6E6A74",
			floor = "#9A948C",
			wallAsset = "SM_Wall_Garage",
			floorAsset = "SM_Floor_Garage",
			panels = 2,
		},
		practice_room = {
			position = { 180, 44 },
			wall = "#F3E7D1",
			trim = "#2E8C86",
			floor = "#B9844F",
			wallAsset = "SM_Wall_Practice",
			floorAsset = "SM_Floor_Practice",
			panels = 3,
		},
	},
	plotsPerServer = 6,
	plotGap = 16,
}

return plot
