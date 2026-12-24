--!strict
-- People to hire at the reception desk (M2 K7). Paid once, then on duty for good; the player can send
-- them on a break and back. `npc`: who it is, from the roster of client figures (D28); they no longer
-- come as clients. `at`: where they stand in the lobby, in plot coordinates, and the way they look.
local Types = require("../types")

local staff: { Types.StaffDef } = {
	{
		id = "technician",
		title = "Technician",
		job = "Plugs in every cable your clients need.",
		price = 1800,
		npc = { id = "c10", name = "Omar", skin = "#A87752", top = "#6E6A74", bottom = "#6E6A74" },
		at = { x = 156.6, z = 54 },
		look = { x = -1, z = 0 },
	},
	{
		id = "receptionist",
		title = "Receptionist",
		job = "Takes clients and starts sessions in studios that are ready.",
		price = 3000,
		npc = { id = "c05", name = "Clara", skin = "#7E573B", top = "#FAF6EF", bottom = "#45434A" },
		at = { x = 146, z = 60.8 },
		look = { x = 0, z = -1 },
	},
}

return staff
