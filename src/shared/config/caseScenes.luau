--!strict
-- How the scenes of the Encore cases being opened look on the screen (D67). What happens in them comes from Blender
-- (cases/scenes); here is only what Blender cannot know: how bright Roblox's lamps and glows have to be, and how long
-- things wait. If a scene is too dark or too bright in Roblox, change `lamp` and `ambient` first.
return {
	origin = Vector3.new(0, 3000, 0), -- where the set stands, far above every town

	-- Strengths, as a share of what the film has.
	lamp = 0.85, -- lamps
	glow = 0.9, -- soft balls of light
	ray = 0.9, -- beams
	ring = 0.8, -- waves of light on the floor
	smoke = 0.8,
	spark = 0.9, -- how thick sparks are

	-- The light of the place while a scene runs. Everything is put back afterwards.
	ambient = "#302C3A",
	bloom = { Intensity = 0.55, Size = 22, Threshold = 0.95 },
	flash = 0.55, -- how much of the flashes of the film
	shine = 0.35, -- how much sky metal mirrors
	blur = 0.35, -- of what is out of focus, 0 to 1
	sharp = 1.6, -- studs in front of and behind the focus that are not blurred

	-- Black around the set.
	dark = "#050509",
	walls = {
		{ at = Vector3.new(0, 20, 42), size = Vector3.new(150, 80, 1) },
		{ at = Vector3.new(0, 20, -42), size = Vector3.new(150, 80, 1) },
		{ at = Vector3.new(60, 20, 0), size = Vector3.new(1, 80, 100) },
		{ at = Vector3.new(-60, 20, 0), size = Vector3.new(1, 80, 100) },
		{ at = Vector3.new(0, 52, 0), size = Vector3.new(150, 1, 100) },
	},

	sparks = 220, -- at most at once, for slow phones
	fade = 0.25, -- seconds of black before and after a scene
	words = 1.2, -- seconds before the end the name comes up
	window = 6, -- seconds an opening waits for Roblox's own window to go away
	patience = 12, -- seconds a set may take to be built; after that the opening is drawn instead
	step = 0.006, -- seconds of work in one frame while a set is built

	-- The asset number of the sound track of all twelve, one after the other in the order of config/cases, each `slot`
	-- seconds long (art/openings/encore_openings_sound.ogg). 0: only blows, out of the sounds Roblox has.
	sound = { id = 115458819245802, slot = 14, volume = 0.6 },
	drift = 0.05, -- studs the camera moves to and fro once the scene is over
}
