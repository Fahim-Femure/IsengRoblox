--!strict
-- Plot layout (MAP.md §8, D54). Studs; x along the street (0 = left end as seen from the street), z from the
-- street edge. The yard, the lobby and the Green Room lie in the middle at the front; everywhere else the owner
-- puts their studios where they like (plot/Site). Model names refer to the Assets folder (D31).
local WIDTH, DEPTH = 400, 176
local MIDDLE = WIDTH / 2 -- the spawn point and the two paths lie around it
local STREET = 34 -- from the middle of the boulevard to the plots on either side

local plot = {
	size = { WIDTH, DEPTH },
	ground = 0.4, -- top of the land over the world's zero, on the plots and on the store's lot
	-- The boulevard between the two rows of plots (lib/Scenery): sidewalk, a lane, and a park in the middle with the
	-- Encore Hall in the very centre of the town (lib/EncoreHall). Studs from its middle line.
	street = {
		half = STREET,
		sidewalk = 5,
		park = 19,
		hall = 18,
		post = { x = 62, half = 18.4 }, -- the Trading Post beside it (lib/TradingPost): its middle, and half its length
		charts = { x = -62, half = 13 }, -- the cassette with the charts on the other side (lib/ChartBoard)
	},
	middle = MIDDLE,
	-- Zones: position = x, z of the front-left corner; size = x, z.
	zones = {
		mythicSlot = { position = { MIDDLE, 4 }, size = { 12, 12 }, scale = 1.6 }, -- scale: of what stands in it
		spawn = { position = { MIDDLE - 2, 28 }, size = { 8, 8 } },
		lobby = { position = { MIDDLE + 2, 44 }, size = { 28, 20 } },
	},
	-- Front yard furniture: paths = x range from street to promenade; pylons = x range.
	paths = { { MIDDLE - 8, MIDDLE }, { MIDDLE + 12, MIDDLE + 20 } },
	pylons = { { MIDDLE - 12, MIDDLE - 9 }, { MIDDLE + 21, MIDDLE + 24 } },
	pedestals = {
		x = { MIDDLE - 28, MIDDLE - 20.8, MIDDLE - 13.6, MIDDLE + 25.6, MIDDLE + 32.8, MIDDLE + 40 },
		order = { 3, 4, 2, 5, 1, 6 }, -- which one a new piece goes on first: beside the gate it is seen most
		z = 10,
		asset = "SM_Display_Pedestal",
		scale = 1.25,
	},
	planters = { x = { MIDDLE - 31.4, MIDDLE + 43.4 }, z = 17 }, -- a drum full of flowers at each end of the front yard
	-- The board about the next city, facing the street: x and height from .. to, and z (M3 K6).
	cityBoard = { x = { MIDDLE + 3.4, MIDDLE + 8.2 }, y = { 3.4, 7.6 }, z = 63.4 },
	-- The table with the blueprints, where studios are planned (BuildController): x, z.
	buildTable = { MIDDLE - 30, 39 },
	-- Where no studio may stand: x0, z0, x1, z1. The yard with its paths, then the lobby and the Green Room.
	reserved = {
		{ MIDDLE - 36, 0, MIDDLE + 48, 44 },
		{ MIDDLE, 44, MIDDLE + 48, 82 },
		{ 0, 0, WIDTH, 4 },
		{ MIDDLE - 63, 0, MIDDLE - 37, 16 }, -- the Encore Stage
	},
	-- The Encore Stage (lib/EncoreStage), left of the yard as seen from the street: its middle. It stands there once
	-- its owner has something out of an Encore case.
	stage = { x = MIDDLE - 50, z = 9.6 },
	-- What people walk round besides the studios: the lobby, the Green Room, the pedestals on both sides, the
	-- pool, the spawn point and the table.
	walls = {
		{ MIDDLE + 2, 44, MIDDLE + 30, 64 },
		{ MIDDLE + 30.4, 45.2, MIDDLE + 46, 79.6 },
		{ MIDDLE - 33, 7, MIDDLE - 9, 19 },
		{ MIDDLE + 21, 7, MIDDLE + 45, 19 },
		{ MIDDLE, 4, MIDDLE + 12, 16 },
		{ MIDDLE - 2, 28, MIDDLE + 6, 36 },
		{ MIDDLE - 33.4, 37.4, MIDDLE - 26.6, 41 },
		{ MIDDLE - 61.6, 4, MIDDLE - 38.4, 13.8 }, -- the Encore Stage
	},
	-- Where the studios of an older save stand, and where the first one is offered: its middle.
	usual = {
		garage_booth = { x = MIDDLE - 20, z = 60, r = 0 },
		practice_room = { x = MIDDLE + 72, z = 62, r = 0 },
		band_room = { x = MIDDLE - 66, z = 64, r = 0 },
		recording_studio = { x = MIDDLE + 126, z = 68, r = 0 },
		pro_studio = { x = MIDDLE - 130, z = 70, r = 0 },
	},
	-- How high the walls are, and the colours of the partition of a control room and of what shows round the carpet
	-- (`floor`, `material`; the carpets are in lib/Carpets, the houses in lib/Houses).
	studios = {
		garage_booth = {
			height = 15,
			wall = "#A55642",
			trim = "#6E6A74",
			floor = "#9A948C",
			material = "Concrete",
		},
		practice_room = {
			height = 16,
			wall = "#F3E7D1",
			trim = "#2E8C86",
			floor = "#2D6F6C",
			material = "Carpet",
		},
		band_room = {
			height = 18,
			wall = "#9A948C",
			trim = "#45434A",
			floor = "#6F4429",
			material = "Carpet",
		},
		recording_studio = {
			height = 20,
			wall = "#D8C09C",
			trim = "#6F4429",
			floor = "#6F4429",
			material = "Carpet",
		},
		pro_studio = {
			height = 22,
			wall = "#F3E7D1",
			trim = "#2B2A2E",
			floor = "#2B2A2E",
			material = "Carpet",
		},
	},
	-- Clients on foot (D36, clients/Route), in plot coordinates; the street has z below 0. They come out
	-- of a station in the gap on either side of the plot and go back there.
	visitors = {
		-- The ways from inside the stations on the left and the right of the plot, where nobody sees
		-- clients appear, to the sidewalk.
		approaches = {
			{ { -8, 13 }, { -8, -2.5 } },
			{ { WIDTH + 8, 13 }, { WIDTH + 8, -2.5 } },
		},
		-- Plots 1 and 4 (index 0 and 3) have the Music Store where a station would be. Both use the one
		-- behind it, on plot 4's side (D37).
		besideStore = {
			[0] = {
				side = 2,
				way = { { WIDTH + 15, -42 - STREET }, { WIDTH + 4, -42 - STREET }, { WIDTH + 4, -2.5 } },
			},
			[3] = { side = 1, way = { { -15, 42 - STREET }, { -4, 42 - STREET }, { -4, -2.5 } } },
		},
		sidewalk = -2.5, -- z they walk on beside the street
		gates = { MIDDLE - 4, MIDDLE + 16 }, -- x of the two paths into the plot; clients take the one nearer to their goal
		yard = 27, -- z where a path ends and the ways part; past the owner's spawn point on either side
		file = 4, -- studs between two of them on the way
		speed = 18, -- studs per second; players walk 16
	},
	-- The Green Room, where clients wait (D53): a deck beside the lobby, open to the promenade, with seats along
	-- its walls. Each place in the line is a sofa for two at x, z and a drum stool at either end of it for the
	-- rest of a band. `look`: the way they all look; x runs to the right as seen from the street. As many as
	-- economy.queue.maxSize, one for a special band, and the extra one of config/robux, which only its owners see.
	lounge = {
		x = { MIDDLE + 30.8, MIDDLE + 45.6 },
		z = { 45.6, 79 },
		aisle = MIDDLE + 38, -- x of the way through the middle
		front = 41.5, -- z in front of it
		cross = 72.6, -- z in front of the place at the back
		places = {
			{ x = MIDDLE + 32.5, z = 53, look = { 1, 0 } },
			{ x = MIDDLE + 43.9, z = 53, look = { -1, 0 } },
			{ x = MIDDLE + 32.5, z = 66.4, look = { 1, 0 } },
			{ x = MIDDLE + 43.9, z = 66.4, look = { -1, 0 } },
			{ x = MIDDLE + 38.2, z = 77, look = { 0, -1 } },
		},
		seat = 3.3, -- between two who sit side by side: their shoulders are 3 wide
	},
	plotsPerServer = 6,
	plotGap = 16,
}

return plot
