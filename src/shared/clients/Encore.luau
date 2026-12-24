--!strict
-- When a special band comes (GDD 16, M3 K2-K4). A clock of its own, apart from the waiting line: what makes
-- ordinary clients come faster (more studios, and one day things bought with Robux) must not bring bands
-- more often. `World` is all it gets to know; never add anything a purchase can change (D13).
--
-- Pure: the caller passes the time that went by and the source of chance.
local config = require("../config/bands")

export type State = {
	clock: number, -- seconds of play since the last try
	met: { [string]: number }, -- how often each band came
}
export type World = {
	stage: number, -- the highest studio stage
	city: string,
	prestiged: boolean, -- has moved to another city before
	here: boolean, -- a band is on the plot now
	servable: () -> { [string]: boolean }, -- the bands the studios have the gear for; only asked on a try
}

local FIRST_STAGE = 2
local MAX_MET = 1e9

local Encore = {}

local known: { [string]: boolean } = {}
for _, band in config.list do
	known[band.id] = true
end

function Encore.new(): State
	return { clock = 0, met = {} }
end

-- What a save holds, or a new state for whatever is not right in it.
function Encore.restore(raw: any): State
	local state = Encore.new()
	if typeof(raw) ~= "table" then
		return state
	end
	local clock = raw.clock
	if typeof(clock) == "number" and clock > 0 and clock < math.huge then
		state.clock = math.min(clock, config.firstSeconds)
	end
	if typeof(raw.met) == "table" then
		for id, times in raw.met do
			if known[id] and typeof(times) == "number" and times >= 1 then
				state.met[id] = math.floor(math.min(times, MAX_MET))
			end
		end
	end
	return state
end

-- One band of this grade that may come, all equally likely. Nil if there is none.
local function pick(grade: config.Grade, world: World, random: () -> number): string?
	if world.stage < grade.stage or (grade.prestiged and not world.prestiged) then
		return nil
	end
	local servable = world.servable()
	local choice = {}
	for _, band in config.list do
		if band.grade == grade.id and servable[band.id] and (band.city == nil or band.city == world.city) then
			table.insert(choice, band.id)
		end
	end
	if #choice == 0 then
		return nil
	end
	return choice[math.min(#choice, math.floor(random() * #choice) + 1)]
end

-- `seconds` of play went by. Returns the id of the band that comes now, if one does.
function Encore.tick(state: State, seconds: number, world: World, random: () -> number): string?
	if world.stage < FIRST_STAGE or world.here then
		return nil
	end
	state.clock += seconds
	local id: string? = nil
	if next(state.met) == nil then
		-- The first one is certain, so that everybody finds out about them.
		if state.clock < config.firstSeconds then
			return nil
		end
		state.clock = config.firstSeconds -- if nobody can be served yet, they come as soon as one can
		id = pick(config.grades[1], world, random)
		if not id then
			return nil
		end
	elseif state.clock >= config.everySeconds then
		-- Each grade has its own part of the numbers from 0 to 1, so its chance is what the panel says.
		local roll, from = random(), 0
		for _, grade in config.grades do
			if roll >= from and roll < from + grade.chance then
				id = pick(grade, world, random)
				break
			end
			from += grade.chance
		end
	else
		return nil
	end
	state.clock = 0
	if id then
		state.met[id] = (state.met[id] or 0) + 1
	end
	return id
end

return Encore
