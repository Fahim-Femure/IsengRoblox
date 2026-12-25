--!strict
-- Tells the player when Roblox cannot load or save their data, and when it works again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local messages = require(Shared:WaitForChild("config"):WaitForChild("messages") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any

local SaveNoticeController = {}

function SaveNoticeController.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SaveNotice") :: RemoteEvent
	remote.OnClientEvent:Connect(function(kind)
		local notice = messages.save[kind]
		if notice then
			HudController.showMessage(notice.text, notice.kind, notice.seconds, nil, "save")
		end
	end)
end

return SaveNoticeController
