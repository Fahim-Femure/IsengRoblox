--!strict
-- The special bands (GDD 16, D13-D20, names from D26): fictional, rare, and here for a visit. They play
-- like a kind of ordinary client (`base`, config/archetypes), so a studio that can serve those can serve
-- them. Models: out of plain parts, by art/bands (D75, D76; shared/ui/BandArt).
--
-- When they come is decided by clients/Encore alone. Nothing that can be bought with Robux may ever have a
-- part in it (D13, D47): that would make them paid random items.
export type Grade = {
	id: string,
	displayName: string,
	color: string, -- D17; never near the ports
	ink: string, -- text on it
	chance: number, -- of one of this grade coming, per try
	stage: number, -- from this studio on
	pay: number, -- times what their kind of client pays ...
	minPay: number, -- ... who counts as paying this much at least
	reputation: number, -- on top of what a great session brings (clients/Fame)
	prestiged: boolean?, -- only after the first move to another city
	price: number, -- Cash for a piece of their gear (collection/Collection)
	-- What the very first piece of a player costs instead. The first band comes for certain, around minute
	-- 26; players then have some 600 Cash (tools/pace), and should be able to take something home.
	firstPrice: number?,
	supply: number, -- that many of each piece, in all servers together (D16)
	when: string, -- in the info panel
	floor: Floor,
}
-- The light on the ground under everybody in such a band (server/lib/ClientFigures): the rarer they are, the more of it.
export type Floor = {
	discs: { { number } }, -- how far out it goes, and how clear it is
	rings: { { r: number, n: number, long: number, speed: number } }, -- n strokes that go round, in degrees a second
	sparks: number, -- a second
}
export type Member = { name: string, at: string } -- at: the device they stand at
export type Band = {
	id: string,
	name: string,
	model: string, -- members are CH_<model>_<name>, their gear on its pedestal is SM_Display_<model>
	item: { word: string, asset: string }, -- the piece of gear they sell
	grade: string,
	base: string,
	city: string?, -- plays only there
	members: { Member }, -- the one who speaks for them first
}

-- From the most common to the rarest.
local grades: { Grade } = {
	{
		id = "rare",
		displayName = "Rare",
		color = "#3A9AD9",
		ink = "#1E1D22",
		chance = 0.32,
		stage = 2,
		pay = 3,
		minPay = 70,
		reputation = 2,
		price = 3000,
		firstPrice = 750,
		supply = 5000,
		when = "From your 2nd studio",
		floor = { discs = { { 1.8, 0.4 } }, rings = {}, sparks = 0 },
	},
	{
		id = "epic",
		displayName = "Epic",
		color = "#B8D84A",
		ink = "#1E1D22",
		chance = 0.09,
		stage = 3,
		pay = 5,
		minPay = 170,
		reputation = 3,
		price = 20000,
		supply = 1500,
		when = "Once you have a Band Room",
		floor = { discs = { { 1.7, 0.35 }, { 2.1, 0.72 } }, rings = {}, sparks = 0 },
	},
	{
		id = "legendary",
		displayName = "Legendary",
		color = "#E07A1F",
		ink = "#1E1D22",
		chance = 0.027,
		stage = 3,
		pay = 8,
		minPay = 230,
		reputation = 5,
		price = 120000,
		supply = 500,
		when = "Once you have a Band Room, one per city",
		floor = {
			discs = { { 1.7, 0.3 }, { 2.1, 0.68 } },
			rings = { { r = 2.45, n = 12, long = 0.72, speed = 24 } },
			sparks = 4,
		},
	},
	{
		id = "mythical",
		displayName = "Mythical",
		color = "#A3195B",
		ink = "#FAF6EF",
		chance = 0.007,
		stage = 2,
		pay = 15,
		minPay = 350,
		reputation = 8,
		prestiged = true,
		price = 500000,
		supply = 50,
		when = "After your first move to a new city",
		floor = {
			discs = { { 1.7, 0.25 }, { 2.15, 0.6 }, { 2.95, 0.84 } },
			rings = {
				{ r = 2.4, n = 16, long = 0.5, speed = 20 },
				{ r = 2.95, n = 9, long = 1.3, speed = -32 },
			},
			sparks = 7,
		},
	},
}

