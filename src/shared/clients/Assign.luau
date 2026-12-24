--!strict
-- Which studio a waiting client goes to (M2 K2). The player's screen uses it to offer a studio; the
-- server checks the one that was asked for by itself.
local Fit = require("./Fit")
local Style = require("./Style")
local Types = require("../types")

-- defIds: the gear placed there; style: what the studio is known for (config/styles).
export type Room = { id: string, defIds: { string }, busy: boolean, style: string? }
export type Verdict = "OK" | "BUSY" | "UNFIT"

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

-- What this client pays in that studio.
function Assign.payIn(rooms: { Room }, archetype: Types.Archetype, studioId: string): number
	for _, room in rooms do
		if room.id == studioId then
			return Style.apply(archetype, room.style, room.id).basePay
		end
	end
	return archetype.basePay
end

-- `rooms` in the order of the plot; `current` is the studio the player looks at. The client goes where
-- they pay most, else to `current`, else to the first.
-- OK: free and fit for the client (Fit). BUSY: the only fit ones are taken. UNFIT: none is; then a free
-- studio comes back, so the server can say what is missing.
function Assign.choose(rooms: { Room }, archetype: Types.Archetype, current: string?): (string?, Verdict)
	local fits: { Room } = {}
	for _, room in rooms do
		if Fit.check(room.defIds, archetype) == "OK" then
			table.insert(fits, room)
		end
	end
	local bestPay = 0
	for _, room in fits do
		if not room.busy then
			bestPay = math.max(bestPay, Style.apply(archetype, room.style, room.id).basePay)
		end
	end
	local paying: { Room } = {}
	for _, room in fits do
		if Style.apply(archetype, room.style, room.id).basePay >= bestPay then
			table.insert(paying, room)
		end
	end
	local free = firstFree(paying, current)
	if free then
		return free, "OK"
	elseif #fits > 0 then
		return fits[1].id, "BUSY"
	end
	return firstFree(rooms, current) or (rooms[1] and rooms[1].id), "UNFIT"
end

-- The best paying client in the line that a free studio can serve, and that studio. Nil if there is none.
-- For the receptionist: a special band is for the player to welcome (M3 K4).
function Assign.best(
	waiting: { any }, -- clients/Queue.Waiting
	rooms: { Room },
	archetypes: { [string]: Types.Archetype }
): (any?, string?)
	local best, bestStudio, bestPay = nil, nil, 0
	for _, w in waiting do
		local archetype = archetypes[w.archetypeId]
		local studioId, verdict = Assign.choose(rooms, archetype, nil)
		if verdict == "OK" and studioId and not w.special then
			local pay = Assign.payIn(rooms, archetype, studioId)
			if pay > bestPay then
				best, bestStudio, bestPay = w, studioId, pay
			end
		end
	end
	return best, bestStudio
end

return Assign
