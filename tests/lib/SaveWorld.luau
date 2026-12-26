--!strict
-- Runs the real SaveService on the real ProfileStore against a fake DataStore that can be switched
-- off, with any number of servers sharing it. Only the Roblox services around them are fakes.
-- Time runs SPEED times faster, so ProfileStore's retry delays do not slow the tests down.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local task = require("@lune/task")

local Schema = require("../../src/shared/save/Schema")

local SPEED = 200
local LATENCY = 0.2 -- s per DataStore call

local SaveWorld = {}

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for k, v in value do
		result[k] = copy(v)
	end
	return result
end

local function signal(): any
	local listeners: { (...any) -> () } = {}
	return {
		Connect = function(_, callback)
			table.insert(listeners, callback)
			return { Disconnect = function() end }
		end,
		Fire = function(_, ...)
			for _, callback in listeners do
				task.spawn(callback, ...)
			end
		end,
	}
end

local fakeTask = {
	wait = function(seconds: number?): number
		return task.wait((seconds or 0) / SPEED) * SPEED
	end,
	delay = function(seconds: number, callback: any, ...)
		return task.delay(seconds / SPEED, callback, ...)
	end,
	spawn = task.spawn,
	defer = task.defer,
	cancel = task.cancel,
}
local fakeOs = {
	clock = function()
		return os.clock() * SPEED
	end,
	time = os.time,
}

SaveWorld.wait = fakeTask.wait

-- Waits until `condition` holds, at most `seconds` of game time. A few seconds are over in milliseconds here, which a
-- busy computer can sleep through in one go, so everything else gets at least ROUNDS turns before it is too late.
local ROUNDS = 10
function SaveWorld.waitFor(condition: () -> boolean, seconds: number): boolean
	local stop, rounds = fakeOs.clock() + seconds, 0
	while not condition() do
		if fakeOs.clock() > stop and rounds >= ROUNDS then
			return false
		end
		fakeTask.wait()
		rounds += 1
	end
	return true
end

-- A stand-in for an Instance path: `require` in the loaded modules looks at the last name.
local function node(name: string): any
	return setmetatable({ Name = name }, {
		__index = function(_, key)
			if key == "WaitForChild" then
				return function(_, child: string)
					return node(child)
				end
			end
			return node(key)
		end,
	})
end

local function load(path: string, environment: any): any
	return luau.load(fs.readFile(path), {
		debugName = path,
		environment = environment,
		injectGlobals = true,
	})()
end

