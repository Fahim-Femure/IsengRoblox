--!strict
-- The Music Store (D37), from the approved Figma design (art/concept/music-store on branch
-- art-2d-concepts). Lot coordinates: x from the left as seen from the street, z away from the street
-- end, y above the lot. One store per server, at the end of the street beside plots 1 and 4.
--
-- `at` is where an item stands (its base), `turn` the way it faces: 0 = the street, 90 = right,
-- -90 = left. `scale` is its size on display.
--
-- Behind the shop lies the Instrument Hall (D57): the better instruments of config/instruments stand there in rows, one
-- block for each kind, the simplest on the left. `hall` below says which block is where; the rest is worked out.
local furnishings = require("./furnishings")
local instruments = require("./instruments")

export type Item = {
	id: string,
	shop: string?, -- entry in config/shop; nil = not for sale yet
	ref: string?, -- device, decor or cable id of that entry
	name: string,
	short: string?, -- on its price tag, where items stand close together
	brief: string?, -- on the narrow cards of a section, if the full name would get too small
	use: string,
	at: { number },
	turn: number,
	scale: number,
	prop: string?, -- built from parts instead of a model (ui/StoreProps)
	gain: string?, -- what it is good for in a few words, large on its card; instruments say how much Cash they bring
	group: string?, -- what stands in one row of the panel
	kind: string?, -- of the instruments: config/instruments
	level: number?, -- 1 to 5
}

export type Section = {
	id: string,
	name: string,
	zones: { { number } }, -- x, z, width, depth of its floor; the first one in the shop, if it has one there
	accent: string,
	icon: string,
	sign: { number }?, -- centre of its sign in the shop: x, y, z
	signTurn: number?,
	signWidth: number?,
	items: { Item },
}

