--!strict
-- Where every sound lies in the one file that was uploaded to Roblox (seconds). Written by art/sound/sheet.py: change
-- it there. `id` 0: there is no file yet, and the game stays silent.
local sheet: { id: number, cues: { [string]: { { at: number, length: number } } } } = {
	id = 0,
	cues = {},
}

return sheet
