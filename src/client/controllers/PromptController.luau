--!strict
-- Shows what can be used in the world, in the look of the game (world/Prompts).
local Prompts =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("Prompts") :: ModuleScript) :: any

local PromptController = {}

function PromptController.start()
	Prompts.start()
end

return PromptController
