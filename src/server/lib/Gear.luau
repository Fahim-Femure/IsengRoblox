--!strict
-- The gear in a studio: the model of each piece, and its sockets on a patch bar in front of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local visuals = require(config:WaitForChild("deviceVisuals") :: ModuleScript) :: any
local Rent = require(Shared:WaitForChild("clients"):WaitForChild("Rent") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any

local AssetLibrary = require(script.Parent:WaitForChild("AssetLibrary") :: ModuleScript) :: any
local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local Sockets = require(script.Parent:WaitForChild("Sockets") :: ModuleScript) :: any

local boxIn, hide, hideIf, label, rgb = Blocks.boxIn, Blocks.hide, Blocks.hideIf, Blocks.label, Blocks.rgb
local FLOOR_TOP = Blocks.FLOOR_TOP
local PORT_SIZE = Layout.PORT_SIZE
local WALNUT = Color3.fromHex("#6F4429")
local GOLD = Color3.fromHex("#FFD27A") -- what an instrument brings
local NAME_REACH = 26 -- studs from the camera to read a name; more in the close-up (client/world/GearTags)
local SOCKET_PLATE = Color3.fromHex("#8B868F") -- behind the sockets: neither black nor bright ones vanish on it

local Gear = {}

-- Where an item stands: its base centre, facing the way its ports do.
local function itemFrame(sframe: CFrame, studio: any, spot: any, v: any): CFrame
	return sframe
		* CFrame.new(studio.size[1] - spot.x, FLOOR_TOP + v.elevation, spot.z)
		* CFrame.Angles(0, math.rad(spot.r), 0)
end

local function build(sframe: CFrame, studio: any, placed: any, def: any, folder: Instance): Model
	local v = visuals[placed.defId] or { size = { 2, 2, 2 }, elevation = 0, color = { 200, 200, 200 } }
	local tier = "_T" .. studio.stage
	local model = Instance.new("Model")
	model.Name = placed.itemId
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("StudioId", studio.id)
	model:SetAttribute("ItemId", placed.itemId)
	model:SetAttribute("DefId", placed.defId)
	model.Parent = folder
	local sx, sy, sz = v.size[1], v.size[2], v.size[3]
	local at = itemFrame(sframe, studio, placed.spot, v)
	local depth = sz

	if v.elevation > 0 and not v.wall then
		local dw, dd = math.max(Layout.DESK[1], sx), math.max(Layout.DESK[2], sz)
		local desk = boxIn(at, "Table", -dw / 2, -v.elevation, -dd / 2, dw / 2, 0, dd / 2, WALNUT, model)
		local deskAt = at * CFrame.new(0, -v.elevation, 0)
		for _, x in UiModels.desks(sx) do
			local rack = AssetLibrary.clone(
				"SM_Rack_Slot" .. tier,
				deskAt * CFrame.new(x, 0, 0),
				v.elevation / UiModels.DESK_HEIGHT,
				model
			)
			hideIf(rack, { desk })
		end
		depth = dd
	end

	local body = boxIn(at, "Body", -sx / 2, 0, -sz / 2, sx / 2, sy, sz / 2, rgb(v.color), model)
	body:SetAttribute("StudioId", studio.id)
	body:SetAttribute("ItemId", placed.itemId)
	model.PrimaryPart = body
	if def then -- decor needs no name tag
		local gain = Rent.text(placed.defId)
		-- Only close by, and not through a wall.
		label(body, def.displayName, sy / 2 + (if gain then 2 else 1.2), 1, NAME_REACH).AlwaysOnTop = false
		if gain then
			local plate = label(body, gain, sy / 2 + 1.1, 0.85, NAME_REACH)
			plate.Name = "Gain"
			plate.AlwaysOnTop = false
			local words = plate:FindFirstChildOfClass("TextLabel")
			if words then
				words.TextColor3 = GOLD
			end
		end
	end
	if v.asset then
		local lift = if v.stand then v.standHeight * v.scale else 0
		local name = UiModels.device(placed.defId, studio.stage)
		local turn = CFrame.Angles(0, if v.turned then math.pi else 0, 0)
		local visual = AssetLibrary.clone(name, at * CFrame.new(0, lift, 0) * turn, v.scale, model)
		if visual then
			hide(body, true)
			if v.stand then
				AssetLibrary.clone(v.stand .. tier, at, v.scale, model)
			end
		end
	end
	if not def then
		return model -- decor: no ports
	end

	-- Ports sit on a patch bar in front of the item: big enough to tap, whatever side the real sockets
	-- are on (D31).
	local count = #def.ports
	local spacing, half = Layout.portRow(count, sx)
	local barY = if v.elevation > 0 then -0.9 else 0.75
	local barZ = -depth / 2 - PORT_SIZE / 2 - 0.1
	local bar = boxIn(
		at,
		"PatchBar",
		-half,
		barY - 0.65,
		barZ + 0.1,
		half,
		barY + 0.65,
		barZ + PORT_SIZE / 2,
		SOCKET_PLATE,
		model
	)
	bar.CanCollide = false
	bar.Material = Enum.Material.Metal
	for index, port in def.ports do
		-- first port on the left as seen from the street (+X is right to left there)
		local px = ((count + 1) / 2 - index) * spacing
		local p = Sockets.build(port, at * CFrame.new(px, barY, barZ), model)
		p:SetAttribute("StudioId", studio.id)
		p:SetAttribute("DeviceId", placed.itemId)
		p:SetAttribute("PortId", port.id)
	end
	return model
end

-- Puts up the gear of a studio in `folder`. Only what changed is touched: new pieces are built, what is gone goes,
-- and what was moved moves, with its cables. `born`: called with every new piece, `gone`: with every one that is no
-- longer there.
function Gear.update(
	sframe: CFrame,
	studio: any,
	placedItems: { any },
	devices: { [string]: any },
	folder: Instance,
	born: (model: Model) -> (),
	gone: (model: Instance) -> ()
)
	local wanted: { [string]: any } = {}
	for _, placed in placedItems do
		wanted[placed.itemId] = placed
	end
	for _, model in folder:GetChildren() do
		if not wanted[model.Name] then
			gone(model)
		end
	end
	for _, placed in placedItems do
		local s = placed.spot
		local spot = string.format("%.2f %.2f %d", s.x, s.z, s.r)
		local v = visuals[placed.defId] or { elevation = 0 }
		local at = itemFrame(sframe, studio, s, v)
		local standing = folder:FindFirstChild(placed.itemId) :: Model?
		local model = standing or build(sframe, studio, placed, devices[placed.defId], folder)
		if not standing then
			born(model)
		elseif model:GetAttribute("Spot") ~= spot then
			local before = model:GetAttribute("At") :: CFrame
			model:PivotTo(at * before:Inverse() * model:GetPivot())
		end
		model:SetAttribute("Spot", spot)
		model:SetAttribute("At", at)
	end
end

return Gear
