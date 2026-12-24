--!strict
-- Where the fixed slots of save version 2 were (x, z inside the studio), so that gear in old saves
-- keeps its place now that it can stand anywhere (D36). Never change these: old saves mean them.
return {
	["garage_booth/src1"] = { 6, 14 },
	["garage_booth/src2"] = { 12, 14 },
	["garage_booth/src3"] = { 18, 14 },
	["garage_booth/rack1"] = { 8, 20 },
	["garage_booth/rack2"] = { 16, 20 },
	["garage_booth/out1"] = { 21, 20 },
	["garage_booth/pwr1"] = { 12, 22 },
	["garage_booth/dec1"] = { 3, 4 },
	["garage_booth/dec2"] = { 21, 4 },
	["practice_room/src1"] = { 6, 13 },
	["practice_room/src2"] = { 11, 13 },
	["practice_room/src3"] = { 16, 13 },
	["practice_room/src4"] = { 21, 13 },
	["practice_room/rack1"] = { 7, 20 },
	["practice_room/rack2"] = { 14, 20 },
	["practice_room/rack3"] = { 21, 20 },
	["practice_room/out1"] = { 3, 20 },
	["practice_room/out2"] = { 25, 20 },
	["practice_room/pwr1"] = { 14, 22 },
	["practice_room/dec1"] = { 3, 4 },
	["practice_room/dec2"] = { 14, 4 },
	["practice_room/dec3"] = { 25, 4 },
} :: { [string]: { number } }
