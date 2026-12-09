--!strict
-- Port marker colour + shape per connector (ART.md §4). Colours as {r, g, b} 0-255.
export type Shape = "ball" | "wedge" | "diamond" | "block" | "cylinder"
export type PortStyle = { color: { number }, shape: Shape, label: string }

local styles: { [string]: PortStyle } = {
	XLR = { color = { 0xFF, 0xC8, 0x3D }, shape = "ball", label = "XLR" }, -- circle
	TS_QUARTER = { color = { 0x3D, 0xBE, 0x5A }, shape = "wedge", label = "TS" }, -- triangle
	TRS_QUARTER = { color = { 0x2A, 0x3F, 0xA8 }, shape = "diamond", label = "TRS" }, -- diamond
	SPEAKER = { color = { 0xE0, 0x45, 0x3A }, shape = "block", label = "SPK" }, -- square
	POWER = { color = { 0x2B, 0x2B, 0x2B }, shape = "cylinder", label = "PWR" }, -- hexagon (cylinder in M0)
}

return {
	styles = styles,
	ringColor = { 0xFA, 0xF6, 0xEF }, -- light outline ring on every marker (ART.md §4)
}
