--!strict
-- M0 HUD (PLAN.md step 9): client card with signal score, per-item status, message line,
-- "Suggest" and cable-tier buttons. Renders state only; it never decides anything.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local FAST = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local CREAM = Color3.fromRGB(0xFA, 0xF6, 0xEF)
local PANEL = Color3.fromRGB(0x22, 0x1E, 0x24)
local BAD = Color3.fromRGB(0xD9, 0x4A, 0x3A)
local MID = Color3.fromRGB(0xE8, 0xB0, 0x3A)
local GOOD = Color3.fromRGB(0x5C, 0xC0, 0x6A)

export type MessageKind = "info" | "warn" | "error" | "success"

local HudController = {}

local gui: ScreenGui
local title: TextLabel
local scoreFill: Frame
local scoreText: TextLabel
local itemList: Frame
local message: TextLabel
local suggestButton: TextButton
local cableButton: TextButton
local viewButton: TextButton
local shopButton: TextButton
local clientsButton: TextButton
local wallet: TextLabel
local column: Frame
local actionsList: UIListLayout
local fillTween: Tween?
local messageToken = 0

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function textLabel(name: string, parent: Instance, maxSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.TextColor3 = CREAM
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = maxSize
	constraint.MinTextSize = 10
	constraint.Parent = label
	label.Parent = parent
	return label
end

local function button(name: string, text: string, parent: Instance, order: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.LayoutOrder = order
	b.Size = UDim2.fromScale(1, 0.3)
	b.BackgroundColor3 = PANEL
	b.TextColor3 = CREAM
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Text = text
	b.AutoButtonColor = true
	corner(b, 12)
	local size = Instance.new("UISizeConstraint")
	size.MinSize = Vector2.new(130, 48) -- >= 44 px touch target (GDD 3.5)
	size.MaxSize = Vector2.new(260, 72)
	size.Parent = b
	local textSize = Instance.new("UITextSizeConstraint")
	textSize.MaxTextSize = 22
	textSize.Parent = b
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = b
	b.Parent = parent
	return b
end

local function pop(target: GuiObject)
	local scale = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = target
	scale.Scale = 1.08
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
end

function HudController.init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) -- it covers the wallet

	gui = Instance.new("ScreenGui")
	gui.Name = "SignalHud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- Client card, top-left.
	local card = Instance.new("Frame")
	card.Name = "ClientCard"
	card.Position = UDim2.fromScale(0.02, 0.04)
	card.Size = UDim2.fromScale(0.3, 0.3)
	card.BackgroundColor3 = PANEL
	card.BackgroundTransparency = 0.1
	corner(card, 14)
	local cardSize = Instance.new("UISizeConstraint")
	cardSize.MinSize = Vector2.new(230, 160)
	cardSize.MaxSize = Vector2.new(380, 260)
	cardSize.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = card
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = card
	card.Parent = gui

	title = textLabel("Title", card, 20)
	title.Size = UDim2.fromScale(1, 0.18)
	title.LayoutOrder = 1
	title.Text = "Client"

	local bar = Instance.new("Frame")
	bar.Name = "ScoreBar"
	bar.Size = UDim2.fromScale(1, 0.12)
	bar.BackgroundColor3 = Color3.fromRGB(0x3A, 0x34, 0x3C)
	bar.LayoutOrder = 2
	corner(bar, 8)
	bar.Parent = card
	scoreFill = Instance.new("Frame")
	scoreFill.Name = "Fill"
	scoreFill.Size = UDim2.fromScale(0, 1)
	scoreFill.BackgroundColor3 = BAD
	corner(scoreFill, 8)
	scoreFill.Parent = bar

	scoreText = textLabel("ScoreText", card, 18)
	scoreText.Size = UDim2.fromScale(1, 0.14)
	scoreText.LayoutOrder = 3
	scoreText.Text = "Signal: 0 / 100"

	itemList = Instance.new("Frame")
	itemList.Name = "Items"
	itemList.Size = UDim2.fromScale(1, 0.45)
	itemList.BackgroundTransparency = 1
	itemList.LayoutOrder = 4
	local itemLayout = Instance.new("UIListLayout")
	itemLayout.Padding = UDim.new(0, 4)
	itemLayout.SortOrder = Enum.SortOrder.LayoutOrder
	itemLayout.Parent = itemList
	itemList.Parent = card

	-- Message line, bottom-centre.
	message = Instance.new("TextLabel")
	message.Name = "Message"
	message.AnchorPoint = Vector2.new(0.5, 1)
	message.Position = UDim2.fromScale(0.42, 0.97)
	message.Size = UDim2.fromScale(0.55, 0.08)
	message.BackgroundColor3 = PANEL
	message.BackgroundTransparency = 0.15
	message.TextColor3 = CREAM
	message.Font = Enum.Font.GothamBold
	message.TextScaled = true
	message.TextWrapped = true
	message.Visible = false
	corner(message, 10)
	local messageSize = Instance.new("UITextSizeConstraint")
	messageSize.MaxTextSize = 20
	messageSize.Parent = message
	local messagePad = Instance.new("UIPadding")
	messagePad.PaddingLeft = UDim.new(0, 10)
	messagePad.PaddingRight = UDim.new(0, 10)
	messagePad.Parent = message
	message.Parent = gui

	-- Action buttons, stacked bottom-right so they never overlap on short screens.
	local actions = Instance.new("Frame")
	actions.Name = "Actions"
	actions.AnchorPoint = Vector2.new(1, 1)
	actions.Position = UDim2.fromScale(0.98, 0.97)
	actions.Size = UDim2.fromScale(0.2, 0.7)
	actions.BackgroundTransparency = 1
	local actionsSize = Instance.new("UISizeConstraint")
	actionsSize.MinSize = Vector2.new(150, 280)
	actionsSize.MaxSize = Vector2.new(260, 400)
	actionsSize.Parent = actions
	actionsList = Instance.new("UIListLayout")
	actionsList.Padding = UDim.new(0, 8)
	actionsList.VerticalAlignment = Enum.VerticalAlignment.Bottom
	actionsList.SortOrder = Enum.SortOrder.LayoutOrder
	actionsList.Parent = actions
	actions.Parent = gui

	clientsButton = button("Clients", "Clients", actions, -1)
	shopButton = button("Shop", "Shop", actions, 0)
	viewButton = button("View", "View: Rack", actions, 1)
	cableButton = button("CableTier", "Cable: Basic", actions, 2)
	suggestButton = button("Suggest", "Suggest connection", actions, 3)
	for _, b in { clientsButton, shopButton, viewButton, cableButton, suggestButton } do
		b.Size = UDim2.fromScale(1, 0.18)
	end

	-- Wallet, top-right (Cash and reputation; GDD 10.1).
	wallet = Instance.new("TextLabel")
	wallet.Name = "Wallet"
	wallet.AnchorPoint = Vector2.new(1, 0)
	wallet.Position = UDim2.fromScale(0.98, 0.04)
	wallet.Size = UDim2.fromScale(0.24, 0.07)
	wallet.BackgroundColor3 = PANEL
	wallet.BackgroundTransparency = 0.1
	wallet.TextColor3 = CREAM
	wallet.Font = Enum.Font.GothamBold
	wallet.TextScaled = true
	wallet.Text = "Cash 0 · Rep 0"
	corner(wallet, 12)
	local walletSize = Instance.new("UISizeConstraint")
	walletSize.MinSize = Vector2.new(170, 40)
	walletSize.Parent = wallet
	local walletText = Instance.new("UITextSizeConstraint")
	walletText.MaxTextSize = 22
	walletText.Parent = wallet
	wallet.Parent = gui

	-- Banners (active client, tutorial) stack in the free column between the client card (ends at
	-- 0.32) and the wallet (starts at 0.74), so they never overlap on short phone screens.
	column = Instance.new("Frame")
	column.Name = "Banners"
	column.AnchorPoint = Vector2.new(0.5, 0)
	column.Position = UDim2.fromScale(0.53, 0.03)
	column.Size = UDim2.fromScale(0.4, 0.4)
	column.BackgroundTransparency = 1
	local columnList = Instance.new("UIListLayout")
	columnList.Padding = UDim.new(0, 6)
	columnList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	columnList.SortOrder = Enum.SortOrder.LayoutOrder
	columnList.Parent = column
	column.Parent = gui

	gui.Parent = playerGui
end

function HudController.onSuggest(callback: () -> ())
	suggestButton.Activated:Connect(function()
		pop(suggestButton)
		callback()
	end)
end

function HudController.onCableToggle(callback: () -> ())
	cableButton.Activated:Connect(function()
		pop(cableButton)
		callback()
	end)
end

function HudController.onViewToggle(callback: () -> ())
	viewButton.Activated:Connect(function()
		pop(viewButton)
		callback()
	end)
end

function HudController.onClients(callback: () -> ())
	clientsButton.Activated:Connect(function()
		pop(clientsButton)
		callback()
	end)
end

function HudController.setClientsCount(count: number)
	clientsButton.Text = if count > 0 then string.format("Clients (%d)", count) else "Clients"
end

function HudController.onShop(callback: () -> ())
	shopButton.Activated:Connect(function()
		pop(shopButton)
		callback()
	end)
end

function HudController.setWallet(cash: number, reputation: number)
	wallet.Text = string.format("Cash %d · Rep %d", cash, reputation)
	pop(wallet)
end

-- Parent for banners; each child is one full-width row, ordered by LayoutOrder.
function HudController.banners(): Frame
	return column
end

-- On a phone the thumbstick and the jump button cover the HUD. The rack view needs no walking, so
-- they are hidden there; in the free view the wiring buttons under the jump button go instead.
function HudController.setRackControls(rack: boolean)
	GuiService.TouchControlsEnabled = not rack
	local free = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not rack
	cableButton.Visible = not free
	suggestButton.Visible = not free
	actionsList.VerticalAlignment = if free then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom
end

-- Shared look for panels built by other controllers (shop, placement).
function HudController.gui(): ScreenGui
	return gui
end

function HudController.style(): any
	return { panel = PANEL, cream = CREAM, good = GOOD, bad = BAD, mid = MID, corner = corner, pop = pop }
end

function HudController.setView(label: string)
	viewButton.Text = "View: " .. label
end

function HudController.setCableTier(label: string)
	cableButton.Text = "Cable: " .. label
end

function HudController.showMessage(text: string, kind: MessageKind)
	messageToken += 1
	local token = messageToken
	message.Text = text
	message.BackgroundColor3 = if kind == "error"
		then Color3.fromRGB(0x6B, 0x22, 0x22)
		elseif kind == "warn" then Color3.fromRGB(0x6B, 0x4E, 0x1C)
		elseif kind == "success" then Color3.fromRGB(0x23, 0x5C, 0x2E)
		else PANEL
	message.Visible = true
	pop(message)
	task.delay(4, function()
		if messageToken == token then
			message.Visible = false
		end
	end)
end

export type ItemLine = { text: string, ok: boolean }

function HudController.setState(clientName: string, signalScore: number, lines: { ItemLine })
	title.Text = clientName
	local clamped = math.clamp(signalScore, 0, 100)
	scoreText.Text = string.format("Signal: %d / 100", math.floor(clamped + 0.5))
	local color = if clamped >= 70 then GOOD elseif clamped >= 40 then MID else BAD
	if fillTween then
		fillTween:Cancel()
	end
	local tween = TweenService:Create(
		scoreFill,
		FAST,
		{ Size = UDim2.fromScale(clamped / 100, 1), BackgroundColor3 = color }
	)
	fillTween = tween
	tween:Play()

	for _, child in itemList:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	for index, line in lines do
		local label = textLabel("Item" .. index, itemList, 16)
		label.Size = UDim2.fromScale(1, 0.45)
		label.LayoutOrder = index
		label.Text = (if line.ok then "OK  " else "--  ") .. line.text
		label.TextColor3 = if line.ok then GOOD else CREAM
	end
end

return HudController
