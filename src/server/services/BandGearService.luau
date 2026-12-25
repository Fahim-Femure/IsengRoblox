--!strict
-- The gear of the special bands (GDD 16.2, M3 wave B): one piece for sale per visit, with a number that is
-- its own in the whole game, and the pedestals it stands on. For Cash only, and only for show (D13).
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local collection = Shared:WaitForChild("collection")
local Collection = require(collection:WaitForChild("Collection") :: ModuleScript) :: any
local Deal = require(collection:WaitForChild("Deal") :: ModuleScript) :: any

local Scale = require(Shared:WaitForChild("economy"):WaitForChild("Scale") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local SerialBook = require(lib:WaitForChild("SerialBook") :: ModuleScript) :: any
local ClientService = require(script.Parent:WaitForChild("ClientService") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local STORE_NAME = "BandGearSerials_v1" -- one key per band: how many numbers were given out

local BandGearService = {}

local book: any
local deals: { [Player]: any } = {}
local left: { [string]: number } = {} -- by band; what this server heard last

local function push(player: Player)
	local deal, data = deals[player], SaveService.get(player)
	if not deal or not data or deal.sold or not Deal.isOpen(deal, os.clock()) then
		Net.remote("BandOffer"):FireClient(player, nil)
		return
	end
	local grade = Bands.gradeOf(deal.bandId)
	Net.remote("BandOffer"):FireClient(player, {
		bandId = deal.bandId,
		price = Actions.bandGearCost(data, deal.bandId),
		usual = grade.price * Scale.of(data), -- the first piece costs less
		supply = grade.supply,
		left = left[deal.bandId], -- nil until it is known
		seconds = Deal.secondsLeft(deal, os.clock()), -- nil while the band is here
	})
end

local function onBand(player: Player, event: string, bandId: string)
	local deal = deals[player]
	if event == "came" then
		local new = Deal.new(bandId)
		deals[player] = new
		push(player)
		local n = SerialBook.left(book, bandId, Bands.gradeOf(bandId).supply)
		if n and deals[player] == new then
			left[bandId] = n
			push(player)
		end
	elseif not deal or deal.bandId ~= bandId then
		return
	elseif event == "left" then
		deals[player] = nil
		push(player)
	elseif event == "played" then
		Deal.played(deal, os.clock())
		push(player)
		task.wait(Deal.secondsLeft(deal, os.clock()))
		if deals[player] == deal then
			deals[player] = nil
			push(player)
		end
	end
end

local function onBuy(player: Player)
	if not RateLimit.allow(player, "RequestBandGear", 1, 2) then
		return
	end
	local deal = deals[player]
	if not deal then
		Net.remote("ActionResult"):FireClient(player, "bandGear", false, "GONE")
		return
	end
	local key, err, cost = Deal.buy(deal, os.clock(), os.time(), function()
		return SaveService.get(player)
	end, function(bandId: string, supply: number)
		local serial, why, detail = SerialBook.take(book, bandId, supply)
		if detail then
			warn("[BandGearService] " .. bandId .. ": " .. detail)
		end
		left[bandId] = if serial then supply - serial elseif why == "SOLD_OUT" then 0 else left[bandId]
		return serial, why
	end)
	if key then
		local data = SaveService.get(player)
		EconomyService.logCash(player, true, cost, data.cash, "BandGear", deal.bandId)
		-- On show at once if there is room: that is what it is for.
		if Actions.display(data, key, nil) then
			PlotService.refreshDisplays(player)
		end
		SaveService.save(player)
		EconomyService.push(player)
	end
	push(player)
	Net.remote("ActionResult"):FireClient(player, "bandGear", key ~= nil, err, key)
end

local function onDisplay(player: Player, piece: unknown, slot: unknown)
	if not RateLimit.allow(player, "RequestDisplay", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local key = Guard.id(piece)
	local at = if slot == nil then nil else Guard.int(slot, 0, Collection.POOL)
	if not (data and key) or (slot ~= nil and at == nil) then
		return
	end
	local ok, err = Actions.display(data, key, at)
	if ok then
		PlotService.refreshDisplays(player)
		EconomyService.push(player)
	end
	Net.remote("ActionResult"):FireClient(player, "display", ok, err)
end

function BandGearService.init()
	-- Without access to data stores (Studio) there are still numbers, but only for this one test.
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	book = SerialBook.new(if ok then store else nil, RunService:IsStudio())
	ClientService.onBand(onBand)
	SaveService.onRemoving(function(player)
		deals[player] = nil
	end)
end

function BandGearService.start()
	Net.remote("RequestBandGear").OnServerEvent:Connect(onBuy)
	Net.remote("RequestDisplay").OnServerEvent:Connect(onDisplay)
end

return BandGearService
