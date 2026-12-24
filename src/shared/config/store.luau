--!strict
-- The Music Store (D37), from the approved Figma design (art/concept/music-store on branch
-- art-2d-concepts). Lot coordinates: x from the left as seen from the street, z away from the street
-- end, y above the lot. One store per server, at the end of the street beside plots 1 and 4.
--
-- `at` is where an item stands (its base), `turn` the way it faces: 0 = the street, 90 = right,
-- -90 = left. `scale` is its size on display.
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
}

export type Section = {
	id: string,
	name: string,
	zone: { number }, -- x, z, width, depth of its floor
	accent: string,
	icon: string,
	sign: { number }, -- centre of its sign: x, y, z
	signTurn: number,
	signWidth: number,
	items: { Item },
}

local SOON = "Not for sale yet."

local function soon(id: string, name: string, at: { number }, turn: number, prop: string?): Item
	return {
		id = id,
		shop = nil,
		ref = nil,
		name = name,
		use = SOON,
		at = at,
		turn = turn,
		scale = 1,
		prop = prop or "case",
	}
end

local sections: { Section } = {
	{
		id = "guitars",
		name = "Guitars",
		zone = { 5, 20, 8, 24 },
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
				name = "Electric Guitar",
				use = "Plays through a guitar amp.",
				at = { 6.85, 1.1, 32 },
				turn = 90,
				scale = 1.4,
			},
			{
				id = "bass",
				shop = "buy_bass",
				ref = "bass",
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
		zone = { 51, 20, 8, 12 },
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
			soon("mic_condenser", "Condenser Mic", { 57.3, 3.1, 29 }, -90),
		},
	},
	{
		id = "mixers",
		name = "Mixers & Amps",
		zone = { 16, 48, 32, 11 },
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
				name = "2-Channel Mixer",
				use = "Mixes 2 sources into one speaker feed.",
				at = { 20, 2.9, 57.4 },
				turn = 0,
				scale = 2.2,
			},
			{
				id = "mixer_4ch",
				shop = "buy_mixer_4ch",
				ref = "mixer_4ch",
				name = "4-Channel Mixer",
				use = "Mixes up to 4 sources at once.",
				at = { 28, 2.9, 57.4 },
				turn = 0,
				scale = 1.8,
			},
			{
				id = "amp_basic",
				shop = "buy_amp_basic",
				ref = "amp_basic",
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
				name = "8-Channel Mixer",
				use = "Room for a whole band, drums included.",
				at = { 44, 2.9, 57.4 },
				turn = 0,
				scale = 0.9,
			},
		},
	},
	{
		id = "speakers",
		name = "Speakers",
		zone = { 51, 32, 8, 12 },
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
				name = "Small Active Speaker",
				use = "Plays your mix in the room.",
				at = { 57.4, 3.1, 35 },
				turn = -90,
				scale = 1.6,
			},
			soon("monitor", "Studio Monitor", { 57.4, 3.1, 41 }, -90),
		},
	},
	{
		id = "cables",
		name = "Cables & Power",
		zone = { 24, 32, 16, 8 },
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
				name = "Big Power Strip",
				short = "Big Strip",
				use = "Powers 6 devices, two amps among them.",
				at = { 32, 2.82, 36.9 },
				turn = 180,
				scale = 0.7,
			},
			{
				id = "xlr_premium",
				shop = "unlock_xlr_premium",
				ref = "xlr_premium",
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
		zone = { 5, 44, 11, 15 },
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
				name = "Band Poster",
				use = "Adds 1 comfort to a studio.",
				at = { 8, 2.7, 58.6 },
				turn = 0,
				scale = 1.4,
			},
			{
				id = "rug_round",
				shop = "buy_rug_round",
				ref = "rug_round",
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
				name = "Floor Lamp",
				use = "Adds 1 comfort to a studio.",
				at = { 14, 0.42, 57.2 },
				turn = 0,
				scale = 1.5,
			},
		},
	},
	{
		id = "drums",
		name = "Drums & Keys",
		zone = { 48, 44, 11, 15 },
		accent = "#E9C24A",
		icon = "drums",
		sign = { 51.6, 9, 58.8 },
		signTurn = 0,
		signWidth = 13.5,
		items = {
			{
				id = "drum_kit",
				shop = "buy_drum_kit",
				ref = "drum_kit",
				name = "Drum Kit",
				use = "The heart of a band. Takes 3 mic inputs on your mixer.",
				at = { 53.2, 0.5, 54.5 },
				turn = 0,
				scale = 1,
			},
			{
				id = "keyboard",
				shop = "buy_keyboard",
				ref = "keyboard",
				name = "Keyboard",
				use = "Plugs into a line input. Needs power.",
				at = { 53.8, 0.5, 48.4 },
				turn = 0,
				scale = 1,
			},
		},
	},
}

return {
	size = { 64, 64 }, -- the lot, x and z
	gap = 8, -- between the lot and the first plots
	building = { x0 = 4, x1 = 60, z0 = 16, z1 = 60 },
	arrive = { 32, 6 }, -- where players land who take the teleport, looking at the door
	door = { 32, 17 },
	near = 4.5, -- studs to an item that bring up its card
	leave = 10, -- studs that put it away again
	tagReach = 20, -- studs from which price tags show; they fade over the second half
	sections = sections,
}
