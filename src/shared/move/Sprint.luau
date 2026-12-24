--!strict
-- When the player runs, and how fast they are at this moment. Pure: MoveController feeds it every frame.
local config = require("../config/movement")

export type Input = {
	moving: boolean,
	key: boolean, -- Shift, or the stick of a gamepad pressed in
	touch: boolean, -- they steer with a thumb
	push: number, -- 0..1, how far the stick is pushed
	allowed: boolean, -- false while the hands are busy: wiring, placing, seated
}
export type State = { share: number, held: number } -- share of a full run; how long the thumb is at the edge

local FULL_PUSH = 0.95

local Sprint = {}

function Sprint.new(): State
	return { share = 0, held = 0 }
end

function Sprint.wants(state: State, input: Input): boolean
	if not (input.allowed and input.moving) then
		return false
	end
	return input.key or (input.touch and state.held >= config.touchSeconds)
end

-- Moves `state` on by `dt` seconds.
function Sprint.step(state: State, input: Input, dt: number)
	local atEdge = input.allowed and input.moving and input.touch and input.push >= FULL_PUSH
	state.held = if atEdge then state.held + dt else 0
	local goal = if Sprint.wants(state, input) then 1 else 0
	state.share += (goal - state.share) * (1 - math.exp(-config.ease * dt))
	if math.abs(goal - state.share) < 0.01 then
		state.share = goal
	end
end

function Sprint.speed(state: State): number
	return config.walk + (config.sprint - config.walk) * state.share
end

function Sprint.view(state: State): number
	return config.fieldOfView + (config.sprintView - config.fieldOfView) * state.share
end

return Sprint
