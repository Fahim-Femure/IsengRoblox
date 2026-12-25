--!strict
-- Copies the few models the HUD shows as pictures (shared/ui/UiModels) to ReplicatedStorage. The full
-- library stays in ServerStorage (AssetLibrary). NPCs are cut to a bust: that is all the HUD shows. The studios
-- are there as well, for the list and for the one in the player's hand (BuildController).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiModels = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript
) :: any
local Studios = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript
) :: any
local AssetLibrary =
	require(script.Parent.Parent:WaitForChild("lib"):WaitForChild("AssetLibrary") :: ModuleScript) :: any
local Shells = require(script.Parent.Parent:WaitForChild("lib"):WaitForChild("Shells") :: ModuleScript) :: any

local UiModelService = {}

function UiModelService.init()
	local folder = Instance.new("Folder")
	folder.Name = UiModels.FOLDER
	for _, name in UiModels.all() do
		local model = AssetLibrary.clone(name, CFrame.identity, nil, folder)
		if model and UiModels.isNpc(name) then
			for _, part in model:GetChildren() do
				if part.Name ~= name .. "_Head" and part.Name ~= name .. "_UpperTorso" then
					part:Destroy()
				end
			end
		end
	end
	for _, kind in Studios.types do
		local model = Instance.new("Model")
		model.Name = UiModels.studio(kind.id)
		-- Its middle on the ground, at the origin.
		Shells.build(CFrame.new(-kind.size[1] / 2, 0, -kind.size[2] / 2), Studios.def(kind.id), model)
		model.Parent = folder
	end
	folder.Parent = ReplicatedStorage -- last, so clients never see it half filled
end

return UiModelService
