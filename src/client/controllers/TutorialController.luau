--!strict
-- The tutorial (GDD 9): takes the current step from the server, which works it out from game state, and hands it
-- to GuideController to show. A step with a button can be left to the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuideController = require(script.Parent:WaitForChild("GuideController") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any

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
		GuideController.setStep(if typeof(step) == "table" then step else nil)
	end)
end

return TutorialController
