--!strict
-- Tutorial banner (GDD 9): shows the current step text; "ack" steps get an OK button. The server
-- decides which step is current from game state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any

local TutorialController = {}

local frame: Frame
local label: TextLabel
local ok: TextButton
local currentId: string? = nil

local function build()
	local style = HudController.style()
	frame = Instance.new("Frame")
	frame.Name = "Tutorial"
	frame.AnchorPoint = Vector2.new(0.5, 0)
	-- The free column between the client card (ends at 0.32) and the wallet (starts at 0.74).
	frame.Position = UDim2.fromScale(0.53, 0.13)
	frame.Size = UDim2.fromScale(0.38, 0.1)
	frame.BackgroundColor3 = Color3.fromRGB(0x23, 0x4A, 0x5C)
	frame.BackgroundTransparency = 0.05
	frame.Visible = false
	style.corner(frame, 12)
	local size = Instance.new("UISizeConstraint")
	size.MinSize = Vector2.new(300, 56)
	size.MaxSize = Vector2.new(700, 96)
	size.Parent = frame
	label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(12, 4)
	label.Size = UDim2.new(1, -110, 1, -8)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = style.cream
	local t = Instance.new("UITextSizeConstraint")
	t.MaxTextSize = 18
	t.Parent = label
	label.Parent = frame
	ok = Instance.new("TextButton")
	ok.AnchorPoint = Vector2.new(1, 0.5)
	ok.Position = UDim2.new(1, -8, 0.5, 0)
	ok.Size = UDim2.fromOffset(88, 46)
	ok.Text = "OK"
	ok.Font = Enum.Font.GothamBold
	ok.TextScaled = true
	ok.TextColor3 = style.cream
	ok.BackgroundColor3 = style.good
	style.corner(ok, 10)
	ok.Parent = frame
	ok.Activated:Connect(function()
		style.pop(ok)
		if currentId then
			(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestTutorialAck") :: RemoteEvent):FireServer(
				currentId
			)
		end
	end)
	frame.Parent = HudController.gui()
end

local function onStep(step: any)
	if typeof(step) ~= "table" then
		currentId = nil
		frame.Visible = false
		return
	end
	if step.id ~= currentId then
		HudController.style().pop(frame)
	end
	currentId = step.id
	label.Text = string.format("Step %d/%d · %s", step.index, step.total, step.text)
	ok.Visible = step.needsAck == true
	frame.Visible = true
end

function TutorialController.start()
	build()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TutorialState") :: RemoteEvent
	remote.OnClientEvent:Connect(onStep)
end

return TutorialController
