--!strict
-- Where every sound lies in the one file that was uploaded to Roblox (seconds). Written by art/sound/sheet.py: change
-- it there. `id` 0: there is no file yet, and the game stays silent.
local sheet: { id: number, cues: { [string]: { { at: number, length: number } } } } = {
	id = 128722599665972,
	cues = {
		click = { { at = 0.50, length = 0.04 } },
		toggle = { { at = 1.04, length = 0.08 } },
		wrong = { { at = 1.62, length = 0.60 } },
		warn = { { at = 2.73, length = 0.80 } },
		good = { { at = 4.03, length = 1.00 } },
		step = { { at = 5.53, length = 1.40 } },
		buy = { { at = 7.43, length = 1.00 } },
		sell = { { at = 8.93, length = 1.10 } },
		paid = { { at = 10.53, length = 0.70 } },
		reward = { { at = 11.73, length = 2.20 } },
		upgrade = { { at = 14.43, length = 1.50 } },
		hire = { { at = 16.43, length = 0.65 } },
		rare = { { at = 17.58, length = 2.44 } },
		robux = { { at = 20.53, length = 2.40 } },
		rise = { { at = 23.43, length = 2.40 } },
		land = { { at = 26.33, length = 1.30 } },
		place = { { at = 28.13, length = 0.38 } },
		lift = { { at = 29.01, length = 0.50 } },
		leave = { { at = 30.01, length = 1.80 } },
		grab = { { at = 32.31, length = 0.30 } },
		plug = { { at = 33.11, length = 0.11 } },
		unplug = { { at = 33.73, length = 0.25 } },
		ready = { { at = 34.48, length = 1.60 } },
		arrive = { { at = 36.58, length = 1.40 } },
		band = { { at = 38.48, length = 2.60 } },
		accept = { { at = 41.58, length = 0.08 } },
		session = { { at = 42.17, length = 1.82 } },
		ask = { { at = 44.50, length = 1.50 } },
		deal = { { at = 46.50, length = 2.00 } },
		teleport = { { at = 49.00, length = 1.05 } },
	},
}

return sheet
