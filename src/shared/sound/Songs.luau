--!strict
-- The music of a session (PLAN_MUSIK.md): which song, which of several studios is heard, and how the walls and a weak
-- signal change it. Pure; client/world/Music plays it, config/music has the numbers.
local bands = require("../config/bands")
local config = require("../config/music")

export type Song = { id: number, at: number, length: number }
-- A studio where somebody plays. `away`: studs from its walls, 0 inside; `seen`: the camera is in it.
export type Stage = { key: any, away: number, seen: boolean }
export type Tone = { low: number, mid: number, high: number, distortion: number, volume: number }

-- What the player wants to hear, in the order of the key on the HUD.
export type Mode = "all" | "effects" | "none"

local Songs = {}
Songs.MODES = { "all", "effects", "none" } :: { Mode }

function Songs.isMode(value: any): boolean
	return table.find(Songs.MODES, value) ~= nil
end

function Songs.nextMode(mode: Mode): Mode
	local i = table.find(Songs.MODES, mode) or 0
	return Songs.MODES[i % #Songs.MODES + 1]
end

local baseOf: { [string]: string } = {}
for _, band in bands.list do
	baseOf[band.id] = band.base
end

-- `id`: a kind of client or a special band. A band without a song of its own plays that of its kind. A song with the
-- number 0 is not on Roblox yet.
function Songs.of(id: any, songs: { [string]: Song }): Song?
	if type(id) ~= "string" then
		return nil
	end
	for _, name in { id, baseOf[id] } do
		local song = songs[name]
		if song and song.id > 0 then
			return song
		end
	end
	return nil
end

-- Where in its file a song is, this long after it began; nil once it is over.
function Songs.position(song: Song, since: number): number?
	local t = math.max(0, since)
	return if t < song.length - config.fadeOut then song.at + t else nil
end

-- The one studio that is heard: songs on top of each other are only noise. `current`: the one until now; another one
-- has to be clearly nearer.
function Songs.pick(stages: { Stage }, current: any?): Stage?
	local best, least = nil :: Stage?, math.huge
	for _, stage in stages do
		if stage.away >= config.far then
			continue
		end
		local rank = stage.away
		if stage.seen then
			rank -= config.far -- what one looks at comes before where one stands
		end
		if stage.key == current then
			rank -= config.nearer
		end
		if rank < least then
			best, least = stage, rank
		end
	end
	return best
end

-- How much of what the client wants is there.
function Songs.share(score: number, goal: number): number
	return if goal > 0 then math.clamp(score / goal, 0, 1) else 1
end

function Songs.tone(away: number, share: number): Tone
	local weak, walls = config.weak, config.walls
	local wrong = math.clamp((config.good - share) / (config.good - config.bad), 0, 1)
	local out = away > 0
	local near = math.clamp(1 - away / config.far, 0, 1)
	if share <= 0 then
		near, out = 0, true -- nothing is connected: nobody hears them
	end
	local function gain(name: string): number
		return wrong * (weak :: any)[name] + (if out then (walls :: any)[name] else 0)
	end
	return {
		low = gain("low"),
		mid = gain("mid"),
		high = gain("high"),
		distortion = wrong * weak.distortion,
		volume = config.volume * (1 - wrong * (1 - weak.volume)) * (if out
			then config.outside * near * near
			else 1),
	}
end

return Songs
