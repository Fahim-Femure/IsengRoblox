--!strict
-- The style of the town (D58, from the page "Gaya Peta" in Figma): it is built out of studio gear, in plain colours of
-- one palette. Lengths in studs. The rules of the design: every surface is SmoothPlastic, Neon only for lamps and for the
-- edge of the plot in front of a player, and no colour of a socket (config/portStyles) anywhere on the street.
local colors = {
	charcoal = "#2B2A2E",
	graphite = "#45434A",
	walnut = "#6F4429",
	cream = "#F3E7D1",
	chalk = "#FAF6EF",
	amber = "#F2A33A",
	tomato = "#DE5A3E",
	mustard = "#E9C24A",
	teal = "#2E8C86",
	-- For the ground and the leaves.
	sage = "#9DB07C",
	moss = "#8BA06C",
	fern = "#66825A",
	linen = "#CDBB9E",
	seam = "#B09F86", -- between two slabs of linen
	aluminium = "#C4BEB6",
	lamp = "#FFE3B0",
}

return {
	colors = colors,
	stripe = 7, -- width of a stripe of lawn
	farStripe = 21, -- the same outside the town
	seam = 10, -- from one seam of a sidewalk to the next
	mark = 24, -- from one level mark on a lane to the next
	tile = 40, -- from one special tile to the next; plain sidewalk in between
	fader = 6, -- from one post of a fader fence to the next
	crossing = 9, -- how long the keys of a crossing are
	hedge = 7, -- width of a bar of the hedge round the town
	-- The edge of the plot in front of a player: a level meter lying down, over and over.
	edge = {
		long = 7.5,
		gap = 0.9,
		colors = {
			colors.cream,
			colors.cream,
			colors.cream,
			colors.cream,
			colors.cream,
			colors.amber,
			colors.amber,
			colors.tomato,
		},
	},
}
