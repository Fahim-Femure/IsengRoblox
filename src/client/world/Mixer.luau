--!strict
-- Every sound of the game goes through one of two channels, so that a player can turn them off (the key on the HUD):
-- the music of the sessions, and everything else, the steps of the characters too. The server keeps the choice
-- (sound/Songs.Mode).
local SoundService = game:GetService("SoundService")

export type Channel = "Music" | "Effects"

local Mixer = {}

local channels: { [string]: SoundGroup } = {}
local mode = "all"

local function volumeOf(name: string): number
	return if mode == "all" or (mode == "effects" and name == "Effects") then 1 else 0
end

local function channel(name: Channel): SoundGroup
	local group = channels[name]
	if not group then
		group = Instance.new("SoundGroup")
		group.Name = name
		group.Volume = volumeOf(name)
		group.Parent = SoundService
		channels[name] = group
	end
	return group
end

function Mixer.route(sound: Sound, name: Channel)
	sound.SoundGroup = channel(name)
end

function Mixer.set(wanted: string)
	mode = wanted
	for name, group in channels do
		group.Volume = volumeOf(name)
	end
end

function Mixer.isOn(name: Channel): boolean
	return volumeOf(name) > 0
end

return Mixer
