--!strict
-- Plays the sounds of the game (PLAN_SUARA.md). All of them are in one file (config/soundSheet): a player jumps to where
-- a sound lies and is stopped when it is over. The players are made once and used in turn, so that nothing has to be
-- fetched when something happens.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config")
local config = require(shared:WaitForChild("sounds") :: ModuleScript) :: any
local sheet = require(shared:WaitForChild("soundSheet") :: ModuleScript) :: any

local SCREEN, WORLD = 8, 8 -- sounds at the same time
local TAIL = 0.2 -- seconds of the silence behind a sound: it may begin a little late. The sheet has 0.5
local NEAR, FAR = 14, 160 -- studs: from where on a sound in the world gets quieter, and where it is gone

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
	s.Parent = parent
	return s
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

-- `at`: where in the world; without it the sound is simply there.
function Sfx.play(name: string, at: Vector3?)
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
		player.part.CFrame = CFrame.new(at)
	end
	local take = takeOf(name)
	local speed = 1 + (math.random() * 2 - 1) * cue.pitch
	player.turn += 1
	local turn = player.turn
	s:Stop()
	s.PlaybackSpeed = speed
	s.Volume = config.volume * cue.volume
	s.TimePosition = take.at
	s:Play()
	task.delay((take.length + TAIL) / speed, function()
		if player.turn == turn then
			s:Stop()
		end
	end)
end

return Sfx
