--!strict
-- Tutorial banner (GDD 9): passes the current step to the HUD. A step with a button can be left to the
-- server, from the banner or from the gear list. The server decides which step is current from game state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
			HudController.setTutorial(nil)
			-- In a city the player moved to, the gear list still offers to set up the first gear.
			local known = StateController.get()
			PlacementController.offerSetUp(if known and known.canSetUp then setUp else nil)
			return
		end
		HudController.setTutorial({
			id = step.id,
			text = step.text,
			index = step.index,
			total = step.total,
			button = step.button,
		})
		PlacementController.offerSetUp(if step.button then setUp else nil)
	end)
end

return TutorialController