local list: { Band } = {
	{
		id = "brittle_coil",
		name = "Brittle Coil",
		model = "BrittleCoil",
		item = { word = "Guitar", asset = "SM_Guitar_Rare_BrittleCoil" },
		grade = "rare",
		base = "punk_trio",
		members = {
			{ name = "Grit", at = "mic_dynamic" },
			{ name = "Sully", at = "bass" },
			{ name = "Ode", at = "drum_kit" },
		},
	},
	{
		id = "tin_basilisk",
		name = "Tin Basilisk",
		model = "TinBasilisk",
		item = { word = "Guitar", asset = "SM_Guitar_Rare_TinBasilisk" },
		grade = "rare",
		base = "metal_four",
		members = {
			{ name = "Vex", at = "mic_dynamic" },
			{ name = "Bram", at = "guitar_basic" },
			{ name = "Ash", at = "bass" },
			{ name = "Thane", at = "drum_kit" },
		},
	},
	{
		id = "brine_fins",
		name = "Brine Fins",
		model = "BrineFins",
		item = { word = "Guitar", asset = "SM_Guitar_Rare_BrineFins" },
		grade = "rare",
		base = "punk_trio",
		members = {
			{ name = "Kai", at = "guitar_basic" },
			{ name = "Mina", at = "guitar_basic" },
			{ name = "Cal", at = "bass" },
			{ name = "Rip", at = "drum_kit" },
		},
	},
	{
		id = "saffron_quay",
		name = "Saffron Quay",
		model = "SaffronQuay",
		item = { word = "Amp", asset = "SM_Amp_Rare_SaffronQuay" },
		grade = "rare",
		base = "garage_duo",
		members = {
			{ name = "Odell", at = "mic_dynamic" },
			{ name = "Otis", at = "guitar_basic" },
			{ name = "Junie", at = "mic_dynamic" },
		},
	},
	{
		id = "cobalt_tea_room",
		name = "Cobalt Tea Room",
		model = "CobaltTeaRoom",
		item = { word = "Guitar", asset = "SM_Guitar_Rare_CobaltTeaRoom" },
		grade = "rare",
		base = "solo_acoustic",
		members = {
			{ name = "Zoltan", at = "guitar_acoustic" },
			{ name = "Mira", at = "mic_dynamic" },
			{ name = "Fenn", at = "guitar_acoustic" },
		},
	},
	{
		id = "vault_daybreak",
		name = "Vault Daybreak",
		model = "VaultDaybreak",
		item = { word = "Mixer", asset = "SM_Mixer_Rare_VaultDaybreak" },
		grade = "rare",
		base = "synth_duo",
		members = {
			{ name = "Zev", at = "synth" },
			{ name = "Sol", at = "controller" },
		},
	},
	{
		id = "gumdrop_signal",
		name = "Gumdrop Signal",
		model = "GumdropSignal",
		item = { word = "Mic", asset = "SM_Mic_Rare_GumdropSignal" },
		grade = "rare",
		base = "podcast_duo",
		members = {
			{ name = "Cleo", at = "mic_dynamic" },
			{ name = "Patty", at = "mic_dynamic" },
			{ name = "Rae", at = "mic_dynamic" },
		},
	},
	{
		id = "willow_bench",
		name = "Willow Bench",
		model = "WillowBench",
		item = { word = "Guitar", asset = "SM_Guitar_Rare_WillowBench" },
		grade = "rare",
		base = "solo_acoustic",
		members = {
			{ name = "Hollis", at = "guitar_acoustic" },
			{ name = "Bea", at = "mic_dynamic" },
		},
	},
	{
		id = "ember_turbine",
		name = "Ember Turbine",
		model = "EmberTurbine",
		item = { word = "Guitar", asset = "SM_Guitar_Epic_EmberTurbine" },
		grade = "epic",
		base = "metal_four",
		members = {
			{ name = "Kade", at = "mic_dynamic" },
			{ name = "Rivo", at = "guitar_basic" },
			{ name = "Bix", at = "bass" },
			{ name = "Moss", at = "drum_kit" },
		},
	},
	{
		id = "moonlit_tram",
		name = "Moonlit Tram",
		model = "MoonlitTram",
		item = { word = "Guitar", asset = "SM_Guitar_Epic_MoonlitTram" },
		grade = "epic",
		base = "solo_acoustic",
		members = {
			{ name = "Lua", at = "guitar_acoustic" },
			{ name = "Teo", at = "mic_dynamic" },
		},
	},
	{
		id = "sugar_satellite",
		name = "Sugar Satellite",
		model = "SugarSatellite",
		item = { word = "Mic", asset = "SM_Mic_Epic_SugarSatellite" },
		grade = "epic",
		base = "podcast_duo",
		members = {
			{ name = "Pippa", at = "mic_dynamic" },
			{ name = "Mimi", at = "mic_dynamic" },
			{ name = "Nova", at = "mic_dynamic" },
		},
	},
	{
		id = "juniper_ferry",
		name = "Juniper Ferry",
		model = "JuniperFerry",
		item = { word = "Guitar", asset = "SM_Guitar_Epic_JuniperFerry" },
		grade = "epic",
		base = "solo_acoustic",
		members = {
			{ name = "Wren", at = "guitar_acoustic" },
			{ name = "Abe", at = "mic_dynamic" },
		},
	},
	-- The second wave (D75): people who wear the place they come from.
	{
		id = "clinker_loom",
		name = "Clinker Loom",
		model = "ClinkerLoom",
		item = { word = "Snare", asset = "SM_Snare_Epic_ClinkerLoom" },
		grade = "epic",
		base = "metal_four",
		members = {
			{ name = "Tarn", at = "mic_dynamic" },
			{ name = "Cog", at = "guitar_basic" },
			{ name = "Sable", at = "bass" },
			{ name = "Hob", at = "drum_kit" },
		},
	},
	{
		id = "indigo_parlor",
		name = "Indigo Parlor",
		model = "IndigoParlor",
		item = { word = "Mic", asset = "SM_Mic_Epic_IndigoParlor" },
		grade = "epic",
		base = "jazz_quartet",
		members = {
			{ name = "Opal", at = "mic_condenser" },
			{ name = "Basil", at = "piano" },
			{ name = "Dov", at = "bass" },
			{ name = "Pim", at = "drum_kit" },
		},
	},
	{
		id = "aphelion_desk",
		name = "Aphelion Desk",
		model = "AphelionDesk",
		item = { word = "Synth", asset = "SM_Synth_Epic_AphelionDesk" },
		grade = "epic",
		base = "synth_duo",
		members = {
			{ name = "Orla", at = "synth" },
			{ name = "Blaise", at = "mic_dynamic" },
			{ name = "Selby", at = "controller" },
			{ name = "Tilda", at = "controller" },
		},
	},
	{
		id = "bitrate_beacon",
		name = "Bitrate Beacon",
		model = "BitrateBeacon",
		item = { word = "Controller", asset = "SM_Controller_Epic_BitrateBeacon" },
		grade = "epic",
		base = "synth_duo",
		members = {
			{ name = "Bo", at = "synth" },
			{ name = "Wick", at = "controller" },
		},
	},
	{
		id = "penthouse_curfew",
		name = "Penthouse Curfew",
		model = "PenthouseCurfew",
		item = { word = "Keyboard", asset = "SM_Keyboard_Epic_PenthouseCurfew" },
		grade = "epic",
		base = "cover_band",
		members = {
			{ name = "Coral", at = "mic_dynamic" },
			{ name = "Dorian", at = "keyboard" },
			{ name = "Gio", at = "bass" },
			{ name = "Tess", at = "drum_kit" },
		},
	},
	{
		id = "static_porch",
		name = "Static Porch",
		model = "StaticPorch",
		item = { word = "Mic", asset = "SM_Mic_Epic_StaticPorch" },
		grade = "epic",
		base = "podcast_duo",
		members = {
			{ name = "Gus", at = "mic_dynamic" },
			{ name = "Maude", at = "mic_dynamic" },
			{ name = "Emmet", at = "mic_dynamic" },
		},
	},
	{
		id = "copper_howl",
		name = "Copper Howl",
		model = "CopperHowl",
		item = { word = "Guitar", asset = "SM_Guitar_Legend_CopperHowl" },
		grade = "legendary",
		base = "metal_four",
		city = "rock",
		members = {
			{ name = "Rook", at = "mic_dynamic" },
			{ name = "Vela", at = "guitar_basic" },
			{ name = "Dune", at = "bass" },
			{ name = "Brann", at = "drum_kit" },
		},
	},
	{
		id = "lantern_quarter",
		name = "Lantern Quarter",
		model = "LanternQuarter",
		item = { word = "Mic", asset = "SM_Mic_Legend_LanternQuarter" },
		grade = "legendary",
		base = "jazz_quartet",
		city = "jazz",
		members = {
			{ name = "Marlo", at = "mic_condenser" },
			{ name = "Ives", at = "piano" },
			{ name = "Saul", at = "bass" },
			{ name = "Tova", at = "drum_kit" },
		},
	},
	{
		id = "neon_abacus",
		name = "Neon Abacus",
		model = "NeonAbacus",
		item = { word = "Synth", asset = "SM_Synth_Legend_NeonAbacus" },
		grade = "legendary",
		base = "synth_duo",
		city = "electronic",
		members = {
			{ name = "Lume", at = "mic_dynamic" },
			{ name = "Kip", at = "synth" },
			{ name = "Pell", at = "controller" },
		},
	},
	{
		id = "starling_avenue",
		name = "Starling Avenue",
		model = "StarlingAvenue",
		item = { word = "Guitar", asset = "SM_Guitar_Legend_StarlingAvenue" },
		grade = "legendary",
		base = "pop_group",
		city = "pop",
		members = {
			{ name = "Juno", at = "mic_dynamic" },
			{ name = "Remy", at = "mic_dynamic" },
			{ name = "Tali", at = "keyboard" },
			{ name = "Nico", at = "mic_dynamic" },
		},
	},
	{
		id = "tidebell",
		name = "Tidebell",
		model = "Tidebell",
		item = { word = "Lyre", asset = "SM_Lyre_Mythic_Tidebell" },
		grade = "mythical",
		base = "solo_acoustic",
		members = {
			{ name = "Maren", at = "mic_dynamic" },
			{ name = "Sefa", at = "guitar_acoustic" },
			{ name = "Ondo", at = "guitar_acoustic" },
		},
	},
}

return {
	-- People who come along to take pictures (clients/Fans).
	fans = { rare = 3, epic = 5, legendary = 8, mythical = 10 },
	grades = grades,
	list = list,
	everySeconds = 480, -- of play between two tries
	firstSeconds = 600, -- the first one, a rare one, comes for certain this long after the second studio
	offerSeconds = 120, -- how long they still sell their gear after they played
	patienceSeconds = 300, -- in the line; others wait economy.queue.patienceSeconds
	holdSeconds = 90, -- so long the best studio is kept for them (clients/Assign), counted from when they sit
}
