--!strict
-- One plot per player, up to 6 per server (D21, D27 K6). A new player chooses a free plot first
-- (D35). Builds the plot from save data and rebuilds it after any change that moves things (place,
-- unplace, studio unlock).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local plotConfig = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config"):WaitForChild("plot") :: ModuleScript
) :: any

local Actions = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("game"):WaitForChild("Actions") :: ModuleScript
) :: any

local Site = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("plot"):WaitForChild("Site") :: ModuleScript
) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local PlotBuilder = require(lib:WaitForChild("PlotBuilder") :: ModuleScript) :: any
local Scenery = require(lib:WaitForChild("Scenery") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PassService = require(script.Parent:WaitForChild("PassService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local PlotService = {}

local plotsFolder: Folder
local indexOf: { [Player]: number } = {}
local used: { [number]: Player } = {}
local spawnOf: { [Player]: CFrame } = {}
local vacant: { [number]: Folder } = {}
local claimedCallbacks: { (player: Player) -> () } = {}
local rebuiltCallbacks: { (player: Player) -> () } = {}

function PlotService.folderOf(player: Player): Folder?
	return plotsFolder and plotsFolder:FindFirstChild(tostring(player.UserId)) :: Folder?
end

function PlotService.hasPlot(player: Player): boolean
	return indexOf[player] ~= nil
end

-- The number of the player's plot (0-based), or nil without one.
function PlotService.indexOf(player: Player): number?
	return indexOf[player]
end

-- Where the player arrives on their plot, or nil without one.
function PlotService.arrivalOf(player: Player): CFrame?
	return spawnOf[player]
end

-- Inside the door of one of the player's studios, or nil if it is not theirs.
function PlotService.doorOf(player: Player, studioId: string): CFrame?
	local index, data = indexOf[player], SaveService.get(player)
	local site = if data then Site.find(Site.list(data.studios), studioId) else nil
	if index == nil or not site then
		return nil
	end
	return PlotBuilder.doorway(index, site)
end

-- Whoever stands where this studio has just been put steps out of its door.
function PlotService.makeRoom(player: Player, studioId: string)
	local index, data = indexOf[player], SaveService.get(player)
	local site = if data then Site.find(Site.list(data.studios), studioId) else nil
	if index == nil or not site then
		return
	end
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local at = PlotBuilder.plotFrame(index):PointToObjectSpace(root.Position)
			if Site.contains(site, { x = plotConfig.size[1] - at.X, z = at.Z }) then
				other.Character:PivotTo(PlotBuilder.doorstep(index, site))
			end
		end
	end
end

-- Called once per visit, when the player has their plot.
function PlotService.onClaimed(callback: (player: Player) -> ())
	table.insert(claimedCallbacks, callback)
end

-- Called after a plot (re)build so other services can refresh what they cache about it.
function PlotService.onRebuilt(callback: (player: Player) -> ())
	table.insert(rebuiltCallbacks, callback)
end

function PlotService.rebuild(player: Player)
	local index = indexOf[player]
	local data = SaveService.get(player)
	if index == nil or data == nil then
		return
	end
	local perks = PassService.perksOf(player)
	local built = PlotBuilder.build(player, index, data, EconomyService.context(), plotsFolder, perks)
	spawnOf[player] = built.spawnCFrame
	for _, callback in rebuiltCallbacks do
		task.spawn(callback, player)
	end
end

-- After the player put something on a pedestal or took it down. Much less than a rebuild: the studios, and
-- the clients in them, are not touched.
function PlotService.refreshDisplays(player: Player)
	local index = indexOf[player]
	local data = SaveService.get(player)
	if index ~= nil and data then
		PlotBuilder.refreshDisplays(player, index, data, plotsFolder)
	end
end

local function placeCharacter(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local cf = spawnOf[player]
	if root and cf then
		task.wait(0.1) -- let the default spawn finish first
		character:PivotTo(cf)
	end
end

-- Puts the player back where they arrive on their plot.
function PlotService.bringHome(player: Player)
	local cf = spawnOf[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and cf and root and root:IsA("BasePart") then
		character:PivotTo(cf)
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function firstFree(): number?
	for i = 0, plotConfig.plotsPerServer - 1 do
		if used[i] == nil then
			return i
		end
	end
	return nil
end

-- Gives the player this free plot, builds it and brings them there.
local function claim(player: Player, index: number)
	local data = SaveService.get(player)
	if not data then
		return
	end
	used[index] = player
	indexOf[player] = index
	if vacant[index] then
		PlotBuilder.dismiss(vacant[index], plotsFolder)
		vacant[index] = nil
	end
	local granted = Actions.claim(data, EconomyService.context(), index)
	PlotService.rebuild(player)
	if granted > 0 then
		EconomyService.logCash(player, false, granted, data.cash, "Onboarding", "StartingCash")
	end
	EconomyService.push(player)
	Net.remote("PlotState"):FireClient(player, { choosing = false, granted = granted })
	for _, callback in claimedCallbacks do
		task.spawn(callback, player)
	end
	if player.Character then
		task.spawn(placeCharacter, player, player.Character)
	end
end

local function onClaim(player: Player, wanted: unknown)
	if not RateLimit.allow(player, "RequestClaimPlot", 2, 4) then
		return
	end
	local index = Guard.int(wanted, 0, plotConfig.plotsPerServer - 1)
	if index == nil or indexOf[player] ~= nil or SaveService.get(player) == nil then
		return
	end
	if used[index] ~= nil then
		Net.remote("ActionResult"):FireClient(player, "claim", false, "PLOT_TAKEN")
		return
	end
	claim(player, index)
end

-- A returning player goes straight back to their plot, or to any free one if somebody else has it
-- in this server. A new player walks the street and chooses (D35).
local function onLoaded(player: Player)
	local data = SaveService.get(player)
	local free = firstFree()
	if free == nil then
		player:Kick("This server is full. Please join another one.")
		return
	end
	player.CharacterAdded:Connect(function(character)
		placeCharacter(player, character)
	end)
	if data and data.plot ~= nil then
		local mine = data.plot
		claim(player, if mine < plotConfig.plotsPerServer and used[mine] == nil then mine else free)
	else
		Net.remote("PlotState"):FireClient(player, { choosing = true, granted = 0 })
	end
end

local function onRemoving(player: Player)
	local index = indexOf[player]
	indexOf[player] = nil
	spawnOf[player] = nil
	local folder = PlotService.folderOf(player)
	if folder then
		folder:Destroy()
	end
	if index ~= nil then
		used[index] = nil
		vacant[index] = PlotBuilder.buildVacant(index, plotsFolder)
	end
end

function PlotService.init()
	plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = Workspace
	PlotBuilder.leaving(plotsFolder) -- the client waits for it
	PlotBuilder.hideSpawnPlate()
	Scenery.build(Workspace)
	for index = 0, plotConfig.plotsPerServer - 1 do
		vacant[index] = PlotBuilder.buildVacant(index, plotsFolder)
	end
	-- Reputation, passes and boosts change what a studio earns as well.
	EconomyService.onPushed(function(player)
		local data = SaveService.get(player)
		if indexOf[player] ~= nil and data then
			local ctx, perks = EconomyService.context(), PassService.perksOf(player)
			PlotBuilder.refreshIncome(player, data, ctx, plotsFolder, perks)
		end
	end)
	SaveService.onLoaded(onLoaded)
	SaveService.onRemoving(onRemoving)
	Players.PlayerRemoving:Connect(onRemoving) -- also frees a plot if the save never loaded
end

function PlotService.start()
	Net.remote("RequestClaimPlot").OnServerEvent:Connect(onClaim)
end

return PlotService
