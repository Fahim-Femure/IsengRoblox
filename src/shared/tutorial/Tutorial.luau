--!strict
-- First-5-minutes tutorial (GDD 9). The current step is the first step whose condition does not
-- hold yet; progress is computed from game state, so it survives rejoin without extra saves.
local Types = require("../types")

export type Progress = {
	acks: { [string]: boolean }, -- steps the player tapped through ("ack")
	owned: { [string]: number }, -- defId -> copies owned
	placed: { [string]: number }, -- defId -> copies placed in a slot
	accepted: number, -- clients accepted, ever
	ready: boolean, -- the current client's devices all reach the output
	sessions: number, -- sessions finished, ever
}

local Tutorial = {}

function Tutorial.isMet(step: Types.TutorialStep, p: Progress): boolean
	local c = step.condition
	local min = c.min or 1
	if c.kind == "ack" then
		return p.acks[step.id] == true
	elseif c.kind == "owns" then
		return (p.owned[c.defId or ""] or 0) >= min
	elseif c.kind == "placed" then
		return (p.placed[c.defId or ""] or 0) >= min
	elseif c.kind == "accepted" then
		return p.accepted >= min
	elseif c.kind == "ready" then
		return p.ready or p.sessions >= 1
	elseif c.kind == "sessions" then
		return p.sessions >= min
	end
	return false
end

-- The step to show, or nil when the tutorial is complete.
function Tutorial.current(steps: { Types.TutorialStep }, p: Progress): (Types.TutorialStep?, number)
	for index, step in steps do
		if not Tutorial.isMet(step, p) then
			return step, index
		end
	end
	return nil, #steps + 1
end

function Tutorial.textOf(step: Types.TutorialStep, playing: boolean): string
	return if playing and step.playingText then step.playingText else step.text
end

return Tutorial
