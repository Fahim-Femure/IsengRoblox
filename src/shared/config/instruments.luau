--!strict
-- The instruments that are sold for Cash on top of the first ones (D57): eleven kinds, up to five levels. Design: Figma,
-- page "Alat Musik Cash"; models: art/blender/instruments, built by ui/Instruments. A better one does everything the
-- first one of its kind does for a client, sounds better and brings more Cash (`rent`, clients/Rent).
--
-- This is the one place for them: config/devices, shop, deviceVisuals and store take theirs from here.
export type Level = {
	id: string,
	name: string,
	rent: number, -- the share a client pays on top while they play it
	quality: number, -- as config/devices qualityFactor
	minReputation: number,
}
export type Kind = {
	id: string,
	base: string?, -- the first one of the kind, whose sockets it has and whose clients it serves
	stands: { string }?, -- whose clients it serves besides those
	name: string,
	short: string, -- in lists of what a band plays
	use: string, -- on its card in the store
	turned: boolean?, -- in a studio its front looks at whoever plays it
	city: string?, -- only sold to players who live there (config/cities, D71)
	socket: string?, -- without a `base`: a clip mic (nothing said), a "line", or an "instrument" like a guitar
	power: number?, -- what it draws, without a `base`
}
export type Item = {
	id: string, -- <kind>_<level>
	kind: string,
	level: string,
	name: string,
	price: number,
	size: { number }, -- studs: x, y, z around its middle; from art/blender/instruments/to_parts.py
	minReputation: number?, -- instead of the one of its level
}

local levels: { Level } = {
	{ id = "club", name = "Club", rent = 0.05, quality = 0.94, minReputation = 40 },
	{ id = "stage", name = "Stage", rent = 0.1, quality = 0.96, minReputation = 150 },
	{ id = "hall", name = "Hall", rent = 0.2, quality = 0.975, minReputation = 400 },
	{ id = "arena", name = "Arena", rent = 0.35, quality = 0.99, minReputation = 700 },
	{ id = "headliner", name = "Headliner", rent = 0.5, quality = 1, minReputation = 1000 },
}
-- There is one of each instrument of a city, and it is no better or worse than any other.
local ofCity: Level = { id = "city", name = "City", rent = 0.12, quality = 0.95, minReputation = 30 }

local kinds: { Kind } = {
	{
		id = "guitar",
		base = "guitar_basic",
		name = "Electric Guitar",
		short = "Guitar",
		use = "Electric guitar. Into an amp, or a mixer with a Hi-Z input.",
	},
	{
		id = "acoustic",
		base = "guitar_acoustic",
		name = "Acoustic Guitar",
		short = "Guitar",
		use = "Acoustic guitar. Plugs straight into a mixer.",
	},
	{
		id = "bass",
		base = "bass",
		name = "Bass Guitar",
		short = "Bass",
		use = "Bass guitar. Plugs into the big mixer.",
	},
	{
		id = "synth",
		base = "synth",
		name = "Synth",
		short = "Synth",
		use = "Synth. Line input, needs power.",
		turned = true,
	},
	{
		id = "beat",
		base = "controller",
		name = "Beat Controller",
		short = "Beats",
		use = "Beat controller. Line input, needs power.",
		turned = true,
	},
	{
		id = "drums",
		base = "drum_kit",
		name = "Drum Kit",
		short = "Drums",
		use = "Drum kit. Takes 3 mic inputs on your mixer.",
	},
	{
		id = "keys",
		base = "keyboard",
		name = "Keyboard",
		short = "Keys",
		use = "Keyboard. Line input, needs power.",
		turned = true,
	},
	{
		id = "piano",
		base = "piano",
		name = "Piano",
		short = "Piano",
		use = "Piano. Takes 2 line inputs on your mixer.",
		turned = true,
	},
	{
		id = "mic",
		base = "mic_condenser",
		stands = { "mic_dynamic" },
		name = "Vocal Mic",
		short = "Mic",
		use = "Vocal mic. Works for every singer and speaker.",
	},
	{
		id = "sax",
		name = "Saxophone",
		short = "Sax",
		use = "For a Sax Trio. Its clip mic takes a mic input.",
	},
	{
		id = "violin",
		name = "Violin",
		short = "Violin",
		use = "For a String Duo. Its clip mic takes a mic input.",
	},
	{
		id = "organ",
		name = "Rotor Organ",
		short = "Organ",
		use = "For an Organ Trio. Line input, needs power.",
		turned = true,
		city = "rock",
		socket = "line",
		power = 15,
	},
	{
		id = "vibes",
		name = "Vibraphone",
		short = "Vibes",
		use = "For a Vibes Duo. Its clip mic takes a mic input.",
		turned = true,
		city = "jazz",
	},
	{
		id = "theremin",
		name = "Theremin",
		short = "Theremin",
		use = "For a Theremin Duo. Line input, needs power.",
		city = "electronic",
		socket = "line",
		power = 5,
	},
	{
		id = "keytar",
		name = "Keytar",
		short = "Keytar",
		use = "For a Keytar Duo. Plugs in like a guitar.",
		city = "pop",
		socket = "instrument",
	},
}

local function make(kind: string, level: string, name: string, price: number, size: { number }): Item
	return { id = kind .. "_" .. level, kind = kind, level = level, name = name, price = price, size = size }
end

