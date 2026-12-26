--!strict
-- The shared Music Store (D37): builds it once per server, and tells the shop who is in it. Brings players there, to
-- the Encore Hall (D57), the Trading Post, home, and from one of their studios to another (M2). Moving is a request like any other: the server picks the place and does the move.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local EncoreHall = require(lib:WaitForChild("EncoreHall") :: ModuleScript) :: any
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local StoreBuilder = require(lib:WaitForChild("StoreBuilder") :: ModuleScript) :: any
local TradingPost = require(lib:WaitForChild("TradingPost") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local TelemetryService = require(script.Parent:WaitForChild("TelemetryService") :: ModuleScript) :: any

local STREAM_SECONDS = 2 -- how long to wait for the destination to load on the player's side
local MARGIN = 6 -- studs around the lot that still count, for lag

local StoreService = {}

local arrivals = 0

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- The player's character is on the store's lot.
function StoreService.isInside(player: Player): boolean
	local root = rootOf(player)
	if not root then
		return false
	end
	local x, z = Store.toLot(root.Position.X, root.Position.Z)
	return Store.contains(x, z, MARGIN)
end

local function onTravel(player: Player, where: unknown)
	if not RateLimit.allow(player, "RequestTravel", 1, 3) then
		return
	end
	local home = PlotService.arrivalOf(player)
	if home == nil or not rootOf(player) then
		return
	end
	local target: CFrame?
	if where == "store" then
		arrivals += 1
		target = StoreBuilder.arrival(arrivals)
	elseif where == "cases" then
		arrivals += 1
		target = EncoreHall.arrival(arrivals)
	elseif where == "trade" then
		arrivals += 1
		target = TradingPost.arrival(arrivals)
	elseif where == "home" then
		target = home
	else
		local studioId = Guard.id(where)
		target = if studioId then PlotService.doorOf(player, studioId) else nil
	end
	if not target then
		return
	end
	-- Load the place first; without streaming this returns at once.
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, STREAM_SECONDS)
	end)
	local root = rootOf(player) -- may have changed while waiting
	if root then
		(root.Parent :: Model):PivotTo(target)
		root.AssemblyLinearVelocity = Vector3.zero
		Net.remote("ActionResult"):FireClient(player, "travel", true, nil)
		TelemetryService.note(player, "store", where == "store")
	end
end

function StoreService.init()
	StoreBuilder.build(Workspace)
end

function StoreService.start()
	Net.remote("RequestTravel").OnServerEvent:Connect(onTravel)
end

return StoreService
