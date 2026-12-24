--!strict
-- Latest PlayerState from the server (cash, reputation, items, cables, studios, shop prices).
-- Display only: the server decides everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StateController = {}

local state: any = nil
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
		state = newState
		for _, callback in listeners do
			task.spawn(callback, newState)
		end
	end)
end

return StateController
