--!strict
-- Plays the sounds of the game (PLAN_SUARA.md). All of them are in one file (config/soundSheet): a player jumps to where
-- a sound lies and is stopped when it is over. The players are made once and used in turn, so that nothing has to be
-- fetched when something happens.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cues = require(Shared:WaitForChild("sound"):WaitForChild("Cues") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("sounds") :: ModuleScript) :: any
local sheet = require(Shared:WaitForChild("config"):WaitForChild("soundSheet") :: ModuleScript) :: any

local Mixer = require(script.Parent:WaitForChild("Mixer") :: ModuleScript) :: any

local SCREEN, WORLD = 8, 8 -- sounds at the same time
-- Roblox swallows the first 10 to 20 ms when a player that has played before jumps to another place (measured in Studio on
-- 2026-12-27): all of a click. So it begins this much earlier, in the silence before the sound.
local LEAD = 0.03
local TAIL = 0.2 -- seconds of the silence behind a sound: it may begin a little late. The sheet has 0.5
local NEAR, FAR = 14, 160 -- studs: from where on a sound in the world gets quieter, and where it is gone

local OWN = 30 -- studs: what is the player's own never sounds farther away. A plot is 400 wide

type Player = { sound: any, part: BasePart?, turn: number }

local Sfx = {}

local onScreen: { Player } = {}
local inWorld: { Player } = {}
local lastTake: { [string]: number } = {}
local lastTime: { [string]: number } = {}

-- For the specs, which cannot play anything.
function Sfx.newSound(parent: Instance): any
	local s = Instance.new("Sound")
	s.Name = "Sfx"
	s.SoundId = string.format("rbxassetid://%.0f", sheet.id)
	s.RollOffMinDistance = NEAR
	s.RollOffMaxDistance = FAR
	Mixer.route(s, "Effects")
	s.Parent = parent
	return s
end

-- Where the camera is, and the player.
function Sfx.ears(): (Vector3?, Vector3?)
	local camera = Workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if camera then camera.CFrame.Position else nil, if root then (root :: BasePart).Position else nil
end

local function make()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _ = 1, SCREEN do
		table.insert(onScreen, { sound = Sfx.newSound(gui), turn = 0 })
	end
	for _ = 1, WORLD do
		local part = Instance.new("Part")
		part.Name = "SfxSpot"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.new(0.2, 0.2, 0.2)
		part.Parent = Workspace
		table.insert(inWorld, { sound = Sfx.newSound(part), part = part, turn = 0 })
	end
end

-- Has them fetched ahead of the first sound.
function Sfx.load()
	if sheet.id > 0 and #onScreen == 0 then
		make()
	end
end

function Sfx.has(name: string): boolean
	return sheet.id > 0 and sheet.cues[name] ~= nil and #sheet.cues[name] > 0
end

-- A take that was not the last one.
local function takeOf(name: string): { at: number, length: number }
	local takes = sheet.cues[name]
	local i = math.random(1, #takes)
	if #takes > 1 and i == lastTake[name] then
		i = i % #takes + 1
	end
	lastTake[name] = i
	return takes[i]
end

-- `at`: where in the world; without it the sound is simply there. `own`: it is about something of this player.
function Sfx.play(name: string, at: Vector3?, own: boolean?)
	local cue = config.cues[name]
	if not cue or not Sfx.has(name) then
		return
	end
	local now = os.clock()
	if lastTime[name] and now - lastTime[name] < cue.apart then
		return
	end
	Sfx.load()
	local list = if at then inWorld else onScreen
	local player = table.remove(list, 1) :: Player -- the one that began longest ago
	table.insert(list, player)
	local s = player.sound
	if not s.IsLoaded then
		return
	end
	lastTime[name] = now
	if at and player.part then
		local camera, me = Sfx.ears()
		player.part.CFrame = CFrame.new(Cues.heardAt(at, camera, me, if own then OWN else nil))
		s.RollOffMinDistance = cue.near or NEAR
	end
	local take = takeOf(name)
	local speed = (cue.speed or 1) * (1 + (math.random() * 2 - 1) * cue.pitch)
	player.turn += 1
	local turn = player.turn
	s:Stop()
	s.PlaybackSpeed = speed
	s.Volume = config.volume * cue.volume
	s.TimePosition = math.max(0, take.at - LEAD * speed)
	s:Play()
	task.delay(LEAD + (take.length + TAIL) / speed, function()
		if player.turn == turn then
			s:Stop()
		end
	end)
end

return Sfx
