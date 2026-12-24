--!strict
-- The tutorial (GDD 9): takes the current step from the server, which works it out from game state, and hands it
-- to GuideController to show. A step with a button can be left to the server, from the box or the gear list.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuideController = require(script.Parent:WaitForChild("GuideController") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local TutorialController = {}

function TutorialController.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local request = remotes:WaitForChild("RequestSetUp") :: RemoteEvent
	local function setUp()
		request:FireServer()
	end
	HudController.onSetUp(setUp)
	local state = remotes:WaitForChild("TutorialState") :: RemoteEvent
	state.OnClientEvent:Connect(function(step: any)
		if typeof(step) ~= "table" then
			GuideController.setStep(nil)
			-- In a city the player moved to, the gear list still offers to set up the first gear.
			local known = StateController.get()
			PlacementController.offerSetUp(if known and known.canSetUp then setUp else nil)
			return
		end
		GuideController.setStep(step)
		PlacementController.offerSetUp(if step.button then setUp else nil)
	end)
end

return TutorialController
