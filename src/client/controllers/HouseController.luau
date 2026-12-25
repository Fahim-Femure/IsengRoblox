--!strict
-- What happens to the houses on all plots on this screen: they are put together when they are new (world/Assemble),
-- and their roofs step aside for whoever is inside (world/Roofs).
local world = script.Parent.Parent:WaitForChild("world")
local Assemble = require(world:WaitForChild("Assemble") :: ModuleScript) :: any
local Roofs = require(world:WaitForChild("Roofs") :: ModuleScript) :: any

local HouseController = {}

function HouseController.start()
	task.spawn(Roofs.start)
	Assemble.start()
end

return HouseController