local list: { Item } = {
	make("guitar", "club", "Side Street", 2000, { 1.6, 4.3, 0.7 }),
	make("guitar", "stage", "Stagehand", 30000, { 1.8, 4.3, 0.7 }),
	make("guitar", "hall", "Nightliner", 450000, { 1.6, 4.3, 0.7 }),
	make("guitar", "arena", "Skybox", 5000000, { 2.2, 5.3, 0.7 }),
	make("guitar", "headliner", "Centerpiece", 75000000, { 2, 5.4, 0.7 }),
	make("acoustic", "club", "Porchlight", 1800, { 1.4, 4.1, 0.7 }),
	make("acoustic", "stage", "Longroad", 27000, { 1.7, 4.2, 0.7 }),
	make("acoustic", "hall", "Twin Harbor", 400000, { 1.7, 4.2, 0.7 }),
	make("acoustic", "arena", "Trellis", 4500000, { 2.1, 5.2, 0.7 }),
	make("acoustic", "headliner", "Grand Atelier", 68000000, { 2, 5.2, 0.7 }),
	make("bass", "stage", "Freight", 32000, { 1.6, 5.2, 0.7 }),
	make("bass", "hall", "Archway", 480000, { 1.6, 4.9, 0.7 }),
	make("bass", "arena", "Long Span", 5500000, { 2, 6.4, 0.7 }),
	make("bass", "headliner", "Grand Pillar", 80000000, { 1.9, 6.5, 0.7 }),
	make("synth", "club", "Weekender", 2200, { 3.2, 2.9, 1.2 }),
	make("synth", "stage", "Switchboard", 33000, { 3.5, 3.3, 1.4 }),
	make("synth", "hall", "Control Tower", 500000, { 3.3, 3.5, 1.3 }),
	make("synth", "arena", "Wall of Dials", 5500000, { 4.2, 4.1, 1.4 }),
	make("synth", "headliner", "Grand Clockwork", 82000000, { 4.1, 4, 1.5 }),
	make("beat", "club", "Pocket Grid", 1600, { 1.7, 3.2, 1.4 }),
	make("beat", "stage", "Crosswalk", 24000, { 2.5, 3.1, 1.4 }),
	make("beat", "hall", "Revolving Door", 360000, { 2.6, 3, 1.3 }),
	make("beat", "arena", "Hexhall", 4000000, { 2.6, 3.4, 2.1 }),
	make("beat", "headliner", "Round Table", 60000000, { 2.9, 3.2, 3 }),
	make("drums", "stage", "Corner Kit", 48000, { 5.9, 4.1, 3.7 }),
	make("drums", "hall", "Road Rig", 720000, { 5.5, 4.2, 2.9 }),
	make("drums", "arena", "Full House", 8000000, { 6.7, 5.4, 3.4 }),
	make("drums", "headliner", "Grand Parade", 120000000, { 7, 5.3, 4 }),
	make("keys", "stage", "Second Set", 36000, { 4.1, 3.1, 1.4 }),
	make("keys", "hall", "Drawbridge", 540000, { 4, 3.6, 1.2 }),
	make("keys", "arena", "Wraparound", 6000000, { 5.3, 2.9, 2 }),
	make("keys", "headliner", "Pipe Hall", 90000000, { 4.9, 4.2, 1.4 }),
	make("piano", "stage", "Parlor", 60000, { 5, 4.1, 2.2 }),
	make("piano", "hall", "Baby Grand", 900000, { 5, 5.6, 4.3 }),
	make("piano", "arena", "Glass Grand", 10000000, { 5, 5.6, 4.3 }),
	make("piano", "headliner", "Concert Palace", 150000000, { 5, 5.6, 4.5 }),
	make("mic", "stage", "Ring Leader", 24000, { 1.3, 5.7, 1.3 }),
	make("mic", "hall", "Signal Tower", 360000, { 1.2, 5.8, 1.3 }),
	make("mic", "arena", "Follow Spot", 4000000, { 1.6, 6.5, 1.4 }),
	make("mic", "headliner", "First Voice", 60000000, { 1.4, 6.8, 1.4 }),
	make("sax", "club", "Boardwalk", 2400, { 2.1, 3.4, 1.1 }),
	make("sax", "stage", "Late Show", 36000, { 2.5, 4.1, 1.3 }),
	make("sax", "hall", "Uptown", 540000, { 1.2, 4.1, 1.2 }),
	make("sax", "arena", "Big Avenue", 6000000, { 3, 5.3, 1.7 }),
	make("sax", "headliner", "Grand Marquee", 90000000, { 2.8, 4.6, 1.4 }),
	make("violin", "club", "First Chair", 2600, { 1.2, 3.7, 0.7 }),
	make("violin", "stage", "Courtyard", 39000, { 1.2, 3.8, 0.7 }),
	make("violin", "hall", "Skylight", 590000, { 1.2, 3.6, 0.7 }),
	make("violin", "arena", "Fanfold", 6500000, { 1.5, 4.6, 0.7 }),
	make("violin", "headliner", "Final Bow", 98000000, { 1.5, 4.5, 0.7 }),
	make("organ", "city", "Rotor Organ", 4000, { 4.3, 4.4, 2.3 }),
	make("vibes", "city", "Vibraphone", 900, { 5, 3.5, 2.9 }),
	make("theremin", "city", "Theremin", 700, { 4.4, 5.7, 2 }),
	make("keytar", "city", "Keytar", 900, { 5.8, 4.3, 2.7 }),
}
list[#list - 3].minReputation = 200 -- the organ plays with drums

-- By id: the kind and the level of an item.
local kindOf: { [string]: Kind }, levelOf: { [string]: Level }, step: { [string]: number } = {}, {}, {}
for _, kind in kinds do
	kindOf[kind.id] = kind
end
for i, level in levels do
	levelOf[level.id] = level
	step[level.id] = i
end
levelOf[ofCity.id] = ofCity

return {
	levels = levels,
	kinds = kinds,
	list = list,
	kindOf = kindOf,
	levelOf = levelOf,
	step = step, -- 1 for Club to 5 for Headliner, nil for the instrument of a city
	growth = 1.25, -- of the price, with every one of them that is owned
}
