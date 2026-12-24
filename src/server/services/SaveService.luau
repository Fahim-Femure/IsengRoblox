--!strict
-- Player save data through ProfileStore (D27 K4). Session-locked, migrated with Schema on load.
-- Without DataStore access (Studio before API access is enabled) ProfileStore uses an in-memory
-- mock: everything works, but data is lost when the test stops.
--
-- When the DataStore fails (tests/SaveFailure.spec): play goes on from memory, saving is retried
-- until it works, and the player is told ("SaveNotice": LOAD_SLOW, LOAD_OK, SAVE_FAILED, SAVE_OK).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Schema = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("save"):WaitForChild("Schema") :: ModuleScript
) :: any
local ProfileStore = require(ServerScriptService:WaitForChild("ProfileStore") :: ModuleScript) :: any

local Net = require(script.Parent.Parent:WaitForChild("lib"):WaitForChild("Net") :: ModuleScript) :: any

local STORE_NAME = "PlayerData_v1"
local KEY_PREFIX = "Player_"
local RETRY_SECONDS = 30 -- after a failed save; ProfileStore alone would wait for the next auto-save
local SAVE_SECONDS = 30 -- how long saveAsync waits for an answer
local LOAD_FAILS_BEFORE_NOTICE = 2 -- a single failed load call is over in a second or two

type Loaded = (player: Player, data: any) -> ()

local SaveService = {}

local store: any
local profiles: { [Player]: any } = {}
local loadedCallbacks: { Loaded } = {}
local removingCallbacks: { (player: Player) -> () } = {}

local loadFails: { [Player]: number } = {} -- failed calls while this player's data loads
local unsaved: { [Player]: boolean } = {} -- the last save of this playing player failed
-- userId -> the profile of a player who left, until its last save has gone through
local ending: { [number]: any } = {}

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

-- Saves now instead of at the next auto-save, after something the player should not lose. Returns at once.
function SaveService.save(player: Player)
	local profile = profiles[player]
	if profile then
		profile:Save()
	end
end

-- The player's data as it is in the data store, nil without a session.
function SaveService.lastSaved(player: Player): any?
	local profile = profiles[player]
	return if profile then profile.LastSavedData else nil
end

-- Saves now and yields until a save went through, the session is over, or nothing was heard for a while. It
-- can be a save that was on its way already: look at lastSaved for what it had.
function SaveService.saveAsync(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local done = false
	local connection = profile.OnAfterSave:Connect(function()
		done = true
	end)
	profile:Save()
	local stop = os.clock() + SAVE_SECONDS
	while not done and profiles[player] == profile and os.clock() < stop do
		task.wait(0.1)
	end
	connection:Disconnect()
end

local function replaceContents(target: { [any]: any }, source: { [any]: any })
	for key in target do
		target[key] = nil
	end
	for key, value in source do
		target[key] = value
	end
end

-- Makes this player's save a new one, for good (AdminService). What they bought for Robux stays known, so
-- nothing is ever handed out twice. They have to join again.
function SaveService.wipe(player: Player)
	local data = SaveService.get(player)
	if data then
		local new = Schema.template()
		new.receipts = data.receipts
		replaceContents(data, new)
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
	unsaved[player] = nil
end

local function notify(player: Player, kind: string)
	Net.remote("SaveNotice"):FireClient(player, kind)
end

-- A DataStore call failed. ProfileStore repeats loads and last saves by itself, not a save during play.
local function onStoreError(_message: string, _storeName: string, key: string)
	local userId = tonumber(string.match(key, "^" .. KEY_PREFIX .. "(%-?%d+)$"))
	local player = if userId then Players:GetPlayerByUserId(userId) else nil
	if not player then
		return
	end
	local profile = profiles[player]
	if not profile then
		loadFails[player] = (loadFails[player] or 0) + 1
		if loadFails[player] >= LOAD_FAILS_BEFORE_NOTICE then
			notify(player, "LOAD_SLOW")
		end
		return
	end
	notify(player, "SAVE_FAILED") -- every time: leaving now is what loses progress
	if not unsaved[player] then
		unsaved[player] = true
		task.spawn(function()
			while unsaved[player] and profiles[player] == profile do
				task.wait(RETRY_SECONDS)
				if unsaved[player] and profiles[player] == profile then
					profile:Save()
				end
			end
		end)
	end
end

local function onSaved(player: Player, profile: any)
	if ending[player.UserId] == profile then
		ending[player.UserId] = nil
	end
	if unsaved[player] and profiles[player] == profile then
		unsaved[player] = nil
		notify(player, "SAVE_OK")
	end
end

local function onPlayerAdded(player: Player)
	-- Back on the same server before the last visit was saved: loading now would bring back older
	-- data, and ProfileStore would then drop that last save.
	while ending[player.UserId] do
		if player.Parent ~= Players then
			return
		end
		task.wait(0.25)
	end
	local profile = store:StartSessionAsync(KEY_PREFIX .. player.UserId, {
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
	profile.OnAfterSave:Connect(function()
		onSaved(player, profile)
	end)
	profiles[player] = profile
	if (loadFails[player] or 0) >= LOAD_FAILS_BEFORE_NOTICE then
		notify(player, "LOAD_OK")
	end
	loadFails[player] = nil
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile.Data)
	end
end

local function onPlayerRemoving(player: Player)
	loadFails[player] = nil
	local profile = profiles[player]
	if not profile then
		return
	end
	ending[player.UserId] = profile
	release(player)
	profile:EndSession()
end

function SaveService.init()
	store = ProfileStore.New(STORE_NAME, Schema.template())
	ProfileStore.OnError:Connect(onStoreError)
	Net.remote("SaveNotice")
end

function SaveService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return SaveService
