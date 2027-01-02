--!strict
-- The songs of the clients: in which file on Roblox each one is, and where in it (seconds). Written by
-- art/music/pack.py: change it there. A client without a song here plays in silence.
export type Song = { id: number, at: number, length: number }

local songs: { [string]: Song } = {
	solo_acoustic = { id = 125532989235530, at = 1.00, length = 20.50 }, -- encore_songs_1
	podcast_duo = { id = 125532989235530, at = 22.50, length = 20.50 }, -- encore_songs_1
	garage_duo = { id = 125532989235530, at = 44.00, length = 20.50 }, -- encore_songs_1
	punk_trio = { id = 125532989235530, at = 65.50, length = 20.50 }, -- encore_songs_1
	cover_band = { id = 125532989235530, at = 87.00, length = 20.50 }, -- encore_songs_1
	metal_four = { id = 125532989235530, at = 108.50, length = 20.50 }, -- encore_songs_1
	synth_duo = { id = 125532989235530, at = 130.00, length = 20.50 }, -- encore_songs_1
	jazz_quartet = { id = 125532989235530, at = 151.50, length = 20.50 }, -- encore_songs_1
	string_duo = { id = 125532989235530, at = 173.00, length = 20.50 }, -- encore_songs_1
	sax_trio = { id = 125532989235530, at = 194.50, length = 20.50 }, -- encore_songs_1
	pop_group = { id = 125532989235530, at = 216.00, length = 20.50 }, -- encore_songs_1
	organ_trio = { id = 125532989235530, at = 237.50, length = 20.50 }, -- encore_songs_1
	vibes_duo = { id = 125532989235530, at = 259.00, length = 20.50 }, -- encore_songs_1
	theremin_duo = { id = 125532989235530, at = 280.50, length = 20.50 }, -- encore_songs_1
	keytar_duo = { id = 125532989235530, at = 302.00, length = 20.50 }, -- encore_songs_1
	brittle_coil = { id = 125532989235530, at = 323.50, length = 20.50 }, -- encore_songs_1
	tin_basilisk = { id = 125532989235530, at = 345.00, length = 20.50 }, -- encore_songs_1
	brine_fins = { id = 125532989235530, at = 366.50, length = 20.50 }, -- encore_songs_1
	saffron_quay = { id = 119324498655170, at = 1.00, length = 20.50 }, -- encore_songs_2
	cobalt_tea_room = { id = 119324498655170, at = 22.50, length = 20.50 }, -- encore_songs_2
	vault_daybreak = { id = 119324498655170, at = 44.00, length = 20.50 }, -- encore_songs_2
	gumdrop_signal = { id = 119324498655170, at = 65.50, length = 20.50 }, -- encore_songs_2
	willow_bench = { id = 119324498655170, at = 87.00, length = 20.50 }, -- encore_songs_2
	ember_turbine = { id = 119324498655170, at = 108.50, length = 20.50 }, -- encore_songs_2
	moonlit_tram = { id = 119324498655170, at = 130.00, length = 20.50 }, -- encore_songs_2
	sugar_satellite = { id = 119324498655170, at = 151.50, length = 20.50 }, -- encore_songs_2
	juniper_ferry = { id = 119324498655170, at = 173.00, length = 20.50 }, -- encore_songs_2
	clinker_loom = { id = 119324498655170, at = 194.50, length = 20.50 }, -- encore_songs_2
	indigo_parlor = { id = 119324498655170, at = 216.00, length = 20.50 }, -- encore_songs_2
	aphelion_desk = { id = 119324498655170, at = 237.50, length = 20.50 }, -- encore_songs_2
	bitrate_beacon = { id = 119324498655170, at = 259.00, length = 20.50 }, -- encore_songs_2
	penthouse_curfew = { id = 119324498655170, at = 280.50, length = 20.50 }, -- encore_songs_2
	static_porch = { id = 119324498655170, at = 302.00, length = 20.50 }, -- encore_songs_2
	copper_howl = { id = 119324498655170, at = 323.50, length = 20.50 }, -- encore_songs_2
	lantern_quarter = { id = 119324498655170, at = 345.00, length = 20.50 }, -- encore_songs_2
	neon_abacus = { id = 119324498655170, at = 366.50, length = 20.50 }, -- encore_songs_2
	starling_avenue = { id = 130508107812728, at = 1.00, length = 20.50 }, -- encore_songs_3
	tidebell = { id = 130508107812728, at = 22.50, length = 20.50 }, -- encore_songs_3
}

return songs
