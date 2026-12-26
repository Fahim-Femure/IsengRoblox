--!strict
-- Gives what happens its sound (PLAN_SUARA.md): listens to what the server says anyway and to every key on the screen.
-- sound/Cues knows which sound it is. What happens at a place in the world is played there: world/Assemble,
-- NpcController.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cues = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("sound"):WaitForChild("Cues") :: ModuleScript
) :: any
local Sfx = require(script.Parent.Parent:WaitForChild("world"):WaitForChild("Sfx") :: ModuleScript) :: any

local SoundController = {}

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