local sections: { Section } = {
	{
		id = "guitars",
		name = "Guitars",
		zones = { { 5, 20, 8, 24 } },
		accent = "#B9844F",
		icon = "guitar",
		sign = { 5.2, 10.4, 37.5 },
		signTurn = 90,
		signWidth = 10.5,
		items = {
			{
				id = "guitar_acoustic",
				shop = "buy_guitar_acoustic",
				ref = "guitar_acoustic",
				group = "acoustic",
				name = "Acoustic Guitar",
				use = "Plugs straight into a mixer. No amp needed.",
				at = { 6.85, 1.1, 24 },
				turn = 90,
				scale = 1.4,
			},
			{
				id = "guitar_basic",
				shop = "buy_guitar_basic",
				ref = "guitar_basic",
				group = "guitar",
				name = "Electric Guitar",
				use = "Into an amp, or a mixer with a Hi-Z input.",
				at = { 6.85, 1.1, 32 },
				turn = 90,
				scale = 1.4,
			},
			{
				id = "bass",
				shop = "buy_bass",
				ref = "bass",
				group = "bass",
				name = "Bass Guitar",
				use = "Low notes for a band. Plugs straight into the big mixer.",
				at = { 6.85, 1.1, 40 },
				turn = 90,
				scale = 0.9,
			},
		},
	},
	{
		id = "microphones",
		name = "Microphones",
		zones = { { 51, 20, 8, 12 } },
		accent = "#2E8C86",
		icon = "mic",
		sign = { 58.8, 9, 25.3 },
		signTurn = -90,
		signWidth = 13,
		items = {
			{
				id = "mic_dynamic",
				shop = "buy_mic_dynamic",
				ref = "mic_dynamic",
				name = "Dynamic Mic",
				use = "Sends a voice to your mixer.",
				at = { 57.3, 3.82, 23 },
				turn = -90,
				scale = 1.5,
			},
			{
				id = "mic_broadcast",
				shop = "buy_mic_broadcast",
				ref = "mic_broadcast",
				name = "Broadcast Mic",
				short = "Broadcast",
				use = "A clearer voice. Works for anyone who needs a mic.",
				at = { 57.3, 3.1, 27.7 },
				turn = -90,
				scale = 0.65,
			},
			{
				id = "mic_condenser",
				shop = "buy_mic_condenser",
				ref = "mic_condenser",
				name = "Condenser Mic",
				short = "Condenser",
				use = "The clearest mic. A Jazz Quartet asks for it.",
				at = { 57.3, 3.1, 30.5 },
				turn = -90,
				scale = 0.65,
			},
		},
	},
	{
		id = "mixers",
		name = "Mixers & Amps",
		zones = { { 16, 48, 32, 11 } },
		accent = "#3D3A5A",
		icon = "mixer",
		sign = { 32, 9, 58.8 },
		signTurn = 0,
		signWidth = 16.5,
		items = {
			{
				id = "mixer_2ch",
				shop = "buy_mixer_2ch",
				ref = "mixer_2ch",
				gain = "2 inputs",
				name = "2-Channel Mixer",
				use = "Takes a mic and a guitar or bass, without an amp.",
				at = { 20, 2.9, 57.4 },
				turn = 0,
				scale = 2.2,
			},
			{
				id = "mixer_4ch",
				shop = "buy_mixer_4ch",
				ref = "mixer_4ch",
				gain = "4 inputs",
				name = "4-Channel Mixer",
				use = "Takes 2 mics and 2 lines. A guitar needs an amp here.",
				at = { 28, 2.9, 57.4 },
				turn = 0,
				scale = 1.8,
			},
			{
				id = "amp_basic",
				shop = "buy_amp_basic",
				ref = "amp_basic",
				gain = "For electric guitars",
				name = "Guitar Amp",
				use = "Brings an electric guitar to your mixer.",
				at = { 36, 2.9, 57.4 },
				turn = 0,
				scale = 1.25,
			},
			{
				id = "mixer_8ch",
				shop = "buy_mixer_8ch",
				ref = "mixer_8ch",
				gain = "8 inputs",
				name = "8-Channel Mixer",
				use = "Room for a whole band, drums included.",
				at = { 44, 2.9, 57.4 },
				turn = 0,
				scale = 0.9,
			},
			{
				id = "mixer_16ch",
				shop = "buy_mixer_16ch",
				ref = "mixer_16ch",
				gain = "14 inputs",
				name = "Studio Console",
				use = "14 inputs: every band stays plugged in.",
				at = { 32, 2.9, 51 },
				turn = 0,
				scale = 0.8,
			},
		},
	},
	{
		id = "speakers",
		name = "Speakers",
		zones = { { 51, 32, 8, 12 } },
		accent = "#D8C09C",
		icon = "speaker",
		sign = { 58.8, 9, 37.8 },
		signTurn = -90,
		signWidth = 10.5,
		items = {
			{
				id = "speaker_small",
				shop = "buy_speaker_small",
				ref = "speaker_small",
				gain = "Plays your mix",
				name = "Small Active Speaker",
				use = "Plays your mix in the room.",
				at = { 57.4, 3.1, 35 },
				turn = -90,
				scale = 1.6,
			},
			{
				id = "monitor",
				shop = "buy_monitor",
				ref = "monitor",
				gain = "Clearest sound",
				name = "Studio Monitor",
				use = "The clearest speaker. Plays your mix in the room.",
				at = { 57.4, 3.1, 41 },
				turn = -90,
				scale = 0.6,
			},
		},
	},
	{
		id = "cables",
		name = "Cables & Power",
		zones = { { 24, 32, 16, 8 } },
		accent = "#6E6A74",
		icon = "plug",
		sign = { 32, 1.2, 34.05 },
		signTurn = 0,
		signWidth = 11.5,
		items = {
			{
				id = "power_strip_4",
				shop = "buy_power_strip_4",
				ref = "power_strip_4",
				gain = "4 sockets",
				name = "Power Strip",
				use = "Powers up to 4 devices.",
				at = { 28, 2.82, 35.15 },
				turn = 0,
				scale = 1.3,
			},
			{
				id = "power_strip_6",
				shop = "buy_power_strip_6",
				ref = "power_strip_6",
				gain = "6 sockets",
				name = "Big Power Strip",
				short = "Big Strip",
				use = "Powers 6 devices, two amps among them.",
				at = { 32, 2.82, 36.9 },
				turn = 180,
				scale = 0.7,
			},
			{
				id = "patch_panel",
				shop = "buy_patch_panel",
				ref = "patch_panel",
				gain = "8 cables into 1",
				name = "Patch Panel",
				use = "8 cables in, 1 cable out to your mixer. Needs no power.",
				at = { 36.2, 2.82, 36.9 },
				turn = 180,
				scale = 0.6,
			},
			{
				id = "xlr_premium",
				shop = "unlock_xlr_premium",
				ref = "xlr_premium",
				gain = "Less noise",
				name = "Premium XLR Cable",
				short = "XLR Cable",
				use = "Less noise on every mic cable. Buy once.",
				at = { 32, 2.82, 35.15 },
				turn = 0,
				scale = 1,
				prop = "coil",
			},
			{
				id = "ts_premium",
				shop = "unlock_ts_premium",
				ref = "ts_premium",
				gain = "Less noise",
				name = "Premium Instrument Cable",
				short = "Instr. Cable",
				brief = "Premium Instr. Cable",
				use = "Less noise on every guitar cable. Buy once.",
				at = { 36, 2.82, 35.15 },
				turn = 0,
				scale = 1,
				prop = "coil",
			},
		},
	},
	{
		id = "decor",
		name = "Decor",
		zones = { { 5, 44, 11, 15 } },
		accent = "#A55642",
		icon = "lamp",
		sign = { 10.5, 9, 58.8 },
		signTurn = 0,
		signWidth = 9,
		items = {
			{
				id = "poster_band",
				shop = "buy_poster_band",
				ref = "poster_band",
				gain = "+1 Comfort",
				name = "Band Poster",
				use = "Adds 1 comfort to a studio.",
				at = { 8, 2.7, 58.6 },
				turn = 0,
				scale = 1.4,
			},
			{
				id = "diffuser",
				shop = "buy_diffuser",
				ref = "diffuser",
				gain = "+3% Signal",
				name = "Wall Diffuser",
				short = "Diffuser",
				use = "Adds 3% signal to a studio, up to 15% in all.",
				at = { 12, 3.4, 58.7 },
				turn = 0,
				scale = 0.8,
			},
			{
				id = "rug_round",
				shop = "buy_rug_round",
				ref = "rug_round",
				gain = "+2 Comfort",
				name = "Round Rug",
				use = "Adds 2 comfort to a studio.",
				at = { 11, 0.42, 50 },
				turn = 0,
				scale = 1.5,
			},
			{
				id = "lamp_floor",
				shop = "buy_lamp_floor",
				ref = "lamp_floor",
				gain = "+1 Comfort",
				name = "Floor Lamp",
				use = "Adds 1 comfort to a studio.",
				at = { 14, 0.42, 57.2 },
				turn = 0,
				scale = 1.5,
			},
			{
				id = "bass_trap",
				shop = "buy_bass_trap",
				ref = "bass_trap",
				gain = "+3% Signal",
				name = "Bass Trap",
				use = "Adds 3% signal to a studio, up to 15% in all.",
				at = { 7.2, 0.42, 54 },
				turn = 0,
				scale = 0.8,
			},
		},
	},
	{
		id = "drums",
		name = "Drums & Beats",
		zones = {},
		accent = "#E9C24A",
		icon = "drums",
		items = {
			{
				id = "drum_kit",
				shop = "buy_drum_kit",
				ref = "drum_kit",
				group = "drums",
				name = "Drum Kit",
				use = "The heart of a band. Takes 3 mic inputs on your mixer.",
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 1,
			},
			{
				id = "controller",
				shop = "buy_controller",
				ref = "controller",
				group = "beat",
				name = "Beat Controller",
				short = "Beats",
				use = "Beats for a synth duo. Line input, needs power.",
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 1,
			},
			{
				id = "backing_player",
				shop = "buy_backing_player",
				ref = "backing_player",
				name = "Backing Player",
				short = "Backing",
				use = "Plays along with a Pop Group. Line input, needs power.",
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 0.9,
			},
		},
	},
	{
		id = "keys",
		name = "Keys & Synths",
		zones = {},
		accent = "#2F6FA8",
		icon = "keys",
		items = {
			{
				id = "keyboard",
				shop = "buy_keyboard",
				ref = "keyboard",
				group = "keys",
				name = "Keyboard",
				use = "Plugs into a line input. Needs power.",
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 1,
			},
			{
				id = "synth",
				shop = "buy_synth",
				ref = "synth",
				group = "synth",
				name = "Synth",
				use = "Plugs into a line input. Needs power.",
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 1,
			},
			{
				id = "piano",
				shop = "buy_piano",
				ref = "piano",
				group = "piano",
				name = "Piano",
				use = "For jazz. Takes 2 line inputs on your mixer.",
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 1,
			},
		},
	},
	{
		id = "winds",
		name = "Sax & Violin",
		zones = {},
		accent = "#B06A5C",
		icon = "sax",
		items = {},
	},
	{
		-- One instrument from every city, for all to see and only for those who live there (D71).
		id = "cities",
		name = "City Specials",
		zones = {},
		accent = "#7A75B0",
		icon = "tour",
		items = {
			{
				id = "organ_city",
				shop = "buy_organ_city",
				ref = "organ_city",
				name = instruments.kindOf.organ.name,
				use = instruments.kindOf.organ.use,
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 0.74,
				kind = "organ",
			},
			{
				id = "vibes_city",
				shop = "buy_vibes_city",
				ref = "vibes_city",
				name = instruments.kindOf.vibes.name,
				use = instruments.kindOf.vibes.use,
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 0.74,
				kind = "vibes",
			},
			{
				id = "theremin_city",
				shop = "buy_theremin_city",
				ref = "theremin_city",
				name = instruments.kindOf.theremin.name,
				use = instruments.kindOf.theremin.use,
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 0.74,
				kind = "theremin",
			},
			{
				id = "keytar_city",
				shop = "buy_keytar_city",
				ref = "keytar_city",
				name = instruments.kindOf.keytar.name,
				use = instruments.kindOf.keytar.use,
				at = { 0, 0, 0 }, -- see `hall`
				turn = 0,
				scale = 0.74,
				kind = "keytar",
			},
		},
	},
}

