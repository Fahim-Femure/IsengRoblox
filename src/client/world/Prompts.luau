--!strict
-- "Press E" in the look of the game (D53). Roblox still decides when a prompt is near enough and listens to the
-- key; this only draws it. Everything a player can use in the world gets its prompt from `new`.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ui = script.Parent.Parent:WaitForChild("ui")
local Icons = require(ui:WaitForChild("Icons") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any

local color, px = Theme.color, Theme.px
local H, CAP = 54, 36 -- design pixels: the plate, and the key on it
local IN = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local GOLD = Color3.fromHex("#FFD27A")

export type Options = {
	object: string,
	action: string,
	reach: number, -- studs
	offset: Vector2?, -- pixels on the screen, up is positive
}

local Prompts = {}

-- A prompt on `parent`. Without a line of sight, so that no gear can hide it.
function Prompts.new(parent: Instance, options: Options, used: () -> ()): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ObjectText = options.object
	prompt.ActionText = options.action
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = options.reach
	prompt.RequiresLineOfSight = false
	prompt.UIOffset = options.offset or Vector2.zero
	prompt.Triggered:Connect(used)
	prompt.Parent = parent
	return prompt
end

local function keyName(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): string
	local code = if input == Enum.ProximityPromptInputType.Gamepad
		then prompt.GamepadKeyCode
		else prompt.KeyboardKeyCode
	local name = UserInputService:GetStringForKeyCode(code)
	return if name ~= "" then string.gsub(name, "^Button", "") else code.Name
end

-- Draws one prompt. Returns what takes it away again.
function Prompts.draw(
	prompt: ProximityPrompt,
	input: Enum.ProximityPromptInputType,
	parent: Instance
): () -> ()
	local gui = Instance.new("BillboardGui")
	gui.Name = "Prompt"
	gui.AlwaysOnTop = true
	gui.Active = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Adornee = prompt.Parent :: any

	local plate = Instance.new("TextButton")
	plate.Name = "Plate"
	plate.Text = ""
	plate.AutoButtonColor = false
	plate.BorderSizePixel = 0
	plate.BackgroundColor3 = color.panel
	plate.BackgroundTransparency = 0.04
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.Position = UDim2.fromScale(0.5, 0.5)
	plate.Size = UDim2.new(1, -8, 1, -8)
	Theme.corner(plate, 14)
	Theme.stroke(plate, color.line)
	plate.Parent = gui
	local grow = Instance.new("UIScale")
	grow.Scale = 0.7
	grow.Parent = plate

	-- The key looks like one; on a touch screen it is the pick of the wallet instead.
	local inset = (H - 8 - CAP) / 2
	if input == Enum.ProximityPromptInputType.Touch then
		local round = Theme.box(plate, "Key", inset, inset, CAP, CAP, color.accent, CAP / 2)
		Icons.draw(round, "pick", 9, 9, CAP - 18, color.ink, color.accent)
	else
		local lip = Theme.box(plate, "Key", inset, inset, CAP, CAP, color.accentShade, 9)
		local face = Theme.box(lip, "Face", 0, 0, CAP, CAP - 3, color.accent, 9)
		local letter = Theme.text(face, keyName(prompt, input), "number", color.ink)
		letter.TextXAlignment = Enum.TextXAlignment.Center
		Theme.fit(letter, "number", CAP - 6)
	end
	local x = inset + CAP + 10
	local object = Theme.textAt(plate, "", "small", color.textMuted, x, 4, 10, 17)
	local action = Theme.textAt(plate, "", "item", color.text, x, 19, 10, 22)
	local bar = Theme.box(plate, "Hold", x, H - 14, 0, 4, GOLD, 2)
	bar.Visible = false

	local textW = 0
	local function write()
		object.Text, action.Text = Theme.say(prompt.ObjectText), Theme.say(prompt.ActionText)
		textW = math.max(Theme.textWidth(object.Text, "small"), Theme.textWidth(action.Text, "item"))
		-- One line alone stands in the middle.
		local alone = object.Text == ""
		action.Position = UDim2.fromOffset(px(x), px(if alone then 12 else 19))
		object.Size = UDim2.fromOffset(textW, px(17))
		action.Size = UDim2.fromOffset(textW, px(22))
		local w, h = px(x + 14 + 8) + textW, px(H)
		gui.Size = UDim2.fromOffset(w, h)
		gui.SizeOffset = Vector2.new(prompt.UIOffset.X / w, prompt.UIOffset.Y / h)
	end
	write()

	local connections = {
		prompt:GetPropertyChangedSignal("ObjectText"):Connect(write),
		prompt:GetPropertyChangedSignal("ActionText"):Connect(write),
		prompt.Triggered:Connect(function()
			bar.Visible = false
			Theme.pop(plate)
		end),
		prompt.PromptButtonHoldBegan:Connect(function()
			bar.Visible = true
			bar.Size = UDim2.fromOffset(0, px(4))
			local fill = TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear)
			TweenService:Create(bar, fill, { Size = UDim2.fromOffset(textW, px(4)) }):Play()
		end),
		prompt.PromptButtonHoldEnded:Connect(function()
			bar.Visible = false
			bar.Size = UDim2.fromOffset(0, px(4))
		end),
	}
	-- A finger or the mouse on the plate is as good as the key.
	local held = false
	table.insert(
		connections,
		plate.InputBegan:Connect(function(object_)
			local kind = object_.UserInputType
			if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
				if object_.UserInputState ~= Enum.UserInputState.Change then
					held = true
					prompt:InputHoldBegin()
				end
			end
		end)
	)
	table.insert(
		connections,
		plate.InputEnded:Connect(function(object_)
			local kind = object_.UserInputType
			if held and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1) then
				held = false
				prompt:InputHoldEnd()
			end
		end)
	)
	gui.Parent = parent
	TweenService:Create(grow, IN, { Scale = 1 }):Play()

	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
		if held then
			prompt:InputHoldEnd()
		end
		gui:Destroy()
	end
end

-- Once, by PromptController.
function Prompts.start()
	local holder = Instance.new("ScreenGui")
	holder.Name = "Prompts"
	holder.ResetOnSpawn = false
	holder.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local shown: { [ProximityPrompt]: () -> () } = {}
	local function hide(prompt: ProximityPrompt)
		local remove = shown[prompt]
		shown[prompt] = nil
		if remove then
			remove()
		end
	end
	ProximityPromptService.PromptShown:Connect(function(prompt, input)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			hide(prompt)
			shown[prompt] = Prompts.draw(prompt, input, holder)
		end
	end)
	ProximityPromptService.PromptHidden:Connect(hide)
end

return Prompts
