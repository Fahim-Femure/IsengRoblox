--!strict
-- Colour of every connector: the ring round its socket and its plug (D17, D54), and how its icon looks on the HUD:
-- `marks` are the pins or holes in the middle, as shares of the icon's size; `double`: a second ring, as on a line
-- jack. Colours as {r, g, b} 0-255.
export type PortStyle = { color: { number }, marks: { { number } }, double: boolean?, label: string }

local styles: { [string]: PortStyle } = {
	XLR = {
		color = { 0xFF, 0xC8, 0x3D },
		marks = { { 0, -0.17 }, { -0.15, 0.1 }, { 0.15, 0.1 } },
		label = "XLR",
	},
	TS_QUARTER = { color = { 0x3D, 0xBE, 0x5A }, marks = { { 0, 0 } }, label = "TS" },
	TRS_QUARTER = { color = { 0x3F, 0x63, 0xE0 }, marks = { { 0, 0 } }, double = true, label = "TRS" },
	SPEAKER = { color = { 0xE0, 0x45, 0x3A }, marks = { { 0, -0.15 }, { 0, 0.15 } }, label = "SPK" },
	POWER = { color = { 0x55, 0x55, 0x5C }, marks = { { -0.13, 0 }, { 0.13, 0 } }, label = "PWR" },
}

return {
	styles = styles,
}