-- The Instrument Hall: rows from the front to the back, each made of blocks from the left. `wide`: studs for each item.
-- A block shows the items of a section that are listed, or all levels of a kind.
export type Block = {
	section: string,
	kind: string?,
	first: { string }?,
	wide: number,
	name: string,
	icon: string,
}
export type Row = { z: number, blocks: { Block } }
local hall: { x0: number, x1: number, z0: number, z1: number, height: number, rows: { Row } } = {
	x0 = 4,
	x1 = 60,
	z0 = 60,
	z1 = 136,
	height = 16,
	rows = {
		{
			z = 70,
			blocks = {
				{
					section = "drums",
					first = { "drum_kit", "controller", "backing_player" },
					wide = 5,
					name = "Drums & Beats",
					icon = "drums",
				},
				{
					section = "keys",
					first = { "keyboard", "synth", "piano" },
					wide = 5.3,
					name = "Keys & Synths",
					icon = "keys",
				},
				{ section = "microphones", kind = "mic", wide = 3.1, name = "Vocal Mics", icon = "mic" },
			},
		},
		{
			z = 80,
			blocks = {
				{
					section = "guitars",
					kind = "acoustic",
					wide = 3.1,
					name = "Acoustic Guitars",
					icon = "guitar",
				},
				{
					section = "guitars",
					kind = "guitar",
					wide = 3.1,
					name = "Electric Guitars",
					icon = "guitar",
				},
				{ section = "guitars", kind = "bass", wide = 3.1, name = "Bass Guitars", icon = "guitar" },
			},
		},
		{
			z = 90,
			blocks = {
				{ section = "keys", kind = "synth", wide = 5, name = "Synths", icon = "keys" },
				{ section = "winds", kind = "sax", wide = 3.6, name = "Saxophones", icon = "sax" },
			},
		},
		{
			z = 100,
			blocks = {
				{ section = "drums", kind = "beat", wide = 3.7, name = "Beat Controllers", icon = "mixer" },
				{ section = "winds", kind = "violin", wide = 3.1, name = "Violins", icon = "violin" },
			},
		},
		{
			z = 110,
			blocks = {
				{ section = "keys", kind = "keys", wide = 5.8, name = "Keyboards", icon = "keys" },
				{ section = "keys", kind = "piano", wide = 5.8, name = "Pianos", icon = "keys" },
			},
		},
		{
			z = 120,
			blocks = {
				{ section = "drums", kind = "drums", wide = 7.9, name = "Drum Kits", icon = "drums" },
				{
					section = "cities",
					first = { "organ_city", "vibes_city", "theremin_city", "keytar_city" },
					wide = 4.4,
					name = "City Specials",
					icon = "tour",
				},
			},
		},
		{
			z = 130,
			blocks = {
				{ section = "decor", first = {}, wide = 4.1, name = "Decor", icon = "lamp" }, -- config/furnishings
			},
		},
	},
}
local HALL_LEFT, BLOCK_GAP = 6, 0.8 -- studs: where a row begins, and between two blocks
local ROW_DEPTH = 9.6 -- of the floor that belongs to a row
local ON_PLINTH = 0.6 -- height of a plinth, for all but what is as large as a drum kit
local LOW = 0.3
local SHRINK: { [string]: number } = { drums = 0.82, piano = 0.86 } -- the largest take less room on display

