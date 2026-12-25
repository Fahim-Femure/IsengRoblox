--!strict
-- The films of the Encore cases being opened (D64, art/blender/encore/openings). All twelve are one video, because
-- every upload costs the same; the game jumps to the film it needs (cases/Films).
--
-- `id`: the number Roblox gave the video (PANDUAN_ROBUX.md, part 7). 0 = not uploaded yet: the cases open as they did
-- before, drawn by ui/CaseView. The id is public, it is no secret.
local seconds: { [string]: number } = { legend = 13, mythic = 13.5 } -- how long a film is, by rating

return {
	id = 0,
	slot = 14, -- seconds from the start of a film to the start of the next one
	-- As in the video (timeline.py, FILMS).
	order = {
		"forgefire",
		"stormsplit",
		"frostkeys",
		"prismatica",
		"stonequake",
		"ringfall",
		"goldenhour",
		"jadeserpent",
		"thornrose",
		"halcyon",
		"sirencall",
		"eclipse",
	},
	seconds = seconds,
	black = 0.3, -- seconds of black at the end of a slot; until then the last picture of the film stays
	words = 1.2, -- seconds before the end the name of the instrument appears
	patience = 4, -- seconds to wait for Roblox before the opening is drawn instead
	window = 6, -- seconds to wait at most until Roblox's own purchase window is gone
	keep = 30, -- seconds the video stays loaded after the player has stopped looking at the cases
	volume = 1,
}
