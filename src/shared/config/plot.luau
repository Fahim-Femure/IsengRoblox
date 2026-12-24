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
		mythicSlot = { position = { 130, 4 }, size = { 12, 12 }, scale = 1.6 }, -- scale: of what stands in it
		spawn = { position = { 128, 28 }, size = { 8, 8 } },
		lobby = { position = { 132, 44 }, size = { 28, 20 } },
	},
	-- Front yard furniture (D25): paths = x range from street to promenade; pylons = x range.
	paths = { { 122, 130 }, { 142, 150 } },
	pylons = { { 118, 121 }, { 151, 154 } },
	pedestals = {
		x = { 102, 109.2, 116.4, 155.6, 162.8, 170 },
		order = { 3, 4, 2, 5, 1, 6 }, -- which one a new piece goes on first: beside the gate it is seen most
		z = 10,
		asset = "SM_Display_Pedestal",
		scale = 1.25,
	},
	planters = { x = { 98.6, 173.4 }, z = 17 }, -- a small tree at each end of the front yard
	-- The lobby is built with this studio stage; until then its place is an empty lot (D35).
	lobbyStage = 2,
	-- The board about the next city, facing the street: x and height from .. to, and z (M3 K6).
	cityBoard = { x = { 133.4, 138.2 }, y = { 3.4, 7.6 }, z = 63.4 },
	emptyLot = { position = { 132, 44 }, size = { 28, 20 } },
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
		band_room = {
			position = { 60, 44 },
			wall = "#9A948C",
			trim = "#45434A",
			floor = "#B9844F",
			ribs = "#F3E7D1", -- metal ribs, until the wall modules are imported
			wallAsset = "SM_Wall_Band",
			floorAsset = "SM_Floor_Band",
			panels = 5,
		},
		recording_studio = {
			position = { 216, 44 },
			wall = "#D8C09C",
			trim = "#6F4429",
			floor = "#B9844F",
			ribs = "#B9844F",
			wallAsset = "SM_Wall_Recording",
			floorAsset = "SM_Floor_Recording",
			panels = 6,
		},
		pro_studio = {
			position = { 4, 44 },
			wall = "#F3E7D1",
			trim = "#2B2A2E",
			floor = "#6F4429",
			ribs = "#F2A33A",
			wallAsset = "SM_Wall_Pro",
			floorAsset = "SM_Floor_Pro",
			panels = 7,
		},
	},
	-- Clients on foot (D36, clients/Route), in plot coordinates; the street has z below 0. They come out
	-- of a station in the gap on either side of the plot and go back there.
	visitors = {
		-- The ways from inside the stations on the left and the right of the plot, where nobody sees
		-- clients appear, to the sidewalk.
		approaches = {
			{ { -8, 13 }, { -8, -2.5 } },
			{ { 268, 13 }, { 268, -2.5 } },
		},
		-- Plots 1 and 4 (index 0 and 3) have the Music Store where a station would be. Both use the one
		-- behind it, on plot 4's side (D37).
		besideStore = {
			[0] = { side = 2, way = { { 275, -54 }, { 264, -54 }, { 264, -2.5 } } },
			[3] = { side = 1, way = { { -15, 30 }, { -4, 30 }, { -4, -2.5 } } },
		},
		sidewalk = -2.5, -- z they walk on beside the street
		gates = { 126, 146 }, -- x of the two paths into the plot; clients take the one nearer to their goal
		yard = 27, -- z where a path ends and the ways part; past the owner's spawn point on either side
		file = 4, -- studs between two of them on the way
		speed = 15, -- studs per second; players walk 16
	},
	-- The Green Room, where clients wait (D53): a deck beside the lobby, open to the promenade, with seats along
	-- its walls. Each place in the line is a sofa for two at x, z and a drum stool at either end of it for the
	-- rest of a band. `look`: the way they all look; x runs to the right as seen from the street. As many as
	-- economy.queue.maxSize, one for a special band, and the extra one of config/robux, which only its owners see.
	lounge = {
		x = { 160.8, 175.6 },
		z = { 45.6, 79 },
		aisle = 168, -- x of the way through the middle
		front = 41.5, -- z in front of it
		cross = 72.6, -- z in front of the place at the back
		places = {
			{ x = 162.5, z = 53, look = { 1, 0 } },
			{ x = 173.9, z = 53, look = { -1, 0 } },
			{ x = 162.5, z = 66.4, look = { 1, 0 } },
			{ x = 173.9, z = 66.4, look = { -1, 0 } },
			{ x = 168.2, z = 77, look = { 0, -1 } },
		},
		seat = 3.3, -- between two who sit side by side: their shoulders are 3 wide
	},
	-- Where the next room is bought (D36): in front of its lot, `front` studs before the room.
	upgradePad = { front = 8, radius = 3.6 },
	plotsPerServer = 6,
	plotGap = 16,
}

return plot
