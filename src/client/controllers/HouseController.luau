--!strict
-- What happens to the plots on this screen: new things are put together (world/Assemble), roofs step aside for
-- whoever is inside (world/Roofs), its lamps come on (world/RoomLight), what is written in the air can be read
-- (world/HouseSigns), notes rise while somebody plays (world/Show), and rare gear on a pedestal has its aura
-- (world/Aura) and moves (world/LiveGear). Also the key with which a player takes the roofs off their own studios, for
-- good.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local world = script.Parent.Parent:WaitForChild("world")
local Assemble = require(world:WaitForChild("Assemble") :: ModuleScript) :: any
local Aura = require(world:WaitForChild("Aura") :: ModuleScript) :: any
local GearTags = require(world:WaitForChild("GearTags") :: ModuleScript) :: any
local HouseSigns = require(world:WaitForChild("HouseSigns") :: ModuleScript) :: any
local RoomLight = require(world:WaitForChild("RoomLight") :: ModuleScript) :: any
local LiveGear = require(world:WaitForChild("LiveGear") :: ModuleScript) :: any
local Roofs = require(world:WaitForChild("Roofs") :: ModuleScript) :: any
local Show = require(world:WaitForChild("Show") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local HouseController = {}

local shown = true -- as the server has it
local asked = false -- the player wants a change, and has not seen it yet

local function onState(state: any)
	local on = state.roof ~= false
	if asked and on ~= shown then
		asked = false
		HudController.hint(
			if on then "roofOn" else "roofOff",
			if on
				then "Your studios have their roofs again."
				else "Roofs are off: look into your studios from above. Only you see it that way."
		)
	end
	shown = on
	Roofs.setShown(on)
	HudController.setRoof(on)
end

function HouseController.start()
	HudController.onRoof(function()
		asked = true
		local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestRoof") :: RemoteEvent
		remote:FireServer(not shown)
	end)
	StateController.onChanged(onState)
	task.spawn(Roofs.start)
	task.spawn(RoomLight.start)
	task.spawn(Aura.start)
	task.spawn(LiveGear.start)
	task.spawn(HouseSigns.start, GearTags.studio)
	Show.start(WiringController.signalOf)
	Assemble.start()
end

return HouseController
