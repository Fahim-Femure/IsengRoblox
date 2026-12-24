--!strict
-- The visits of one player's clients, at most one per studio (M2 K2). An entry is whatever the caller
-- keeps about a visit, with its `session` (clients/Session) in it.
local Session = require("./Session")

export type Entry = { session: Session.Session, [string]: any }
export type Sessions = { [string]: Entry } -- by studio

local Sessions = {}

function Sessions.new(): Sessions
	return {}
end

-- False if somebody is in that studio already.
function Sessions.open(list: Sessions, entry: Entry): boolean
	local studioId = entry.session.studioId
	if list[studioId] then
		return false
	end
	list[studioId] = entry
	return true
end

-- Takes the visit out of the list and returns it, or nil if the studio is free.
function Sessions.close(list: Sessions, studioId: string): Entry?
	local entry = list[studioId]
	list[studioId] = nil
	return entry
end

-- The visits that end now. Each is returned once, so it can be paid once; it stays in the list until it
-- is closed.
function Sessions.finished(list: Sessions, now: number): { Entry }
	local done = {}
	for _, entry in list do
		if Session.finish(entry.session, now) then
			table.insert(done, entry)
		end
	end
	return done
end

function Sessions.isPlaying(list: Sessions): boolean
	for _, entry in list do
		if entry.session.state == "playing" then
			return true
		end
	end
	return false
end

-- The archetypes in a studio now, as a set.
function Sessions.kinds(list: Sessions): { [string]: boolean }
	local set = {}
	for _, entry in list do
		set[entry.session.archetypeId] = true
	end
	return set
end

function Sessions.count(list: Sessions): number
	local n = 0
	for _ in list do
		n += 1
	end
	return n
end

return Sessions
