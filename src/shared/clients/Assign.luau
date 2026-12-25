--!strict
-- Which studio a waiting client goes to (M2 K2, D55). The whole line is looked at together: the higher a client
-- ranks, the better the studio they get, and nobody below them is let into it. The server decides with this; the
-- player's screen shows the same.
local Bands = require("./Bands")
local Fit = require("./Fit")
local Rent = require("./Rent")
local Style = require("./Style")
local Types = require("../types")
local bandConfig = require("../config/bands")

-- defIds: the gear placed there; style: what the studio is known for (config/styles).
export type Room = { id: string, defIds: { string }, busy: boolean, style: string? }
export type Verdict = "OK" | "BUSY" | "UNFIT"
export type Place = { studioId: string?, verdict: Verdict }

-- Of a clients/Queue.Waiting. `holds`: a special band that keeps a studio for itself (Assign.holds).
export type InLine = { id: number, archetypeId: string, special: boolean?, holds: boolean? }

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

-- The kind of studio, its style and the instruments in it all count.
local function payFor(room: Room, archetype: Types.Archetype): number
	return Style.apply(archetype, room.style, room.id).basePay * (1 + Rent.best(room.defIds, archetype.items))
end

-- What this client pays in that studio.
function Assign.payIn(rooms: { Room }, archetype: Types.Archetype, studioId: string): number
	for _, room in rooms do
		if room.id == studioId then
			return payFor(room, archetype)
		end
	end
	return archetype.basePay
end

-- How high a client ranks: special bands by their grade, above everybody else; the others by what they pay.
function Assign.rank(archetype: Types.Archetype): number
	local grade = Bands.gradeOf(archetype.id)
	local level = if grade then table.find(bandConfig.grades, grade) or 0 else 0
	return level * 1e6 + archetype.basePay
end

-- Whether a special band still keeps the best studio for itself. After a while it does not any more, or the
-- studio would stand empty while nobody is there to let the band in.
function Assign.holds(special: boolean?, arrivedAt: number, now: number): boolean
	return special == true and now < arrivedAt + bandConfig.holdSeconds
end

-- The studio in `rooms` where this client pays most (`worst`: least); between equals a free one, then
-- `current`, then the first.
local function best(rooms: { Room }, archetype: Types.Archetype, current: string?, worst: boolean?): Room?
	local found: Room?, foundPay = nil, 0
	for _, room in rooms do
		local pay = payFor(room, archetype)
		local now = found
		if
			now == nil
			or (if worst then pay < foundPay else pay > foundPay)
			or (pay == foundPay and now.busy and not room.busy)
			or (pay == foundPay and now.busy == room.busy and room.id == current)
		then
			found, foundPay = room, pay
		end
	end
	return found
end

-- A studio for everybody in `line`, by the id of the client. `rooms` in the order of the plot; `current` is the
-- studio the player looks at.
-- OK: free and fit for the client (Fit). If everybody who ranks higher has one, it is the best of the rest, else
-- the least good one, so that the others still get theirs.
-- BUSY: the ones that are fit are taken, or kept for a special band; such a band waits for the best one, also if
-- somebody is still in it. UNFIT: none is fit; then a free studio comes back, so the server can say what is missing.
function Assign.plan(
	line: { InLine },
	rooms: { Room },
	archetypes: { [string]: Types.Archetype },
	current: string?
): { [number]: Place }
	local order = table.clone(line)
	table.sort(order, function(a, b)
		local ra, rb = Assign.rank(archetypes[a.archetypeId]), Assign.rank(archetypes[b.archetypeId])
		return if ra ~= rb then ra > rb else a.id < b.id
	end)
	local kept: { [string]: boolean }, taken: { [string]: boolean } = {}, {}
	local places: { [number]: Place } = {}
	for _, w in order do
		local archetype = archetypes[w.archetypeId]
		local fits: { Room }, left: { Room }, free: { Room } = {}, {}, {}
		for _, room in rooms do
			if Fit.check(room.defIds, archetype) == "OK" then
				table.insert(fits, room)
				if not kept[room.id] and (w.holds == true or not room.busy) then
					table.insert(free, room)
					if not taken[room.id] then
						table.insert(left, room)
					end
				end
			end
		end
		local room = best(left, archetype, current) or best(free, archetype, current, true)
		if room then
			taken[room.id] = true
			kept[room.id] = w.holds == true or nil
			places[w.id] = { studioId = room.id, verdict = if room.busy then "BUSY" else "OK" }
		elseif #fits > 0 then
			places[w.id] = { studioId = (best(fits, archetype, nil) :: Room).id, verdict = "BUSY" }
		else
			places[w.id] = {
				studioId = firstFree(rooms, current) or (if rooms[1] then rooms[1].id else nil),
				verdict = "UNFIT",
			}
		end
	end
	return places
end

-- The same for one client, as if nobody else were waiting.
function Assign.choose(rooms: { Room }, archetype: Types.Archetype, current: string?): (string?, Verdict)
	local alone = { id = 1, archetypeId = archetype.id }
	local place = Assign.plan({ alone }, rooms, { [archetype.id] = archetype }, current)[1]
	return place.studioId, place.verdict
end

-- A studio that would be better for this client than `studioId`, if only the right gear stood in it.
function Assign.better(rooms: { Room }, archetype: Types.Archetype, studioId: string): string?
	local unfit: { Room } = {}
	for _, room in rooms do
		if Fit.check(room.defIds, archetype) ~= "OK" then
			table.insert(unfit, room)
		end
	end
	local room = best(unfit, archetype, nil)
	if room and Assign.payIn(rooms, archetype, room.id) > Assign.payIn(rooms, archetype, studioId) then
		return room.id
	end
	return nil
end

-- For the receptionist: the best paying client who can go to their studio now, and that studio. Nil if there is
-- none. A special band is for the player to welcome (M3 K4), and others leave its studio alone. `isHere`: false for
-- who is still on the way; they count for who gets which studio.
function Assign.best(
	waiting: { any },
	rooms: { Room },
	archetypes: { [string]: Types.Archetype },
	isHere: ((w: any) -> boolean)?
): (any?, string?)
	local places = Assign.plan(waiting, rooms, archetypes, nil)
	local chosen, studio, most = nil, nil, 0
	for _, w in waiting do
		local place = places[w.id]
		if place.verdict == "OK" and place.studioId and not w.special and (isHere == nil or isHere(w)) then
			local pay = Assign.payIn(rooms, archetypes[w.archetypeId], place.studioId)
			if pay > most then
				chosen, studio, most = w, place.studioId, pay
			end
		end
	end
	return chosen, studio
end

return Assign
