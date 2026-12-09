--!strict
-- One plot per player, up to 6 per server (D21, D27 K6). Builds the greybox from save data and
-- rebuilds it after any change that moves things (place, unplace, studio unlock).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local plotConfig = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config"):WaitForChild("plot") :: ModuleScript
) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local PlotBuilder = require(lib:WaitForChild("PlotBuilder") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local PlotService = {}

local plotsFolder: Folder
local indexOf: { [Player]: number } = {}
local used: { [number]: Player } = {}
local spawnOf: { [Player]: CFrame } = {}
local rebuiltCallbacks: { (player: Player) -> () } = {}

function PlotService.folderOf(player: Player): Folder?
	return plotsFolder and plotsFolder:FindFirstChild(tostring(player.UserId)) :: Folder?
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
	local built = PlotBuilder.build(player, index, data, EconomyService.context(), plotsFolder)
	spawnOf[player] = built.spawnCFrame
	for _, callback in rebuiltCallbacks do
		task.spawn(callback, player)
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

local function onLoaded(player: Player)
	local index: number? = nil
	for i = 0, plotConfig.plotsPerServer - 1 do
		if used[i] == nil then
			index = i
			break
		end
	end
	if index == nil then
		player:Kick("This server is full. Please join another one.")
		return
	end
	used[index] = player
	indexOf[player] = index
	PlotService.rebuild(player)
	player.CharacterAdded:Connect(function(character)
		placeCharacter(player, character)
	end)
	if player.Character then
		task.spawn(placeCharacter, player, player.Character)
	end
end

local function onRemoving(player: Player)
	local index = indexOf[player]
	if index ~= nil then
		used[index] = nil
	end
	indexOf[player] = nil
	spawnOf[player] = nil
	local folder = PlotService.folderOf(player)
	if folder then
		folder:Destroy()
	end
end

function PlotService.init()
	plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = Workspace
	PlotBuilder.buildStreet(plotsFolder)
	SaveService.onLoaded(onLoaded)
	SaveService.onRemoving(onRemoving)
	Players.PlayerRemoving:Connect(onRemoving) -- also frees a plot if the save never loaded
end

return PlotService
