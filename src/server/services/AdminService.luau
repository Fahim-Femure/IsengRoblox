--!strict
-- The admin tools (D53): lets the owner try everything without playing for hours. The screen of an admin only
-- asks; this service checks on every request who is asking (admin/Admin.allowed) and does the rest. From anybody
-- else a request is dropped without an answer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Admin = require(Shared:WaitForChild("admin"):WaitForChild("Admin") :: ModuleScript) :: any
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Robux = require(Shared:WaitForChild("robux"):WaitForChild("Robux") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("admin") :: ModuleScript) :: any
local robuxConfig = require(Shared:WaitForChild("config"):WaitForChild("robux") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local CityService = require(script.Parent:WaitForChild("CityService") :: ModuleScript) :: any
local ClientService = require(script.Parent:WaitForChild("ClientService") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PassService = require(script.Parent:WaitForChild("PassService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local AdminService = {}

-- With unlimited Cash: what the wallet held before. It comes back when that is turned off or they leave.
local wallets: { [Player]: number } = {}

function AdminService.isAdmin(player: Player): boolean
	return Admin.allowed(player.UserId, {
		creatorId = game.CreatorId,
		creatorIsUser = game.CreatorType == Enum.CreatorType.User,
		studio = RunService:IsStudio(),
	})
end

-- They have Cash without end right now.
function AdminService.isUnlimited(player: Player): boolean
	return wallets[player] ~= nil
end

local function giveBack(player: Player)
	local data, before = SaveService.get(player), wallets[player]
	wallets[player] = nil
	if data and before then
		data.cash = before
	end
end

-- What a command does. Returns the reason if it does nothing. `rebuild`: the plot looks different after it.
type Command = { rebuild: boolean?, run: (player: Player, data: any, value: unknown) -> string? }

local function amount(change: (data: any, n: number) -> ()): Command
	return {
		run = function(_, data, value)
			local n = Guard.int(value, 1, config.max)
			if not n then
				return "UNKNOWN_ITEM"
			end
			change(data, n)
			return nil
		end,
	}
end

local chance = Random.new()

local commands: { [string]: Command } = {
	unlimited = {
		run = function(player, data)
			if wallets[player] then
				giveBack(player)
			else
				wallets[player] = data.cash
			end
			return nil
		end,
	},
	reputation = amount(Admin.addReputation),
	equity = amount(Admin.addEquity),
	room = {
		rebuild = true,
		run = function(_, data)
			return if Admin.openRooms(data, EconomyService.context(), false) == 0 then "NOTHING" else nil
		end,
	},
	rooms = {
		rebuild = true,
		run = function(_, data)
			return if Admin.openRooms(data, EconomyService.context(), true) == 0 then "NOTHING" else nil
		end,
	},
	furnish = {
		rebuild = true,
		run = function(_, data)
			Admin.furnish(data, EconomyService.context())
			return nil
		end,
	},
	cables = {
		run = function(_, data)
			Admin.giveCables(data, EconomyService.context())
			return nil
		end,
	},
	crew = {
		rebuild = true, -- they stand in the lobby
		run = function(_, data)
			Admin.hireAll(data, EconomyService.context())
			return nil
		end,
	},
	client = {
		run = function(player)
			if ClientService.isLineFull(player) then
				return "BUSY"
			end
			ClientService.hurry(player)
			return nil
		end,
	},
	band = {
		run = function(player, _, value)
			local gradeId = Guard.id(value)
			return if gradeId and ClientService.callBand(player, gradeId) then nil else "BUSY"
		end,
	},
	wire = {
		run = function(player)
			return if ClientService.wireNow(player) == 0 then "NOTHING" else nil
		end,
	},
	finish = {
		run = function(player)
			return if ClientService.finishNow(player) == 0 then "NOTHING" else nil
		end,
	},
	home = {
		run = function(player)
			ClientService.sendAllHome(player)
			return nil
		end,
	},
	quests = {
		run = function(_, data)
			return if Admin.finishQuests(data) == 0 then "NOTHING" else nil
		end,
	},
	newQuests = {
		rebuild = true, -- QuestService hands out new ones after it
		run = function(_, data)
			Admin.dropQuests(data)
			return nil
		end,
	},
	collect = {
		rebuild = true,
		run = function(player, data)
			-- Two players in a test get two numbers, or they could not trade the same piece.
			local serial = math.abs(player.UserId) % 40 + 1
			return if Admin.collectAll(data, os.time(), serial) == 0 then "NOTHING" else nil
		end,
	},
	ready = {
		rebuild = true,
		run = function(_, data)
			Admin.readyToMove(data, EconomyService.context())
			return nil
		end,
	},
	tutorial = {
		rebuild = true,
		run = function(_, data)
			if data.tutorial.done then
				return "NOTHING"
			end
			Admin.skipTutorial(data, EconomyService.context())
			return nil
		end,
	},
	pass = {
		run = function(player, _, value)
			for _, pass in robuxConfig.passes do
				if pass.key == value then
					PassService.lend(player, pass.key, not PassService.isLent(player, pass.key))
					return nil
				end
			end
			return "UNKNOWN_ITEM"
		end,
	},
	product = {
		rebuild = true, -- the stage, for what was in an Encore case
		run = function(player, data, value)
			local key = Guard.id(value)
			local product = if key then Robux.get(key) else nil
			local granted, itemId = false, nil
			if product then
				granted, itemId = Actions.grantProduct(data, key, chance:NextNumber())
			end
			if not granted then
				return "UNKNOWN_ITEM"
			elseif itemId then
				Net.remote("ActionResult"):FireClient(player, "case", true, nil, itemId)
			else
				Net.remote("ActionResult"):FireClient(player, "robux", true, nil, key)
			end
			return nil
		end,
	},
}
commands.cash = {
	run = function(player, data, value)
		local n = Guard.int(value, 1, config.max)
		if not n then
			return "UNKNOWN_ITEM"
		end
		Admin.addCash(data, n)
		local before = wallets[player]
		if before then
			wallets[player] = math.min(config.max, before + n)
		end
		return nil
	end,
}
commands.city = {
	run = function(player, data, value)
		local cityId = Guard.id(value)
		local before = wallets[player]
		if not (cityId and Admin.openCity(data, EconomyService.context(), cityId)) then
			return "UNKNOWN_ITEM"
		end
		local problem = CityService.move(player, cityId)
		if before and not problem then
			wallets[player] = EconomyService.context().economy.startingCash -- a new city, a new wallet
		end
		return problem
	end,
}
commands.reset = {
	run = function(player, _, value)
		if value ~= "yes" then
			return "UNKNOWN_ITEM"
		end
		wallets[player] = nil
		ClientService.sendAllHome(player)
		SaveService.wipe(player)
		player:Kick("Your save is new again. Join the game to start over.")
		return nil
	end,
}

local function onRequest(player: Player, wanted: unknown, value: unknown)
	if not AdminService.isAdmin(player) or not RateLimit.allow(player, "RequestAdmin", 5, 10) then
		return
	end
	local data = SaveService.get(player)
	local name = Guard.id(wanted)
	local command = if name then commands[name] else nil
	if not (data and command) then
		return
	end
	local problem: string? = if PlotService.hasPlot(player) or name == "reset"
		then command.run(player, data, value)
		else "NO_PLOT"
	if not SaveService.get(player) then
		return -- gone with a reset
	end
	if not problem then
		if command.rebuild then
			PlotService.rebuild(player)
		end
		EconomyService.push(player)
	end
	Net.remote("ActionResult"):FireClient(player, "admin", problem == nil, problem, name)
end

function AdminService.init()
	Net.remote("RequestAdmin")
	-- The wallet is filled up before every look at it, so it never shows less.
	EconomyService.onPushing(function(player, data)
		if not AdminService.isAdmin(player) then
			return nil
		end
		if wallets[player] then
			data.cash = Money.MOST
		end
		local lent = {}
		for _, pass in robuxConfig.passes do
			lent[pass.key] = PassService.isLent(player, pass.key)
		end
		return { admin = { unlimited = wallets[player] ~= nil, passes = lent } }
	end)
	SaveService.onRemoving(giveBack)
end

function AdminService.start()
	Net.remote("RequestAdmin").OnServerEvent:Connect(onRequest)
end

return AdminService
