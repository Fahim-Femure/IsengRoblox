--!strict
-- The gear in a studio: the model of each piece, and its sockets on a patch bar in front of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local portStyles = require(config:WaitForChild("portStyles") :: ModuleScript) :: any
local visuals = require(config:WaitForChild("deviceVisuals") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any

local AssetLibrary = require(script.Parent:WaitForChild("AssetLibrary") :: ModuleScript) :: any
local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any

local boxIn, hide, hideIf, label, rgb = Blocks.boxIn, Blocks.hide, Blocks.hideIf, Blocks.label, Blocks.rgb
local FLOOR_TOP = Blocks.FLOOR_TOP
local PORT_SIZE = Layout.PORT_SIZE
local WALNUT = Color3.fromHex("#6F4429")
local SOCKET_PLATE = Color3.fromHex("#8B868F") -- behind the sockets: neither the black nor the yellow ones vanish on it

local Gear = {}

-- One port marker: colour + shape per connector (ART.md §4).
local function makePort(port: any, cf: CFrame, parent: Instance): BasePart
	local style = portStyles.styles[port.connector]
	local color = if style then rgb(style.color) else Color3.new(1, 1, 1)
	local shape = if style then style.shape else "block"
	local p: BasePart
	local size = Vector3.new(PORT_SIZE, PORT_SIZE, PORT_SIZE)
	if shape == "wedge" then
		local w = Instance.new("WedgePart")
		w.Size = size
		w.CFrame = cf * CFrame.Angles(0, math.rad(90), 0)
		p = w
	else
		local b = Instance.new("Part")
		b.Size = size
		b.CFrame = cf
		if shape == "ball" then
			b.Shape = Enum.PartType.Ball
		elseif shape == "cylinder" then
			b.Shape = Enum.PartType.Cylinder
			b.Size = Vector3.new(PORT_SIZE * 1.2, PORT_SIZE * 0.8, PORT_SIZE * 0.8)
		elseif shape == "diamond" then
			b.CFrame = cf * CFrame.Angles(0, 0, math.rad(45))
		end
		p = b
	end
	p.Name = "Port_" .. port.id
	p.Anchored = true
	p.CanCollide = false
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	local attachment = Instance.new("Attachment")
	attachment.Name = "CableAttachment"
	attachment.Parent = p
	local styleLabel = if style then style.label else port.connector
	local portLabel = label(p, port.label .. " (" .. styleLabel .. ")", 1.1, 0.7, 40)
	portLabel.Name = "PortLabel"
	portLabel.Enabled = false -- shown by the client only while highlighted
	p.Parent = parent
	return p
end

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
		label(body, def.displayName, sy / 2 + 1.2, 1, 60)
	end
	if v.asset then
		local lift = if v.stand then v.standHeight * v.scale else 0
		local name = UiModels.device(placed.defId, studio.stage)
		local visual = AssetLibrary.clone(name, at * CFrame.new(0, lift, 0), v.scale, model)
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
		local p = makePort(port, at * CFrame.new(px, barY, barZ), model)
		p:SetAttribute("StudioId", studio.id)
		p:SetAttribute("DeviceId", placed.itemId)
		p:SetAttribute("PortId", port.id)
	end
	return model
end

-- Puts up the gear of a studio in `folder`. Only what changed is touched: new pieces are built, what is gone goes,
-- and what was moved moves, with its cables. `born`: called with every new piece.
function Gear.update(
	sframe: CFrame,
	studio: any,
	placedItems: { any },
	devices: { [string]: any },
	folder: Instance,
	born: (model: Model) -> ()
)
	local wanted: { [string]: any } = {}
	for _, placed in placedItems do
		wanted[placed.itemId] = placed
	end
	for _, model in folder:GetChildren() do
		if not wanted[model.Name] then
			model:Destroy()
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
