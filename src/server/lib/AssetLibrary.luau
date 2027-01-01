--!strict
-- The imported 3D models (D30, D31): the `Assets` folder of the place, made in Blender and imported
-- once (art/blender/README.md). It is not in this repository's Rojo tree, so every caller must cope
-- with a missing model: `clone` then returns nil and the greybox block stays visible. Newer gear has a
-- simple look of its own until then (ui/StoreProps, deviceVisuals `prop`), and the special bands need no import at all
-- (ui/BandArt).
--
-- Models are visuals only. Collision, taps and reach use the blocks PlotBuilder makes around them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local tints = require(Shared:WaitForChild("config"):WaitForChild("assetTints") :: ModuleScript) :: any
local BandArt = require(Shared:WaitForChild("ui"):WaitForChild("BandArt") :: ModuleScript) :: any
local StoreProps = require(Shared:WaitForChild("ui"):WaitForChild("StoreProps") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any

local AssetLibrary = {}

local index: { [string]: Model }? = nil
local made: { [string]: boolean } = {} -- by ui/BandArt

local function build(): { [string]: Model }
	local map: { [string]: Model } = {}
	local folder = ServerStorage:FindFirstChild("Assets") or ReplicatedStorage:FindFirstChild("Assets")
	if not folder then
		warn("[AssetLibrary] no Assets folder: showing greybox blocks")
		return map
	end
	-- Clients only need the copies placed in the world, not the whole library.
	folder.Parent = ServerStorage
	for _, inst in folder:GetDescendants() do
		if inst:IsA("Model") and (string.find(inst.Name, "^SM_") or string.find(inst.Name, "^CH_")) then
			map[inst.Name] = inst
			local colours = tints[inst.Name]
			for _, mesh in inst:GetDescendants() do
				if mesh:IsA("BasePart") then
					mesh.Anchored = true
					mesh.CanCollide = false
					mesh.CanQuery = false
					mesh.CanTouch = false
					local suffix = string.sub(mesh.Name, #inst.Name + 1)
					local hex = colours and colours[suffix]
					if hex then
						mesh.Color = Color3.fromHex(hex)
						if string.find(suffix, "^_Glow") then
							mesh.Material = Enum.Material.Neon
							mesh.CastShadow = false
						end
					end
				end
			end
		end
	end
	return map
end

-- A copy of the model with its pivot (bottom centre, front = -Z) at `cf`, or nil if not imported.
function AssetLibrary.clone(name: string, cf: CFrame, scale: number?, parent: Instance): Model?
	if index == nil then
		index = build()
	end
	local known = index :: { [string]: Model }
	if not made[name] and BandArt.has(name) then
		made[name] = true
		known[name] = BandArt.model(name) -- also if an older model of it was imported
	end
	local prop = if known[name] then nil else UiModels.propOf(name)
	if prop then
		known[name] = StoreProps.build(prop)
		known[name].Name = name
	end
	local source = known[name]
	if not source then
		return nil
	end
	local copy = source:Clone()
	if scale and scale ~= 1 then
		copy:ScaleTo(scale)
		copy:SetAttribute("Scale", scale) -- for what moves on it (client/world/LiveGear)
	end
	copy:PivotTo(cf)
	copy.Parent = parent
	return copy
end

return AssetLibrary
