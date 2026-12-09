--!strict
-- One client's visit (D27 K7): waiting -> seated -> playing -> done, or -> left at any point
-- before done. Every transition is checked, and `finish` succeeds exactly once, so a session
-- can never be paid twice.
export type State = "waiting" | "seated" | "playing" | "done" | "left"

export type Session = {
	clientId: number,
	archetypeId: string,
	studioId: string,
	state: State,
	startedAt: number?,
	endsAt: number?,
}

local Session = {}

function Session.new(clientId: number, archetypeId: string, studioId: string): Session
	return { clientId = clientId, archetypeId = archetypeId, studioId = studioId, state = "waiting" }
end

-- The client reached the studio.
function Session.seat(s: Session): (boolean, string?)
	if s.state ~= "waiting" then
		return false, "BAD_STATE"
	end
	s.state = "seated"
	return true, nil
end

function Session.start(s: Session, now: number, durationSeconds: number): (boolean, string?)
	if s.state ~= "seated" then
		return false, "BAD_STATE"
	end
	if not (durationSeconds > 0) then
		return false, "BAD_DURATION"
	end
	s.state = "playing"
	s.startedAt = now
	s.endsAt = now + durationSeconds
	return true, nil
end

-- True exactly once: when a playing session has reached its end time.
function Session.finish(s: Session, now: number): boolean
	if s.state ~= "playing" or s.endsAt == nil or now < (s.endsAt :: number) then
		return false
	end
	s.state = "done"
	return true
end

-- Seconds left while playing, else nil.
function Session.remaining(s: Session, now: number): number?
	if s.state ~= "playing" or s.endsAt == nil then
		return nil
	end
	return math.max(0, (s.endsAt :: number) - now)
end

-- The client leaves without paying (declined, owner left, can't be served).
function Session.leave(s: Session): boolean
	if s.state == "done" or s.state == "left" then
		return false
	end
	s.state = "left"
	return true
end

return Session
