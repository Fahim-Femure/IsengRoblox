--!strict
-- What happens to the plots on this screen: new things are put together (world/Assemble), roofs step aside for
-- whoever is inside (world/Roofs), its lamps come on (world/RoomLight), and rare gear on a pedestal has its aura
-- (world/Aura).
local world = script.Parent.Parent:WaitForChild("world")
local Assemble = require(world:WaitForChild("Assemble") :: ModuleScript) :: any
local Aura = require(world:WaitForChild("Aura") :: ModuleScript) :: any
local RoomLight = require(world:WaitForChild("RoomLight") :: ModuleScript) :: any
local Roofs = require(world:WaitForChild("Roofs") :: ModuleScript) :: any

local HouseController = {}

function HouseController.start()
	task.spawn(Roofs.start)
	task.spawn(RoomLight.start)
	task.spawn(Aura.start)
	Assemble.start()
end

return HouseController