local function sectionOf(id: string): Section
	for _, section in sections do
		if section.id == id then
			return section
		end
	end
	error("no section " .. id)
end

-- The decor of config/furnishings, all in one row, the large ones smaller than they are.
local SHOWN_WIDE = 3.4
do
	local block = hall.rows[#hall.rows].blocks[1]
	local decor = sectionOf(block.section)
	for _, made in furnishings.list do
		table.insert(block.first :: { string }, made.id)
		table.insert(decor.items, {
			id = made.id,
			shop = "buy_" .. made.id,
			ref = made.id,
			gain = string.format("+%d Comfort", made.comfort),
			name = made.name,
			use = made.use,
			at = { 0, 0, 0 },
			turn = 0,
			scale = math.min(1, math.floor(SHOWN_WIDE / made.size[1] * 100) / 100),
			kind = "decor",
		})
	end
end

export type HallSign = { name: string, icon: string, accent: string, at: { number }, width: number }
local signs: { HallSign } = {}

for _, row in hall.rows do
	local x = HALL_LEFT
	for _, block in row.blocks do
		local section = sectionOf(block.section)
		local shown: { Item } = {}
		for _, id in block.first or {} do
			for _, item in section.items do
				if item.id == id then
					table.insert(shown, item)
				end
			end
		end
		for _, made in instruments.list do
			if made.kind == block.kind then
				local item: Item = {
					id = made.id,
					shop = "buy_" .. made.id,
					ref = made.id,
					name = made.name,
					use = instruments.kindOf[made.kind].use,
					at = { 0, 0, 0 },
					turn = 0,
					scale = SHRINK[made.kind] or 1,
					group = made.kind,
					kind = made.kind,
					level = instruments.step[made.level],
				}
				table.insert(section.items, item)
				table.insert(shown, item)
			end
		end
		local wide = #shown * block.wide
		for i, item in shown do
			item.at = { x + (i - 0.5) * block.wide, if block.wide > 5.5 then LOW else ON_PLINTH, row.z }
		end
		table.insert(section.zones, { x, row.z - ROW_DEPTH / 2, wide, ROW_DEPTH })
		table.insert(signs, {
			name = block.name,
			icon = block.icon,
			accent = section.accent,
			at = { x + wide / 2, 9.4, row.z + 2.6 },
			width = math.min(wide, #block.name * 0.62 + 3.4),
		})
		x += wide + BLOCK_GAP
	end
end

-- In a panel everything of one kind stands together, the first one of it before the better ones.
for _, section in sections do
	local rank: { [string]: number } = {}
	local before: { [any]: number } = {} -- table.sort does not keep the order of equals
	for i, item in section.items do
		local group = item.group or "all"
		rank[group] = rank[group] or i
		before[item] = i
	end
	table.sort(section.items, function(a, b)
		local ra, rb = rank[a.group or "all"], rank[b.group or "all"]
		if ra ~= rb then
			return ra < rb
		end
		local la, lb = a.level or 0, b.level or 0
		return if la ~= lb then la < lb else before[a] < before[b]
	end)
end

return {
	size = { 64, hall.z1 + 8 }, -- the lot, x and z
	gap = 8, -- between the lot and the first plots
	building = { x0 = 4, x1 = 60, z0 = 16, z1 = hall.z1 },
	hall = hall,
	signs = signs, -- over the blocks of the hall
	doorway = { 48.5, 58.5 }, -- x of the way from the shop into the hall
	arrive = { 32, 6 }, -- where players land who take the teleport, looking at the door
	door = { 32, 17 },
	-- The counter beside the door (D59): x, z of its middle, and how near one has to be. Everything the store sells can be
	-- seen and bought there, without walking round.
	cashier = { x = 20, z = 23.5, reach = 11 },
	near = 4.5, -- studs to an item that bring up its card
	leave = 10, -- studs that put it away again
	tagReach = 20, -- studs from which price tags show; they fade over the second half
	sections = sections,
}
