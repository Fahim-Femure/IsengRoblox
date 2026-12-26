--!strict
-- The Teleport key (D57): a list of the places in town, and the ride there. The server picks the spot and does the
-- move (StoreService); this shows the train (ui/Curtain) until the player is there.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local plot = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local world = script.Parent.Parent:WaitForChild("world")
local CameraAim = require(world:WaitForChild("CameraAim") :: ModuleScript) :: any
local Curtain = require(ui:WaitForChild("Curtain") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local OwnPlot = require(world:WaitForChild("OwnPlot") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local ShopView = require(ui:WaitForChild("ShopView") :: ModuleScript) :: any
local StoreController = require(script.Parent:WaitForChild("StoreController") :: ModuleScript) :: any
local TravelView = require(ui:WaitForChild("TravelView") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local TRAVEL_SECONDS = 4 -- give up waiting for the server's move after this
local SETTLE_SECONDS = 0.35 -- after its answer the move is on this screen too
local HALL_EDGE = 3 -- studs around the Encore Hall and the Trading Post that still count as being there

local PLACES = {
	{ id = "home", name = "Home", about = "Your studios and your clients.", stop = "Your studio" },
	{ id = "cases", name = "Encore cases", about = "Six cases in the middle of town.", stop = "Encore Hall" },
	{ id = "trade", name = "Trading Post", about = "Swap band gear with others.", stop = "Trading Post" },
	{ id = "store", name = "Music Store", about = "Instruments, gear and cables.", stop = "Music Store" },
}

local TravelController = {}

local lawn: BasePart? = nil -- of the own plot
local travelling = false
local answeredAt: number? = nil

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local function rootPart(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Which of the places a point of the world belongs to; nil on the way between them.
function TravelController.placeAt(at: Vector3): string?
	local x, z = Store.toLot(at.X, at.Z)
	if Store.contains(x, z, 0) then
		return "store"
	elseif math.sqrt(at.X ^ 2 + at.Z ^ 2) < plot.street.hall + HALL_EDGE then
		return "cases"
	end
	local post = plot.street.post
	if math.abs(at.X - post.x) < post.half + HALL_EDGE and math.abs(at.Z) < plot.street.park then
		return "trade"
	end
	local mine = lawn
	if mine and mine.Parent then
		local on = mine.CFrame:PointToObjectSpace(at)
		if math.abs(on.X) < mine.Size.X / 2 and math.abs(on.Z) < mine.Size.Z / 2 then
			return "home"
		end
	end
	return nil
end

local function here(): string?
	local root = rootPart()
	return if root then TravelController.placeAt(root.Position) else nil
end

local function ride(place: any)
	local from = here()
	if travelling or from == place.id then
		return
	end
	travelling = true
	answeredAt = nil
	Panel.close()
	ShopView.close(HudController.gui())
	StoreController.setTravelling(true)
	WiringController.leaveCloseUp()
	local stop = "Main Street"
	for _, other in PLACES do
		stop = if other.id == from then other.stop else stop
	end
	Curtain.close(stop, place.stop)
	remote("RequestTravel"):FireServer(place.id)
	local deadline = os.clock() + TRAVEL_SECONDS
	local arrived = false
	while os.clock() < deadline and not arrived do
		task.wait(0.05)
		local answered = answeredAt
		arrived = here() == place.id or (answered ~= nil and os.clock() - answered > SETTLE_SECONDS)
	end
	local root = rootPart()
	if arrived and root then
		task.wait(0.1) -- let the move settle, then look the way the character does
		CameraAim.behind(root, 4)
	end
	travelling = false
	StoreController.setTravelling(false)
	Curtain.open()
	if not arrived then
		HudController.showMessage("Can't go there right now. Try again.", "error")
	end
end

-- Rides to one of the places without the list (NeedsController).
function TravelController.go(id: string)
	for _, place in PLACES do
		if place.id == id then
			ride(place)
		end
	end
end

function TravelController.close()
	TravelView.close(HudController.gui())
end

function TravelController.isOpen(): boolean
	return TravelView.isOpen(HudController.gui())
end

-- "close", or the key of a place: for the marker of the tutorial (GuideController).
function TravelController.find(id: string): GuiObject?
	return TravelView.find(HudController.gui(), id)
end

function TravelController.open()
	if travelling then
		return
	elseif TravelController.isOpen() then
		TravelController.close()
		return
	elseif WiringController.isHolding() then
		HudController.showMessage("Finish or drop the cable first.", "info")
		return
	elseif PlacementController.isPlacing() then
		HudController.showMessage("Put that down first.", "info")
		return
	end
	Panel.close()
	ShopView.close(HudController.gui())
	local at, cards = here(), {}
	for _, place in PLACES do
		table.insert(cards, { id = place.id, name = place.name, about = place.about, here = place.id == at })
	end
	TravelView.open(HudController.gui(), cards, function(id: string)
		TravelController.close()
		TravelController.go(id)
	end, TravelController.close)
end

function TravelController.start()
	HudController.onTravel(TravelController.open)
	OwnPlot.watch("Lawn", function(part)
		lawn = part
	end)
	remote("ActionResult").OnClientEvent:Connect(function(action, ok)
		if action == "travel" and ok and travelling then
			answeredAt = os.clock()
		end
	end)
end

return TravelController
