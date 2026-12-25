--!strict
-- Products bought for Robux (config/robux, D51): pays out their receipts (shared/robux/Receipts), runs the
-- boosts down, and shows what a pass changed. Prompts are opened by the player's own screen; nothing here
-- believes it.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Receipts = require(Shared:WaitForChild("robux"):WaitForChild("Receipts") :: ModuleScript) :: any
local Robux = require(Shared:WaitForChild("robux"):WaitForChild("Robux") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local VipTag = require(lib:WaitForChild("VipTag") :: ModuleScript) :: any
local ClientService = require(script.Parent:WaitForChild("ClientService") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PassService = require(script.Parent:WaitForChild("PassService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any
local TelemetryService = require(script.Parent:WaitForChild("TelemetryService") :: ModuleScript) :: any

local TICK_SECONDS = 1
local LOAD_CHECK_SECONDS = 0.25

local PurchaseService = {}

local chance = Random.new() -- for what is in an Encore case

-- After the product is in the player's data: tell everybody who should know.
-- `itemId`: what was in an Encore case.
local function announce(player: Player, product: any, robux: number, itemId: string?)
	local data = SaveService.get(player)
	if not data then
		return
	end
	if product.cash then
		local cash = Actions.packCash(data, product.key)
		EconomyService.logCash(player, false, cash, data.cash, "IAP", product.key)
	end
	if product.gap then
		ClientService.hurry(player)
	end
	TelemetryService.note(player, "robux", product.key, robux)
	if itemId then
		PlotService.rebuild(player) -- it stands on the stage now
	end
	EconomyService.push(player)
	if itemId then
		Net.remote("ActionResult"):FireClient(player, "case", true, nil, itemId)
	else
		Net.remote("ActionResult"):FireClient(player, "robux", true, nil, product.key)
	end
end

-- Handles one receipt. True once it is done for good; false: Roblox asks again.
function PurchaseService.handle(receipt: any): boolean
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local product = Robux.productOf(receipt.ProductId)
	if not player then
		return false
	elseif not product then
		warn("[PurchaseService] nothing in config/robux has the id " .. tostring(receipt.ProductId))
		return false
	end
	-- Receipts of players who just joined come before their data.
	while not SaveService.get(player) do
		if player.Parent ~= Players then
			return false
		end
		task.wait(LOAD_CHECK_SECONDS)
	end
	return Receipts.process(tostring(receipt.PurchaseId), product.key, {
		data = function()
			return SaveService.get(player)
		end,
		saved = function()
			return SaveService.lastSaved(player)
		end,
		save = function()
			SaveService.saveAsync(player)
		end,
		grant = function(data, key)
			local granted, itemId = Actions.grantProduct(data, key, chance:NextNumber())
			if granted then
				task.defer(announce, player, product, receipt.CurrencySpent or 0, itemId)
			end
			return granted
		end,
	})
end

local function wearTag(player: Player)
	VipTag.show(player.Character, PassService.perksOf(player).vip == true)
end

function PurchaseService.init()
	-- As early as there is: without it, Roblox takes every receipt as paid out.
	MarketplaceService.ProcessReceipt = function(receipt)
		local ok, done = pcall(PurchaseService.handle, receipt)
		if not ok then
			warn("[PurchaseService] " .. tostring(done))
		end
		return if ok and done
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	PassService.onChanged(function(player, change)
		PlotService.rebuild(player)
		EconomyService.push(player)
		wearTag(player)
		if change.has and change.new then
			TelemetryService.note(player, "robux", change.key, 0)
			Net.remote("ActionResult"):FireClient(player, "robux", true, nil, change.key)
		end
	end)
	SaveService.onLoaded(function(player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head", 10)
			wearTag(player)
		end)
	end)
end

function PurchaseService.start()
	while true do
		task.wait(TICK_SECONDS)
		for _, player in Players:GetPlayers() do
			local data = SaveService.get(player)
			if data and PlotService.hasPlot(player) then
				for _, key in Actions.tickBoosts(data, TICK_SECONDS) do
					EconomyService.push(player)
					Net.remote("ActionResult"):FireClient(player, "boostOver", true, nil, key)
				end
			end
		end
	end
end

return PurchaseService
