--!strict
-- Player save data through ProfileStore (D27 K4). Session-locked, migrated with Schema on load.
-- Without DataStore access (Studio before API access is enabled) ProfileStore uses an in-memory
-- mock: everything works, but data is lost when the test stops.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Schema = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("save"):WaitForChild("Schema") :: ModuleScript
) :: any
local ProfileStore = require(ServerScriptService:WaitForChild("ProfileStore") :: ModuleScript) :: any

local STORE_NAME = "PlayerData_v1"

type Loaded = (player: Player, data: any) -> ()

local SaveService = {}

local store: any
local profiles: { [Player]: any } = {}
local loadedCallbacks: { Loaded } = {}
local removingCallbacks: { (player: Player) -> () } = {}

-- The live data table of a loaded player (mutate it; ProfileStore saves it), or nil.
function SaveService.get(player: Player): any?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

function SaveService.onLoaded(callback: Loaded)
	table.insert(loadedCallbacks, callback)
end

-- Runs before the profile session ends, while data is still readable.
function SaveService.onRemoving(callback: (player: Player) -> ())
	table.insert(removingCallbacks, callback)
end

local function replaceContents(target: { [any]: any }, source: { [any]: any })
	for key in target do
		target[key] = nil
	end
	for key, value in source do
		target[key] = value
	end
end

-- Runs the removing callbacks once and forgets the profile. Every way a session can end goes
-- through here: the player leaves, or another server takes the session over.
local function release(player: Player)
	if not profiles[player] then
		return
	end
	for _, callback in removingCallbacks do
		local ok, err = pcall(callback, player)
		if not ok then
			warn("[SaveService] removing callback failed: " .. tostring(err))
		end
	end
	profiles[player] = nil
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync("Player_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		player:Kick("Could not load your studio data. Please rejoin.")
		return
	end
	local data, err = Schema.migrate(profile.Data)
	if data == nil then
		-- Newer save than this server understands: never overwrite it.
		warn("[SaveService] " .. tostring(err) .. " for " .. player.Name)
		profile:EndSession() -- release the lock so an up-to-date server can load it
		player:Kick("This server is out of date. Please rejoin.")
		return
	end
	profile:AddUserId(player.UserId)
	replaceContents(profile.Data, data)
	profile.OnSessionEnd:Connect(function()
		release(player)
		if player.Parent == Players then
			player:Kick("Your data was opened somewhere else. Please rejoin.")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	profiles[player] = profile
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile.Data)
	end
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	release(player)
	profile:EndSession()
end

function SaveService.init()
	store = ProfileStore.New(STORE_NAME, Schema.template())
end

function SaveService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return SaveService
