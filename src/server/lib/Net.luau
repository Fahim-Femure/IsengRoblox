--!strict
-- Creates every remote from shared/Remotes.luau in ReplicatedStorage.Remotes on first use.
-- Only the server creates remotes (roblox-architecture).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local names = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes") :: ModuleScript) :: any

local Net = {}

local remotes: { [string]: RemoteEvent }? = nil

local function build(): { [string]: RemoteEvent }
	local map: { [string]: RemoteEvent } = {}
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in names do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		map[name] = remote
	end
	folder.Parent = ReplicatedStorage
	return map
end

function Net.remote(name: string): RemoteEvent
	if remotes == nil then
		remotes = build()
	end
	local remote = (remotes :: { [string]: RemoteEvent })[name]
	assert(remote, "Net: unknown remote " .. name)
	return remote
end

return Net
