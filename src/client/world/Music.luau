--!strict
-- Plays the song of whoever has a session near the player (PLAN_MUSIK.md). The server writes on the first figure of a
-- client what they play ("Song"), since when ("SongAt", server time) and how good the signal is ("SongShare"), so that
-- everybody hears the same. One song at a time; sound/Songs decides which, and how it sounds from where the player is.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Songs = require(Shared:WaitForChild("sound"):WaitForChild("Songs") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("music") :: ModuleScript) :: any
local songs = require(Shared:WaitForChild("config"):WaitForChild("songs") :: ModuleScript) :: any
local Mixer = require(script.Parent:WaitForChild("Mixer") :: ModuleScript) :: any
local Modes = require(script.Parent:WaitForChild("Modes") :: ModuleScript) :: any

local LOOK_SECONDS = 0.15 -- how often it is looked up who plays, and where the player is
local TURN = 7 -- how quickly the tone follows, when one walks through the door
local CEILING = 15 -- studs, of a studio that does not say
local LATE = 0.25 -- seconds a song may be off before it is set right

-- One player of songs: there are two, so that one can go while the other comes.
type Deck = {
	sound: any,
	equalizer: any,
	distortion: any,
	key: any, -- the figure whose song it is
	song: any,
	since: number,
	tone: any, -- as it sounds now
	goal: any, -- and as it should; nil: it goes away
	share: number, -- of its loudness, for coming and going
}

local Music = {}

local decks: { Deck } = {}
local current: any = nil
local lastLook = 0

-- For the specs, which cannot play anything.
function Music.newDeck(parent: Instance): Deck
	local sound = Instance.new("Sound")
	sound.Name = "SessionMusic"
	sound.Volume = 0
	Mixer.route(sound, "Music")
	local equalizer = Instance.new("EqualizerSoundEffect")
	equalizer.Parent = sound
	local distortion = Instance.new("DistortionSoundEffect")
	distortion.Level = 0
	distortion.Enabled = false
	distortion.Parent = sound
	sound.Parent = parent
	return {
		sound = sound,
		equalizer = equalizer,
		distortion = distortion,
		key = nil,
		song = nil,
		since = 0,
		tone = nil,
		goal = nil,
		share = 0,
	}
end

function Music.now(): number
	return Workspace:GetServerTimeNow()
end

-- How far a point is from the walls of a studio, 0 inside.
function Music.away(floor: BasePart, at: Vector3): number
	local p = floor.CFrame:PointToObjectSpace(at)
	local ceiling = floor:GetAttribute("Ceiling")
	local x = math.max(0, math.abs(p.X) - floor.Size.X / 2)
	local z = math.max(0, math.abs(p.Z) - floor.Size.Z / 2)
	local y = math.max(0, p.Y - (if type(ceiling) == "number" then ceiling else CEILING), -p.Y - 3)
	return Vector3.new(x, y, z).Magnitude
end

local function floors(): { BasePart }
	local list = {}
	local plots = Workspace:FindFirstChild("Plots")
	for _, plot in if plots then plots:GetChildren() else {} do
		local studios = plot:FindFirstChild("Studios")
		for _, studio in if studios then studios:GetChildren() else {} do
			local floor = studio:FindFirstChild("StudioFloor")
			if floor and floor:IsA("BasePart") then
				table.insert(list, floor)
			end
		end
	end
	return list
end

-- Everybody who has a song and plays, with how far their studio is from the player.
function Music.stages(eye: Vector3?, me: Vector3?): { any }
	local stages = {}
	local npcs = Workspace:FindFirstChild("Npcs")
	local all: { BasePart }? = nil
	for _, figure in if npcs then npcs:GetChildren() else {} do
		if figure:GetAttribute("Playing") ~= true or not Songs.of(figure:GetAttribute("Song"), songs) then
			continue
		end
		local at = (figure :: PVInstance):GetPivot().Position
		all = all or floors()
		for _, floor in all :: { BasePart } do
			if Music.away(floor, at) == 0 then
				local fromEye = if eye then Music.away(floor, eye) else math.huge
				local fromMe = if me then Music.away(floor, me) else math.huge
				table.insert(stages, { key = figure, away = math.min(fromEye, fromMe), seen = fromEye == 0 })
				break
			end
		end
	end
	return stages
