--!strict
-- How loud the sounds of the game are (PLAN_SUARA.md). `volume` of a cue: next to the others; `pitch`: how much faster or
-- slower it may be played, so that a sound that is often heard is never quite the same; `apart`: seconds within which
-- it is not played again; `near`: studs up to which it is at its loudest in the world, if not those of world/Sfx; `speed`:
-- faster than it was made is higher, shorter and thinner.
export type Cue = { volume: number, pitch: number, apart: number, near: number?, speed: number? }

local function cue(volume: number, pitch: number?, apart: number?, near: number?, speed: number?): Cue
	return { volume = volume, pitch = pitch or 0.03, apart = apart or 0.08, near = near, speed = speed }
end

return {
	volume = 0.4, -- of all of them
	cues = {
		-- On the screen
		click = cue(0.15, 0.05, 0.04, nil, 1.8), -- hardly there: it is heard hundreds of times
		toggle = cue(0.25, 0.04),
		wrong = cue(0.5, 0.02, 0.25),
		warn = cue(0.5, 0.02, 0.5),
		good = cue(0.5),
		step = cue(0.6, 0),
		-- Cash
		buy = cue(0.8, 0.04),
		sell = cue(0.8, 0.04),
		paid = cue(1, 0.05, nil, 20),
		reward = cue(1, 0, 0.3),
		upgrade = cue(0.8, 0.02),
		hire = cue(0.7, 0.02),
		rare = cue(1, 0, 0.3),
		robux = cue(1, 0, 0.3),
		-- Building
		rise = cue(1, 0.05, 0.2, 45),
		land = cue(1.2, 0.05, 0.2, 45),
		place = cue(0.8, 0.08),
		lift = cue(0.5, 0.06),
		leave = cue(0.9, 0.04, 0.2, 45),
		-- Cables
		grab = cue(0.3, 0.06),
		plug = cue(0.7, 0.05),
		unplug = cue(0.5, 0.05),
		ready = cue(0.7, 0, 0.5),
		-- Clients
		arrive = cue(0.6, 0.03, 1),
		band = cue(1, 0, 1),
		accept = cue(0.4, 0.02),
		session = cue(0.7, 0.02, 0.3),
		-- Others
		ask = cue(0.8, 0, 0.5),
		deal = cue(1, 0, 0.3),
		teleport = cue(0.7, 0.03, 0.5),
	} :: { [string]: Cue },
}
