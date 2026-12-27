--!strict
-- What this screen adds to the Music Store in the world (D37): writing and icons on its signs, a price
-- tag over every item, and taps on the items. The building itself comes from the server (StoreBuilder);
-- its parts may stream in at any time, so everything is hung on them as they appear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local store = require(Shared:WaitForChild("config"):WaitForChild("store") :: ModuleScript) :: any
local visuals = require(Shared:WaitForChild("config"):WaitForChild("deviceVisuals") :: ModuleScript) :: any

local Prompts = require(script.Parent:WaitForChild("Prompts") :: ModuleScript) :: any
local ui = script.Parent.Parent:WaitForChild("ui")
local Icons = require(ui:WaitForChild("Icons") :: ModuleScript) :: any
local StoreView = require(ui:WaitForChild("StoreView") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any

local PIXELS = 40 -- per stud on a sign
local PROP_HEIGHT = { case = 1.9, coil = 1.2, drums = 4.4, keys = 3 }
local TAG_GAP = 0.5 -- studs between an item and its tag
local TAP_REACH = 90 -- studs from the camera
local TAP_MAX_MOVE = 12 -- pixels; more turns the camera
local SIGN_ICON, ICON_SIZE = 1.45, 2.4 -- studs, on a sign and on a back panel

type Tag = { gui: BillboardGui, item: any, part: BasePart, key: string }

local StoreWorld = {}

local items: { [string]: any } = {}
for _, section in store.sections do
	for _, item in section.items do
		items[item.id] = item
	end
end

local tags: { [string]: Tag } = {}
local onCashier: () -> () = function() end

local function surface(part: BasePart): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Writing"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Face = Enum.NormalId.Back -- the front of the store's furniture
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS
	gui.LightInfluence = 1
	gui.MaxDistance = 160
	gui.Parent = part
	return gui
end

local function middle(gui: SurfaceGui, size: number): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size * PIXELS, size * PIXELS)
	frame.BackgroundTransparency = 1
	frame.Parent = gui
	return frame
end

-- The light of the neon guitar on the plush behind it (D73): lines along its outline, wide and faint to narrow and
-- bright. Each has: how far it reaches to either side in studs, what is added to what lies under it, and its colour.
local HALO_PIXELS = 8 -- per stud: a line is a hundred pixels wide at most
local HALO = {
	{ 6.2, 0.03, "#D9541E" },
	{ 5, 0.035, "#DE5F20" },
	{ 3.9, 0.05, "#E56C25" },
	{ 2.9, 0.07, "#EB7A2B" },
	{ 2, 0.1, "#F28A33" },
	{ 1.3, 0.13, "#F89B3D" },
	{ 0.7, 0.16, "#FFB04A" },
}

