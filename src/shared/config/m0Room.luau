--!strict
-- M0 test room (PLAN.md step 8). Studs, relative to the room origin on the floor top.
-- Front = -Z: the player stands in front and ports face the player.
export type DeviceLayout = {
	id: string,
	defId: string,
	position: { number }, -- x, z of the body centre
	size: { number }, -- x, y, z
	elevation: number, -- height of a table under the body (0 = on the floor)
	color: { number }, -- r, g, b 0-255
}

local layout = {
	floorSize = { 44, 1, 30 },
	floorColor = { 0x8A, 0x6E, 0x52 },
	playerStart = { 0, 3, -11 }, -- character spawn point, facing +Z
	roomSpacing = 64, -- distance between rooms of different players (M0 only; MAP.md takes over in M1)
	clientId = "solo_acoustic_dummy",
	-- Cables the player may use in M0 (no inventory yet).
	availableCables = { "xlr_basic", "xlr_premium", "ts_basic", "ts_premium", "trs_basic", "power_cord" },
	maxReach = 40, -- server: max distance from character to a port it wires
	devices = {
		{
			id = "mic",
			defId = "mic_dynamic",
			position = { -16, 2 },
			size = { 1.2, 5.5, 1.2 },
			elevation = 0,
			color = { 0x3A, 0x3A, 0x40 },
		},
		{
			id = "guitar",
			defId = "guitar_basic",
			position = { -11, 2 },
			size = { 1.6, 4, 0.6 },
			elevation = 0,
			color = { 0x9C, 0x5B, 0x2E },
		},
		{
			id = "amp",
			defId = "amp_basic",
			position = { -5, 2 },
			size = { 4, 3.5, 2 },
			elevation = 0,
			color = { 0x2B, 0x2A, 0x2E },
		},
		{
			id = "mixer",
			defId = "mixer_4ch",
			position = { 4, 2 },
			size = { 7, 1.4, 3 },
			elevation = 2.5,
			color = { 0x5C, 0x62, 0x6B },
		},
		{
			id = "speaker",
			defId = "speaker_small",
			position = { 13, 2 },
			size = { 2.6, 4, 2.4 },
			elevation = 0,
			color = { 0x1E, 0x1E, 0x22 },
		},
		{
			id = "strip",
			defId = "power_strip_4",
			position = { 4, -5 },
			size = { 6, 0.8, 1.4 },
			elevation = 0,
			color = { 0xE8, 0xE4, 0xDA },
		},
	} :: { DeviceLayout },
}

return layout
