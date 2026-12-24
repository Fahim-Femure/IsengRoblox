--!strict
-- The sign over the head of a player with the VIP pass (config/robux).
local NAME = "VipTag"

local VipTag = {}

VipTag.GOLD = Color3.fromHex("#E0B040")
local INK = Color3.fromHex("#2B2A2E")

function VipTag.show(character: Model?, on: boolean)
	local head = character and character:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild(NAME)
	if on == (old ~= nil) then
		return
	elseif old then
		old:Destroy()
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = NAME
	gui.Size = UDim2.fromScale(2.2, 0.9)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0) -- above the name Roblox shows
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = VipTag.GOLD
	label.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
	label.TextScaled = true
	label.TextColor3 = INK
	label.Text = "VIP"
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.Parent = label
	label.Parent = gui
	gui.Parent = head
end

return VipTag
