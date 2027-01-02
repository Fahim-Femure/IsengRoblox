--!strict
-- What the opening of an Encore case sounds like (D67). Until there is a sound track with a number of its own
-- (config/caseScenes), every blow of the scene gets one of the few sounds that come with Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Reel = require(Shared:WaitForChild("cases"):WaitForChild("Reel") :: ModuleScript) :: any
local caseConfig = require(Shared:WaitForChild("config"):WaitForChild("cases") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("caseScenes") :: ModuleScript) :: any

local Mixer = require(script.Parent:WaitForChild("Mixer") :: ModuleScript) :: any

local CaseSound = {}

-- By how hard the camera is shaken: from how much on, which sound, how fast and how loud.
local BLOWS = {
	{ from = 0.38, id = "rbxasset://sounds/impact_explosion_03.mp3", speed = 0.8, volume = 0.5 },
	{ from = 0.15, id = "rbxasset://sounds/action_jump_land.mp3", speed = 0.5, volume = 0.6 },
	{ from = 0.045, id = "rbxasset://sounds/action_jump_land.mp3", speed = 1.1, volume = 0.22 },
}
local APART = 3 -- frames between two blows, at least
local OUT = 0.4 -- seconds a sound track needs to go away

export type Sounds = { update: (t: number) -> (), stop: () -> (), remove: () -> () }

local function sound(id: string, parent: Instance): Sound
	local s = Instance.new("Sound")
	s.Name = "CaseSound"
	s.SoundId = id
	Mixer.route(s, "Effects")
	s.Parent = parent
	return s
end

local function address(): string
	return string.format("rbxassetid://%.0f", config.sound.id)
end

-- Which part of the sound track belongs to an instrument: all twelve are in one, in the order of config/cases.
local function startOf(itemId: string): number
	for i, case in caseConfig.cases do
		if case.legend == itemId or case.mythic == itemId then
			return (2 * (i - 1) + (if case.mythic == itemId then 1 else 0)) * config.sound.slot
		end
	end
	return 0
end

local function blows(scene: any, parent: Instance): Sounds
	local ready: { Sound } = {}
	for i, blow in BLOWS do
		ready[i] = sound(blow.id, parent)
	end
	local list, last = {}, -APART
	for _, hit in scene.hits do
		if hit[2] >= BLOWS[#BLOWS].from and hit[1] - last >= APART then
			last = hit[1]
			table.insert(list, hit)
		end
	end
	local next_, silent = 1, false
	return {
		update = function(t: number)
			while list[next_] and list[next_][1] <= t do
				local hit = list[next_]
				next_ += 1
				if silent or t - hit[1] > 6 then
					continue -- too late for it: the screen hung, or the player skipped
				end
				for i, blow in BLOWS do
					if hit[2] >= blow.from then
						local s = ready[i]
						s.PlaybackSpeed = blow.speed
						s.Volume = blow.volume * config.sound.volume * math.min(1, 0.6 + hit[2])
						s.TimePosition = 0
						s:Play()
						break
					end
				end
			end
		end,
		stop = function()
			silent = true
		end,
		remove = function()
			for _, s in ready do
				s:Destroy()
			end
		end,
	}
end

-- The track, from where the picture is once it has come from Roblox. Until then, or if it never comes, the blows.
local function track(scene: any, itemId: string, parent: Instance): Sounds
	local s = sound(address(), parent)
	local meanwhile = blows(scene, parent)
	local from, to = startOf(itemId), startOf(itemId) + (scene.last + 1) / Reel.FPS
	local playing, fading = false, nil :: number?
	return {
		update = function(t: number)
			if fading then
				s.Volume = config.sound.volume * math.max(0, 1 - (os.clock() - fading) / OUT)
				if s.Volume <= 0 then
					s:Stop()
				end
			elseif playing then
				if s.TimePosition >= to then
					s:Stop() -- the next one belongs to another instrument
				end
			elseif s.IsLoaded and t < scene.last then
				playing = true
				meanwhile.stop()
				s.Volume = config.sound.volume
				s.TimePosition = from + t / Reel.FPS
				s:Play()
			else
				meanwhile.update(t)
			end
		end,
		stop = function()
			fading = os.clock()
			meanwhile.stop()
		end,
		remove = function()
			s:Destroy()
			meanwhile.remove()
		end,
	}
end

-- Fetches the track ahead of the first scene and keeps it. Without one there is nothing to fetch.
local kept: Sound? = nil
function CaseSound.load(parent: Instance)
	if config.sound.id > 0 and not kept then
		kept = sound(address(), parent)
	end
end

function CaseSound.new(scene: any, itemId: string, parent: Instance): Sounds
	return if config.sound.id > 0 then track(scene, itemId, parent) else blows(scene, parent)
end

return CaseSound
