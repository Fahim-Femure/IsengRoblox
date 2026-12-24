--!strict
-- Tutorial banner (GDD 9): passes the current step to the HUD; "ack" steps get an OK button. The
-- server decides which step is current from game state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any

local TutorialController = {}

function TutorialController.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local ack = remotes:WaitForChild("RequestTutorialAck") :: RemoteEvent
	HudController.onTutorialAck(function(stepId: string)
		ack:FireServer(stepId)
	end)
	local state = remotes:WaitForChild("TutorialState") :: RemoteEvent
	state.OnClientEvent:Connect(function(step: any)
		if typeof(step) ~= "table" then
			HudController.setTutorial(nil)
			return
		end
		HudController.setTutorial({
			id = step.id,
			text = step.text,
			index = step.index,
			total = step.total,
			needsAck = step.needsAck == true,
		})
	end)
end

return TutorialController