end

local function deckOf(key: any): Deck?
	for _, deck in decks do
		if deck.key == key then
			return deck
		end
	end
	return nil
end

local function put(figure: any): Deck?
	local song = Songs.of(figure:GetAttribute("Song"), songs)
	local since = figure:GetAttribute("SongAt")
	if not song or type(since) ~= "number" or not Songs.position(song, Music.now() - since) then
		return nil
	end
	-- The one that is quieter makes room.
	local deck = if decks[1].share <= decks[2].share then decks[1] else decks[2]
	deck.sound:Stop()
	deck.key, deck.song, deck.since, deck.share, deck.tone = figure, song, since, 0, nil
	local address = string.format("rbxassetid://%.0f", song.id)
	if deck.sound.SoundId ~= address then
		deck.sound.SoundId = address
	end
	return deck
end

local function look()
	local camera = Workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local quiet = Modes.scene or not Mixer.isOn("Music")
	local stages = if quiet
		then {}
		else Music.stages(
			if camera then camera.CFrame.Position else nil,
			if root and root:IsA("BasePart") then root.CFrame.Position else nil
		)
	local stage = Songs.pick(stages, current)
	current = if stage then stage.key else nil
	for _, deck in decks do
		deck.goal = nil
	end
	if stage then
		local deck = deckOf(stage.key) or put(stage.key)
		if deck then
			local share = stage.key:GetAttribute("SongShare")
			deck.goal = Songs.tone(stage.away, if type(share) == "number" then share else 1)
		end
	end
end

local function play(deck: Deck, dt: number)
	if not deck.key then
		return
	end
	local at = Songs.position(deck.song, Music.now() - deck.since)
	if deck.goal and at then
		if not deck.sound.IsLoaded then
			return -- it comes in where the song is by then
		end
		if not deck.sound.IsPlaying then
			deck.sound.TimePosition = at
			deck.sound:Play()
		elseif math.abs(deck.sound.TimePosition - at) > LATE and deck.share < 0.5 then
			deck.sound.TimePosition = at -- only while it can hardly be heard
		end
		deck.share = math.min(1, deck.share + dt / config.fadeIn)
	else
		deck.share = math.max(0, deck.share - dt / config.fadeOut)
		if deck.share == 0 then
			deck.sound:Stop()
			deck.key = nil
			return
		end
	end
	local goal = deck.goal
	if goal then
		local tone = deck.tone
		if tone then
			local change = 1 - math.exp(-TURN * dt)
			for name, want in goal do
				tone[name] += (want - tone[name]) * change
			end
		else
			tone = table.clone(goal)
			deck.tone = tone
		end
		deck.equalizer.LowGain = tone.low
		deck.equalizer.MidGain = tone.mid
		deck.equalizer.HighGain = tone.high
		deck.distortion.Level = tone.distortion
		deck.distortion.Enabled = tone.distortion > 0.01
	end
	deck.sound.Volume = (if deck.tone then deck.tone.volume else 0) * deck.share
end

function Music.step(dt: number, now: number)
	if now - lastLook > LOOK_SECONDS then
		lastLook = now
		look()
	end
	for _, deck in decks do
		play(deck, dt)
	end
end

function Music.start()
	if next(songs) == nil then
		return -- no songs yet
	end
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for i = 1, 2 do
		decks[i] = Music.newDeck(gui)
	end
	RunService.Heartbeat:Connect(function(dt: number)
		Music.step(dt, os.clock())
	end)
end

return Music
