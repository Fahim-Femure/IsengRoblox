--!strict
-- Which studio a waiting client goes to (M2 K2). The player's screen uses it to offer a studio; the
-- server checks the one that was asked for by itself.
local Satisfaction = require("./Satisfaction")
local Types = require("../types")

export type Room = { id: string, defIds: { string }, busy: boolean } -- defIds: the gear placed there
export type Verdict = "OK" | "BUSY" | "GEAR"

local Assign = {}

-- The free studio to take: `current` if it is one of them, else the first.
local function firstFree(list: { Room }, current: string?): string?
	local first: string? = nil
	for _, room in list do
		if not room.busy then
			if room.id == current then
				return room.id
			end
			first = first or room.id
		end
	end
	return first
end

-- `rooms` in the order of the plot; `current` is the studio the player looks at and goes first.
-- OK: free and with the gear for it. BUSY: the only ones with that gear are taken. GEAR: none has it;
-- then a free studio comes back, so the server can say what is missing.
function Assign.choose(
	rooms: { Room },
	items: { Types.RequirementItem },
	current: string?
): (string?, Verdict)
	local fits: { Room } = {}
	for _, room in rooms do
		if Satisfaction.canServe(room.defIds, items) then
			table.insert(fits, room)
		end
	end
	local free = firstFree(fits, current)
	if free then
		return free, "OK"
	elseif #fits > 0 then
		return fits[1].id, "BUSY"
	end
	return firstFree(rooms, current) or (rooms[1] and rooms[1].id), "GEAR"
end

return Assign