local function drawHalo(part: BasePart, line: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Halo"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = HALO_PIXELS
	gui.LightInfluence = 0
	gui.MaxDistance = 700
	local points = {}
	for x, y in string.gmatch(line, "(%S+) (%S+)") do
		table.insert(points, Path2DControlPoint.new(UDim2.fromScale(tonumber(x) or 0, tonumber(y) or 0)))
	end
	table.insert(points, points[1]) -- closed by hand, and a little further: `Closed` leaves a gap in a line this wide
	table.insert(points, points[2])
	for i, layer in HALO do
		local path = Instance.new("Path2D")
		path.Color3 = Color3.new(1, 1, 1) -- the gradient tints this
		path.Thickness = 2 * (layer[1] :: number) * HALO_PIXELS
		path.ZIndex = i
		-- A Path2D has no transparency of its own, and a CanvasGroup is opaque on a surface in the world.
		local fade = Instance.new("UIGradient")
		fade.Color = ColorSequence.new(Color3.fromHex(layer[3] :: string))
		fade.Transparency = NumberSequence.new(1 - (layer[2] :: number))
		fade.Parent = path
		path:SetControlPoints(points)
		path.Parent = gui
	end
	gui.Parent = part
end

local function heightOf(item: any): number
	if item.prop then
		return (PROP_HEIGHT :: any)[item.prop]
	end
	local v = visuals[item.ref]
	-- A mic's size includes its stand, which it does not have here.
	return if v.stand then 1.3 else v.size[2] / v.scale * item.scale
end

local function dress(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	local text, icon = part:GetAttribute("SignText"), part:GetAttribute("SignIcon")
	local panel, itemId = part:GetAttribute("PanelIcon"), part:GetAttribute("StoreItem")
	local halo = part:GetAttribute("Halo")
	if typeof(halo) == "string" then
		drawHalo(part, halo)
	elseif part:GetAttribute("Cashier") then
		local options = { object = "Cashier", action = "See everything", reach = store.cashier.reach }
		Prompts.new(part, options, function()
			onCashier()
		end)
	elseif typeof(text) == "string" then
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(0.92, 0.78)
		label.Position = UDim2.fromScale(0.04, 0.11)
		label.FontFace = Theme.font.bold
		label.TextScaled = true
		label.TextColor3 = Theme.color.ink
		label.Text = text
		label.Parent = surface(part)
	elseif typeof(icon) == "string" then
		local tint = if part:GetAttribute("SignDark") then Theme.color.ink else Theme.color.text
		Icons.fill(middle(surface(part), SIGN_ICON), icon, tint, SIGN_ICON * PIXELS)
	elseif typeof(panel) == "string" then
		Icons.fill(middle(surface(part), ICON_SIZE), panel, Theme.color.face, ICON_SIZE * PIXELS)
	elseif typeof(itemId) == "string" and items[itemId] then
		local item = items[itemId]
		local gui = Instance.new("BillboardGui")
		gui.Name = "PriceTag"
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		gui.SizeOffset = Vector2.new(0, 0.5) -- stands on its point
		-- The block starts 0.2 studs below the item's base (StoreBuilder).
		local base = -part.Size.Y / 2 + 0.2
		gui.StudsOffsetWorldSpace = Vector3.new(0, base + heightOf(item) + TAG_GAP, 0)
		gui.Enabled = false
		gui.Parent = part
		tags[itemId] = { gui = gui, item = item, part = part, key = "" }
	end
end

-- The item under a point on the screen, unless something else of the store is in front of it. (A
-- ClickDetector would also take clicks that a button on the screen was meant to get.)
local function itemAt(building: Instance, position: Vector3): any?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = camera:ScreenPointToRay(position.X, position.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { building }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * TAP_REACH, params)
	local id = hit and hit.Instance:GetAttribute("StoreItem")
	return if typeof(id) == "string" then items[id] else nil
end

local function listen(building: Instance, onTapped: (item: any) -> ())
	local began: { [InputObject]: Vector3 } = {}
	UserInputService.InputBegan:Connect(function(input, processed)
		local t = input.UserInputType
		if not processed and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
			began[input] = input.Position
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local from = began[input]
		began[input] = nil
		if from and (input.Position - from).Magnitude <= TAP_MAX_MOVE then
			local item = itemAt(building, input.Position)
			if item then
				onTapped(item)
			end
		end
	end)
end

-- `atCashier`: the player asks at the counter.
function StoreWorld.start(onTapped: (item: any) -> (), atCashier: () -> ())
	onCashier = atCashier
	local building = Workspace:WaitForChild("MusicStore")
	building.DescendantAdded:Connect(dress)
	building.DescendantRemoving:Connect(function(part)
		for id, tag in tags do
			if tag.part == part then
				tags[id] = nil
			end
		end
	end)
	for _, part in building:GetDescendants() do
		dress(part)
	end
	listen(building, onTapped)
end

-- Shows the tags near `from`; nil hides them all. `lookOf` tells what to write (StoreView.Look), and a
-- tag is only written again when `keyOf` changes.
function StoreWorld.update(from: Vector3?, keyOf: (item: any) -> string, lookOf: (item: any) -> any)
	local reach = store.tagReach
	for _, tag in tags do
		local distance = if from then (tag.part.Position - from).Magnitude else math.huge
		-- Not from behind: the big strip shares its table with the cables on the other side.
		local ahead = if from then (from - tag.part.Position):Dot(tag.part.CFrame.ZVector) > -1 else false
		local near = distance < reach and ahead
		tag.gui.Enabled = near
		if near then
			local key = keyOf(tag.item)
			if key ~= tag.key then
				tag.key = key
				StoreView.tag(tag.gui, tag.item, lookOf(tag.item))
			end
			local fade = tag.gui:FindFirstChild("Fade")
			if fade and fade:IsA("CanvasGroup") then
				fade.GroupTransparency = math.clamp((distance - reach / 2) / (reach / 2), 0, 1)
			end
		end
	end
end

-- The block of an item in the store, once it has streamed in.
function StoreWorld.partOf(itemId: string): BasePart?
	local tag = tags[itemId]
	return if tag and tag.part:IsDescendantOf(Workspace) then tag.part else nil
end

return StoreWorld
