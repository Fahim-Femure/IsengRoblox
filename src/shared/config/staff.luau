--!strict
-- People to hire at the reception desk (M2 K7). Paid once, then on duty for good; the player can send
-- them on a break and back. `npc`: who it is, from the roster of client figures (D28); they no longer
-- come as clients. `at`: where they stand in the lobby, in plot coordinates, and the way they look.
--
-- `work` is slower than a player who pays attention: the game must not play itself (GDD 7.4, checked with
-- tools/pace).
local Types = require("../types")

local staff: { Types.StaffDef } = {
	{
		id = "technician",
		title = "Technician",
		job = "Plugs in every cable your clients need.",
		price = 2500, -- soon after the Practice Room, when three rooms of cables become a chore (D69)
		npc = { id = "c10", name = "Omar", skin = "#A87752", top = "#6E6A74", bottom = "#6E6A74" },
		at = { x = 226.6, z = 54 },
		look = { x = -1, z = 0 },
		work = { 2, 4, 8 }, -- cables plugged or unplugged per second
		says = { "2 cables per second", "4 cables per second", "8 cables per second" },
		upgrades = { { price = 300000, stage = 4 }, { price = 40000000, stage = 5 } },
	},
	{
		id = "receptionist",
		title = "Receptionist",
		job = "Takes clients and starts sessions in studios that are ready.",
		price = 4000,
		npc = { id = "c05", name = "Clara", skin = "#7E573B", top = "#FAF6EF", bottom = "#45434A" },
		at = { x = 216, z = 60.8 },
		look = { x = 0, z = -1 },
		work = { 15, 11, 9 }, -- seconds for each client, once to let them in and once to start
		says = { "15 seconds per client", "11 seconds per client", "9 seconds per client" },
		upgrades = { { price = 450000, stage = 4 }, { price = 60000000, stage = 5 } },
	},
}

return staff
