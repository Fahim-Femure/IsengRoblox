--!strict
-- The instruments in the Instrument Hall of the Music Store (D57). Fifty of them are close to five thousand parts, so
-- every screen builds only those near its camera, one per frame, and takes them away again. The plinths, signs and blocks
-- to tap on are the server's (lib/StoreBuilder); an invisible "StoreItem" says where an item stands.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Instruments = require(Shared:WaitForChild("ui"):WaitForChild("Instruments") :: ModuleScript) :: any
local Store = require(Shared:WaitForChild("store"):WaitForChild("Store") :: ModuleScript) :: any
local plot = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local store = require(Shared:WaitForChild("config"):WaitForChild("store") :: ModuleScript) :: any

local SHOW, HIDE = 62, 74 -- studs from the camera
local LOOK_SECONDS = 0.25

export type Spot = { item: any, at: CFrame }

local StoreHall = {}

-- Where the instruments stand: their middle on the plinth, looking at whoever comes in.
function StoreHall.spots(): { Spot }
	local list = {}
	for _, section in store.sections do
		for _, item in section.items do
			if item.kind then
				local x, z = Store.toWorld(item.at[1], item.at[3])
				-- The store looks along +X, and a model's front is -Z.
				local at = CFrame.new(x, plot.ground + item.at[2], z) * CFrame.Angles(0, -math.pi / 2, 0)
				table.insert(list, { item = item, at = at })
			end
		end
	end
	return list
end

function StoreHall.draw(spot: Spot, parent: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = spot.item.id
	Instruments.build(spot.item.ref, spot.at, spot.item.scale, folder)
	folder.Parent = parent
	return folder
end

function StoreHall.start()
	local spots = StoreHall.spots()
	local shown: { [string]: Folder } = {}
	local holder = Instance.new("Folder")
	holder.Name = "InstrumentHall"
	holder.Parent = Workspace
	local wanted: { { spot: Spot, away: number } } = {}
	local last = 0
	RunService.Heartbeat:Connect(function()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		if os.clock() - last > LOOK_SECONDS then
			last = os.clock()
			local eye = camera.CFrame.Position
			table.clear(wanted)
			for _, spot in spots do
				local id = spot.item.id
				local away = (spot.at.Position - eye).Magnitude
				if shown[id] and away > HIDE then
					shown[id]:Destroy()
					shown[id] = nil
				elseif not shown[id] and away < SHOW then
					table.insert(wanted, { spot = spot, away = away })
				end
			end
			table.sort(wanted, function(a, b)
				return a.away > b.away
			end)
		end
		local next = table.remove(wanted) -- the nearest
		if next then
			shown[next.spot.item.id] = StoreHall.draw(next.spot, holder)
		end
	end)
end

return StoreHall
