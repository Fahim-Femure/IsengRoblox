--!strict
-- Which passes (config/robux) a player has right now. Roblox is asked again every little while and nothing is
-- saved: a free trial, a refund or a pass bought on the website takes effect while they play, and so does its
-- end. What a pass does is in shared/robux and in the services that use `perksOf`.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Robux = require(Shared:WaitForChild("robux"):WaitForChild("Robux") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("robux") :: ModuleScript) :: any

local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local CHECK_SECONDS = 30
local NONE: { [string]: boolean } = {}

type Change = { key: string, has: boolean, new: boolean } -- new: since they joined, not found on the way in

local PassService = {}

local perks: { [Player]: { [string]: boolean } } = {}
local lent: { [Player]: { [string]: boolean } } = {} -- to an admin, to try them; until they leave
local changedCallbacks: { (player: Player, change: Change) -> () } = {}

-- The passes a player has, by key. Ask when it matters instead of keeping it.
function PassService.perksOf(player: Player): { [string]: boolean }
	local mine, extra = perks[player] or NONE, lent[player]
	if not extra then
		return mine
	end
	local all = table.clone(mine)
	for key in extra do
		all[key] = true
	end
	return all
end

-- Lends a pass to an admin or takes it back (AdminService). A pass they paid for stays.
function PassService.lend(player: Player, key: string, on: boolean)
	if not perks[player] then
		return
	end
	local had = PassService.perksOf(player)[key] == true
	local extra = lent[player] or {}
	extra[key] = if on then true else nil
	lent[player] = if next(extra) ~= nil then extra else nil
	local has = PassService.perksOf(player)[key] == true
	if has ~= had then
		for _, callback in changedCallbacks do
			task.spawn(callback, player, { key = key, has = has, new = true })
		end
	end
end

function PassService.isLent(player: Player, key: string): boolean
	local extra = lent[player]
	return extra ~= nil and extra[key] == true
end

function PassService.onChanged(callback: (player: Player, change: Change) -> ())
	table.insert(changedCallbacks, callback)
end

local function check(player: Player, pass: any, joining: boolean)
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
	end)
	local mine = perks[player]
	if not mine then
		return -- left meanwhile
	elseif not ok then
		warn("[PassService] " .. pass.key .. ": " .. tostring(owns)) -- keep what was known, ask again soon
		return
	end
	local has = owns == true
	if (mine[pass.key] == true) == has then
		return
	end
	mine[pass.key] = if has then true else nil
	for _, callback in changedCallbacks do
		task.spawn(callback, player, { key = pass.key, has = has, new = not joining })
	end
end

-- All at once: the engine puts such calls into one request.
local function checkAll(player: Player, joining: boolean)
	for _, pass in Robux.onSale(config.passes) do
		task.spawn(check, player, pass, joining)
	end
end

function PassService.init()
	SaveService.onLoaded(function(player)
		perks[player] = {}
		checkAll(player, true)
	end)
	SaveService.onRemoving(function(player)
		perks[player] = nil
		lent[player] = nil
	end)
end

function PassService.start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		local pass = Robux.passOf(passId)
		if wasPurchased and pass then
			check(player :: Player, pass, false)
		end
	end)
	while true do
		task.wait(CHECK_SECONDS)
		for player in perks do
			checkAll(player, false)
		end
	end
end

return PassService
