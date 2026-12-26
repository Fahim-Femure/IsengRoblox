--!strict
-- How something new on a plot is put together before the eyes of everybody (D54): walls come out of the ground, the
-- front closes them, the treatment goes in, the roof comes down on top and the gear after it. Pure: which part moves
-- when and how far. client/world/Assemble moves the parts.
local Assembly = {}

export type Motion = "rise" | "drop" | "sink" | "appear"
export type Step = { motion: Motion, start: number, spread: number, length: number, reach: number }

-- Seconds after which nobody is shown any more how something was built: they came too late.
Assembly.TOO_LATE = 8
Assembly.LEAVE_SECONDS = 1.1 -- what is taken away is gone after this

-- By the part of a studio (lib/Shells). `spread`: how much later the last piece starts than the first; `reach`:
-- studs it comes from.
local STUDIO: { [string]: Step } = {
	StudioFloor = { motion = "appear", start = 0, spread = 0, length = 0.25, reach = 0 },
	Carpet = { motion = "appear", start = 0, spread = 0, length = 0.25, reach = 0 },
	Walls = { motion = "rise", start = 0.15, spread = 0.45, length = 0.6, reach = 21 },
	Front = { motion = "rise", start = 0.7, spread = 0.5, length = 0.5, reach = 21 },
	Inside = { motion = "drop", start = 1.1, spread = 0.6, length = 0.35, reach = 5 },
	Roof = { motion = "drop", start = 1.6, spread = 0.7, length = 0.6, reach = 16 },
	Items = { motion = "drop", start = 2.5, spread = 0.3, length = 0.45, reach = 6 },
	Other = { motion = "drop", start = 1.2, spread = 0.4, length = 0.4, reach = 4 },
}
local ITEM: Step = { motion = "drop", start = 0, spread = 0, length = 0.45, reach = 5 }
local GROUND: Step = { motion = "rise", start = 0, spread = 0.5, length = 0.6, reach = 7 }
local LEAVE: Step = { motion = "sink", start = 0, spread = 0.35, length = 0.7, reach = 24 }

-- `kind`: "studio", "item", "ground" or "leave"; `section`: of a studio.
function Assembly.step(kind: string, section: string?): Step
	if kind == "studio" then
		return STUDIO[section or "Other"] or STUDIO.Other
	elseif kind == "item" then
		return ITEM
	end
	return if kind == "leave" then LEAVE else GROUND
end

-- When the last piece of this kind of thing has landed.
function Assembly.length(kind: string): number
	local last = 0
	for _, step in if kind == "studio" then STUDIO else { Assembly.step(kind) } do
		last = math.max(last, step.start + step.spread + step.length)
	end
	return last
end

-- A number from 0 to 1 for a place in the world, so that pieces next to each other do not move together.
function Assembly.turn(x: number, z: number): number
	return math.abs(x * 0.37 + z * 0.61) % 1
end

-- How far a piece is off its place `seconds` after the thing began (studs, up is positive), how much can be seen
-- through it (1 = not there), and whether it has arrived. `turn`: Assembly.turn.
function Assembly.pose(step: Step, turn: number, seconds: number): (number, number, boolean)
	local share = (seconds - step.start - turn * step.spread) / step.length
	if share >= 1 then
		return if step.motion == "sink" then -step.reach else 0, if step.motion == "sink" then 1 else 0, true
	elseif step.motion == "sink" then
		local s = math.max(0, share)
		return -step.reach * s * s, s * s, false
	elseif share <= 0 then
		return if step.motion == "rise" then -step.reach else step.reach, 1, false
	elseif step.motion == "appear" then
		return 0, 1 - share, false
	end
	local left = 1 - share
	if step.motion == "rise" then
		-- A little over its place, and back.
		local y = 1 - left ^ 3 + 0.25 * share * left * left
		return -step.reach * (1 - y), math.max(0, 1 - share * 3), false
	end
	-- Falls, and bounces once.
	local fall = share / 0.7
	local y = if fall < 1 then 1 - fall * fall else 0.09 * (1 - (2 * (share - 0.7) / 0.3 - 1) ^ 2)
	return step.reach * y, math.max(0, 1 - share * 3), false
end

return Assembly
