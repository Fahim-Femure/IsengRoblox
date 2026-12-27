--!strict
-- Latest PlayerState from the server (cash, reputation, items, cables, studios, shop prices).
-- Display only: the server decides everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Needs = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("studio"):WaitForChild("Needs") :: ModuleScript
) :: any

local StateController = {}

local state: any = nil
local needs: any = nil -- Needs.Goal
local listeners: { (any) -> () } = {}

function StateController.get(): any
	return state
end

function StateController.onChanged(callback: (any) -> ())
	table.insert(listeners, callback)
	if state then
		task.spawn(callback, state)
	end
end

-- The studio that stands empty and what it still takes (studio/Needs); nil if there is none.
function StateController.needs(): any?
	return needs
end

function StateController.ownsCable(cableId: string): boolean
	if not state then
		return false
	end
	return table.find(state.cables, cableId) ~= nil
end

-- What the player's studio is known for (config/styles): { style, cost }, or nil before styles open.
function StateController.styleOf(studioId: string): any?
	return if state then state.styles[studioId] else nil
end

function StateController.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlayerState") :: RemoteEvent
	remote.OnClientEvent:Connect(function(newState)
		if typeof(newState) ~= "table" then
			return
		end
		-- The opening has a list of its own (economy.firstGear), and the store marks one thing at a time.
		needs = if newState.tutorialDone then Needs.goal(newState) else nil
		if needs then
			newState.wanted = {}
			for _, defId in needs.buy do
				newState.wanted[defId] = needs.name
			end
		end
		state = newState
		for _, callback in listeners do
			task.spawn(callback, newState)
		end
	end)
end

return StateController
