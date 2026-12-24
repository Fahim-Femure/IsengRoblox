--!strict
-- First-5-minutes tutorial (GDD 9). The current step is the first step whose condition does not
-- hold yet; progress is computed from game state, so it survives rejoin without extra saves.
local Types = require("../types")

export type Progress = {
	claimed: boolean, -- the player has a plot in this server
	acks: { [string]: boolean }, -- steps the player tapped through ("ack")
	owned: { [string]: number }, -- defId -> copies owned
	placed: { [string]: number }, -- defId -> copies placed in a studio
	accepted: number, -- clients accepted, ever
	ready: boolean, -- the current client's devices all reach the output
	sessions: number, -- sessions finished, ever
}

local Tutorial = {}

-- For steps about a list of things: how many are done, and of how many. Nil for other steps.
function Tutorial.count(step: Types.TutorialStep, p: Progress): (number?, number?)
	local c = step.condition
	local have = if c.kind == "ownsAll" then p.owned elseif c.kind == "placedAll" then p.placed else nil
	local defIds = c.defIds
	if not (have and defIds) then
		return nil, nil
	end
	local done = 0
	for _, defId in defIds do
		if (have[defId] or 0) > 0 then
			done += 1
		end
	end
	return done, #defIds
end

function Tutorial.isMet(step: Types.TutorialStep, p: Progress): boolean
	local c = step.condition
	local min = c.min or 1
	if c.kind == "claimed" then
		return p.claimed
	elseif c.kind == "ack" then
		return p.acks[step.id] == true
	elseif c.kind == "ownsAll" or c.kind == "placedAll" then
		local done, total = Tutorial.count(step, p)
		return done ~= nil and done == total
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

function Tutorial.textOf(step: Types.TutorialStep, playing: boolean, p: Progress): string
	if playing and step.playingText then
		return step.playingText
	end
	local done, total = Tutorial.count(step, p)
	return if done then string.format("%s (%d/%d)", step.text, done, total or 0) else step.text
end

return Tutorial
