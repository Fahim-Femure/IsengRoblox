--!strict
-- Decor that is made of parts (D72): twelve pieces for the walls and the floor, from the first studio to the last. They make
-- one studio look different from the next; the first five pieces are in config/decor. Models:
-- art/blender/instruments/decor.py, built by ui/Instruments.
--
-- This is the one place for them: config/decor, shop, deviceVisuals and store take theirs from here. Prices are starting
-- values. What clients pay for comfort has a limit (clients/Satisfaction), so beyond it these are for looks alone.
export type Item = {
	id: string, -- decor_<name>
	name: string,
	use: string, -- on its card in the store
	comfort: number,
	price: number,
	minReputation: number,
	size: { number }, -- studs: x, y, z around its middle, at least what art/blender/instruments/to_parts.py says. What
	-- hangs says more in z: that is how far it comes out, past the acoustic panels (studio/Layout)
	hangs: number?, -- on a wall, its lower edge this high
	flat: boolean?, -- lies on the floor under everything else
}

local list: { Item } = {
	{
		id = "decor_setlist",
		name = "Set List",
		use = "A slate board with tonight's songs. Hangs on a wall.",
		comfort = 1,
		price = 90,
		minReputation = 5,
		size = { 3.1, 3.4, 0.8 },
		hangs = 3.4,
	},
	{
		id = "decor_clock",
		name = "Tempo Clock",
		use = "A metronome that tells the time. Hangs on a wall.",
		comfort = 1,
		price = 150,
		minReputation = 10,
		size = { 2.4, 3.6, 0.8 },
		hangs = 4,
	},
	{
		id = "decor_roadcase",
		name = "Road Case",
		use = "It has seen every city. Stands on the floor.",
		comfort = 1,
		price = 250,
		minReputation = 20,
		size = { 3.3, 2.5, 2.3 },
	},
	{
		id = "decor_pick",
		name = "Pick Rug",
		use = "A rug in the shape of a guitar pick.",
		comfort = 2,
		price = 600,
		minReputation = 40,
		size = { 5.5, 0.2, 5.1 },
		flat = true,
	},
	{
		id = "decor_plant",
		name = "Drum Planter",
		use = "A plant that lives in an old floor tom.",
		comfort = 1,
		price = 1200,
		minReputation = 60,
		size = { 3.2, 5.3, 3.2 },
	},
	{
		id = "decor_gigs",
		name = "Gig Posters",
		use = "Three prints in a row. Hang on a wall.",
		comfort = 2,
		price = 3000,
		minReputation = 100,
		size = { 5, 2.8, 0.6 },
		hangs = 3.8,
	},
	{
		id = "decor_keys",
		name = "Piano Key Rug",
		use = "A long rug to walk up and down the scale.",
		comfort = 2,
		price = 6000,
		minReputation = 150,
		size = { 8.7, 0.2, 3.2 },
		flat = true,
	},
	{
		id = "decor_disc",
		name = "Gold Record",
		use = "In a deep frame, with its plate. Hangs on a wall.",
		comfort = 1,
		price = 15000,
		minReputation = 250,
		size = { 2.7, 3.2, 0.8 },
		hangs = 4,
	},
	{
		id = "decor_shelf",
		name = "Record Shelf",
		use = "Two boards full of records. Hangs on a wall.",
		comfort = 2,
		price = 40000,
		minReputation = 350,
		size = { 4.6, 3, 1 },
		hangs = 4.2,
	},
	{
		id = "decor_sofa",
		name = "Lounge Sofa",
		use = "For whoever waits for their turn to play.",
		comfort = 2,
		price = 90000,
		minReputation = 450,
		size = { 6.3, 2.7, 2.8 },
	},
	{
		id = "decor_spot",
		name = "Stage Lamp",
		use = "From an old theatre. Only for show, it does not shine.",
		comfort = 1,
		price = 300000,
		minReputation = 550,
		size = { 2.2, 6, 2.6 },
	},
	{
		id = "decor_rack",
		name = "Guitar Rack",
		use = "Three guitars to look at. Nobody plays them.",
		comfort = 2,
		price = 1500000,
		minReputation = 700,
		size = { 4.4, 4.1, 2.1 },
	},
}

return {
	list = list,
	growth = 1.2, -- of the price, with every one of them that is owned
}
