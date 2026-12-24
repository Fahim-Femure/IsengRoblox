--!strict
-- The next room (D36): what it costs and how far the player is, on the HUD once the tutorial is over,
-- and on the pad in front of the empty lot, where it can be bought. The server decides (RequestBuy).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NextStudio = require(Shared:WaitForChild("studio"):WaitForChild("NextStudio") :: ModuleScript) :: any
local shopList = require(Shared:WaitForChild("config"):WaitForChild("shop") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local HudView = require(ui:WaitForChild("HudView") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any

local HOLD_SECONDS = 0.5 -- so nobody spends their Cash by walking past
local REACH = 12
local ASK_SECONDS = 3 -- between two tries to buy

local UpgradeController = {}

local player = Players.LocalPlayer
local goal: any = nil -- NextStudio.Goal
local pad: BasePart? = nil
local prompt: ProximityPrompt? = nil
local lines: { [string]: TextLabel } = {}
local asked = 0

local function buy()
	local g = goal
	if not g then
		return
	end
	if not g.ready then
		HudController.showMessage(NextStudio.missing(g), "info")
		return
	end
	if os.clock() - asked < ASK_SECONDS then
		return
	end
	asked = os.clock()
	for _, item in shopList do
		if item.kind == "studio" and item.refId == g.studioId then
			local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestBuy") :: RemoteEvent
			remote:FireServer(item.id)
		end
	end
end

local function render()
	local g = goal
	HudController.setGoal(g)
	if not (g and pad and prompt) then
		return
	end
	prompt.ObjectText = g.name
	prompt.ActionText = if g.ready then "Build" else "What do I need?"
	prompt.HoldDuration = if g.ready then HOLD_SECONDS else 0
	lines.name.Text = g.name
	lines.cash.Text = HudView.withCommas(math.min(g.cash, g.price))
		.. " / "
		.. HudView.withCommas(g.price)
		.. " Cash"
	lines.reputation.Text =
		string.format("Reputation %d / %d", math.min(g.reputation, g.minReputation), g.minReputation)
	lines.hint.Text = if g.ready then "Stand here to build it!" else "Play sessions to earn more"
	lines.cash.TextColor3 = if g.cash >= g.price then Theme.color.good else Theme.color.text
	lines.reputation.TextColor3 = if g.reputation >= g.minReputation
		then Theme.color.good
		else Theme.color.text
	lines.hint.TextColor3 = if g.ready then Theme.color.accent else Theme.color.textMuted
end

-- The sign floating over the pad, and the prompt to buy. Only the owner has them.
local function dress(part: BasePart)
	pad = part
	local gui = Instance.new("BillboardGui")
	gui.Name = "UpgradeSign"
	gui.Size = UDim2.fromScale(14, 7.1)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 8.5, 0)
	gui.MaxDistance = 110
	gui.LightInfluence = 0
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Theme.color.panel
	frame.BackgroundTransparency = 0.08
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.12, 0)
	corner.Parent = frame
	frame.Parent = gui
	local function line(name: string, y: number, h: number, color: Color3)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0.06, y)
		t.Size = UDim2.fromScale(0.88, h)
		t.FontFace = Theme.font.bold
		t.TextScaled = true
		t.TextColor3 = color
		t.Text = ""
		t.Parent = frame
		lines[name] = t
	end
	line("name", 0.06, 0.28, Theme.color.text)
	line("cash", 0.37, 0.18, Theme.color.text)
	line("reputation", 0.56, 0.18, Theme.color.text)
	line("hint", 0.77, 0.16, Theme.color.textMuted)
	gui.Parent = part

	local p = Instance.new("ProximityPrompt")
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.MaxActivationDistance = REACH
	p.RequiresLineOfSight = false
	p.Triggered:Connect(buy)
	p.Parent = part
	prompt = p
	render()
end

local function look(inst: Instance)
	if inst.Name == "UpgradePad" and inst:IsA("BasePart") then
		dress(inst)
	end
end

function UpgradeController.start()
	HudController.onUpgrade(buy)
	StateController.onChanged(function(state)
		goal = NextStudio.goal(state)
		render()
	end)
	local plots = Workspace:WaitForChild("Plots")
	local function adopt(plot: Instance)
		if plot.Name == tostring(player.UserId) then
			plot.DescendantAdded:Connect(look)
			for _, inst in plot:GetDescendants() do
				look(inst)
			end
		end
	end
	plots.ChildAdded:Connect(adopt)
	for _, plot in plots:GetChildren() do
		adopt(plot)
	end
end

return UpgradeController