function SaveWorld.new(): any
	local world: any = {
		down = false, -- true: every DataStore call fails
		failNext = 0, -- how many of the next calls fail
		trouble = nil, -- (key) -> "fail" (nothing happens), "lost" (it happens, the answer does not come) or nil
		saved = {}, -- key -> what is stored
		topics = {}, -- MessagingService topic -> listeners
	}

	-- The saved player data, as the next server would read it.
	function world.data(userId: number): any
		local entry = world.saved["Player_" .. userId]
		return entry and entry.Data
	end

	local function updateAsync(server: any, key: string, transform: any)
		local function live()
			if server.dead then
				coroutine.yield() -- nothing that runs on it goes on
			end
		end
		live()
		fakeTask.wait(LATENCY)
		live()
		local trouble = world.trouble and world.trouble(key, server)
		live()
		if trouble == "fail" then
			error("502: a failed call")
		end
		if world.failNext > 0 then
			world.failNext -= 1
			error("502: one failed call")
		end
		if world.down then
			error("502: API Services rejected request with error. HTTP 502 (Bad Gateway)")
		end
		local value = transform(copy(world.saved[key]))
		if value == nil then
			return nil
		end
		world.saved[key] = copy(value)
		if trouble == "lost" then
			error("504: the answer got lost")
		end
		return copy(value), { Version = "1" }
	end

	function world.server(jobId: string): any
		local server: any = { notices = {}, kicked = {} }

		local players: any = { PlayerAdded = signal(), PlayerRemoving = signal() }
		local online: { any } = {}
		function players:GetPlayers()
			return table.clone(online)
		end
		function players:GetPlayerByUserId(userId: number)
			for _, player in online do
				if player.UserId == userId then
					return player
				end
			end
			return nil
		end

		local services: { [string]: any } = {
			Players = players,
			ReplicatedStorage = node("ReplicatedStorage"),
			ServerScriptService = node("ServerScriptService"),
			DataStoreService = {
				GetDataStore = function()
					return {
						UpdateAsync = function(_, key: string, transform: any)
							return updateAsync(server, key, transform)
						end,
					}
				end,
			},
			MessagingService = {
				SubscribeAsync = function(_, topic: string, callback: any)
					world.topics[topic] = callback
					return {
						Disconnect = function()
							world.topics[topic] = nil
						end,
					}
				end,
				PublishAsync = function(_, topic: string, message: any)
					if world.topics[topic] then
						task.spawn(world.topics[topic], { Data = message })
					end
				end,
			},
			HttpService = {
				GenerateGUID = function()
					return jobId .. "-" .. tostring(math.random(1, 1e9))
				end,
			},
			RunService = {
				IsStudio = function()
					return false
				end,
				Heartbeat = signal(), -- never fires: no periodic auto-save in these tests
			},
		}
		local base: any = {
			game = {
				PlaceId = 1,
				CreatorId = 7,
				CreatorType = "user",
				JobId = jobId,
				GetService = function(_, name: string)
					return services[name]
				end,
				BindToClose = function() end,
			},
			Instance = {
				new = function()
					return { SetExperimentalFeatures = function() end }
				end,
			},
			script = node("script"),
			-- `world.chance`: what is drawn.
			Random = {
				new = function()
					return {
						NextNumber = function()
							return world.chance or 0.5
						end,
					}
				end,
			},
			task = fakeTask,
			os = fakeOs,
			warn = function() end,
			print = function() end,
		}

		local profileStore = load("vendor/ProfileStore/ProfileStore.luau", table.clone(base))
		local modules: { [string]: any } = {
			Schema = Schema,
			ProfileStore = profileStore,
			Net = {
				remote = function(remoteName: string)
					return {
						FireClient = function(_, player: any, kind: string)
							table.insert(
								server.notices,
								{ remote = remoteName, userId = player.UserId, kind = kind }
							)
						end,
					}
				end,
			},
		}
		local environment = table.clone(base)
		environment.require = function(target: any)
			return assert(modules[target.Name], "SaveWorld: no module " .. target.Name)
		end
		server.SaveService = load("src/server/services/SaveService.luau", environment)
		server.SaveService.init()
		server.SaveService.start()

		-- The machine is gone: no last save, no answer, and its players are free to join elsewhere.
		function server.crash()
			server.dead = true
		end

		-- A module of server/lib as this server has it. `roblox`: services it needs besides the ones above.
		function server.lib(name: string, roblox: { [string]: any }): any
			for key, value in roblox do
				services[key] = value
			end
			modules[name] = load("src/server/lib/" .. name .. ".luau", environment)
			return modules[name]
		end

		-- Another real service of the game on this server. `fakes`: every module it requires that is not
		-- plain logic, by name; `roblox`: Roblox services besides the ones above.
		function server.service(name: string, fakes: { [string]: any }, roblox: { [string]: any }): any
			for key, value in roblox do
				services[key] = value
			end
			local others = table.clone(environment)
			others.require = function(target: any)
				local module = fakes[target.Name] or modules[target.Name]
				return assert(module, "SaveWorld: no module " .. target.Name)
			end
			others.Enum = {
				ProductPurchaseDecision = { PurchaseGranted = "granted", NotProcessedYet = "later" },
				CreatorType = { User = "user", Group = "group" },
			}
			local service = load("src/server/services/" .. name .. ".luau", others)
			if service.init then
				service.init()
			end
			if service.start then
				task.spawn(service.start)
			end
			return service
		end

		function server.join(userId: number): any
			local player: any =
				{ UserId = userId, Name = "P" .. userId, Parent = players, CharacterAdded = signal() }
			player.DisplayName = player.Name
			function player:Kick(message: string)
				server.kicked[userId] = message
				server.leave(player)
			end
			table.insert(online, player)
			players.PlayerAdded:Fire(player)
			return player
		end

		function server.leave(player: any)
			local index = table.find(online, player)
			if index then
				table.remove(online, index)
				player.Parent = nil
				players.PlayerRemoving:Fire(player)
			end
		end

		-- What ProfileStore does every few minutes for a playing player.
		function server.autoSave(player: any)
			for _, profile in profileStore.Test().AutoSaveList do
				if profile.Key == "Player_" .. player.UserId then
					profile:Save()
				end
			end
		end

		-- The live data once loaded, or nil after `seconds`.
		function server.load(player: any, seconds: number): any
			SaveWorld.waitFor(function()
				return server.SaveService.get(player) ~= nil
			end, seconds)
			return server.SaveService.get(player)
		end

		-- The kinds of notice this player got, in order.
		function server.noticesOf(userId: number): string
			local kinds = {}
			for _, notice in server.notices do
				if notice.userId == userId then
					table.insert(kinds, notice.kind)
				end
			end
			return table.concat(kinds, ",")
		end

		return server
	end

	return world
end

return SaveWorld
