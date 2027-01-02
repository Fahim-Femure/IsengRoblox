--!strict
-- Gives what happens its sound (PLAN_SUARA.md): listens to what the server says anyway and to every key on the screen.
-- sound/Cues knows which sound it is. What happens at a place in the world is played there: world/Assemble,
-- NpcController. Also the key for what the player wants to hear, and the music of the sessions (world/Music).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cues = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("sound"):WaitForChild("Cues") :: ModuleScript
) :: any
local Songs = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("sound"):WaitForChild("Songs") :: ModuleScript
) :: any
local world = script.Parent.Parent:WaitForChild("world")
local Mixer = require(world:WaitForChild("Mixer") :: ModuleScript) :: any
local Music = require(world:WaitForChild("Music") :: ModuleScript) :: any
local Sfx = require(world:WaitForChild("Sfx") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local SoundController = {}

local HINTS = {
	all = "You hear everything again.",
	effects = "Music is off. Tap again to turn off every sound.",
	none = "All sound is off.",
}
local mode = "all"

local function setMode(wanted: string)
	mode = wanted
	Mixer.set(mode)
	HudController.setSound(mode)
end

-- It changes at once; the server only keeps it. What it says after that is an answer, or how it was when the player came.
local function onKey()
	setMode(Songs.nextMode(mode))
	HudController.hint("sound_" .. mode, HINTS[mode])
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestSound") :: RemoteEvent
	remote:FireServer(mode)
end

-- The steps and jumps of a character, which Roblox makes.
local function quieten(character: Model)
	local function route(inst: Instance)
		if inst:IsA("Sound") then
			Mixer.route(inst, "Effects")
		end
	end
	character.DescendantAdded:Connect(route)
	for _, inst in character:GetDescendants() do
		route(inst)
	end
end

local function play(cue: string?)
	if cue then
		Sfx.play(cue)
	end
end

-- Keys that only keep taps from what lies behind them carry the attribute "Quiet".
local function listen(inst: Instance)
	if inst:IsA("GuiButton") and not inst:GetAttribute("Quiet") then
		inst.Activated:Connect(function()
			Sfx.play("click")
		end)
	end
end

function SoundController.start()
	Sfx.load()
	local known = false
	StateController.onChanged(function(state)
		if not known and Songs.isMode(state.sound) then
			known = true
			setMode(state.sound)
		end
	end)
	HudController.onSound(onKey)
	for _, player in Players:GetPlayers() do
		player.CharacterAdded:Connect(quieten)
		if player.Character then
			quieten(player.Character)
		end
	end
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(quieten)
	end)
	task.spawn(Music.start)
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.DescendantAdded:Connect(listen)
	for _, inst in gui:GetDescendants() do
		listen(inst)
	end

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local function on(name: string, call: (...any) -> ())
		(remotes:WaitForChild(name) :: RemoteEvent).OnClientEvent:Connect(call)
	end
	on("ActionResult", function(action, ok, err, detail)
		play(Cues.result(action, ok, err, detail))
	end)
	local snaps: { [string]: any } = {}
	on("SignalState", function(studioId, snap)
		if typeof(studioId) == "string" and typeof(snap) == "table" then
			for _, cue in Cues.cables(snaps[studioId], snap) do
				play(cue)
			end
			snaps[studioId] = snap
		end
	end)
	local clients: any = nil
	on("ClientState", function(state)
		if typeof(state) == "table" then
			play(Cues.clients(clients, state))
			clients = state
		end
	end)
	local trade: any = nil
	on("TradeState", function(state)
		if typeof(state) == "table" then
			play(Cues.trade(trade, state))
			trade = state
		end
	end)
	local step: any = nil
	on("TutorialState", function(state)
		play(Cues.tutorial(step, state))
		step = state
	end)
	on("PlotState", function(state)
		if typeof(state) == "table" and typeof(state.granted) == "number" and state.granted > 0 then
			play("reward")
		end
	end)
end

return SoundController
