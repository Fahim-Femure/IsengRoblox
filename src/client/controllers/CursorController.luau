--!strict
-- The mouse in first person (D35). Zoomed all the way in, Roblox locks the mouse to the middle of the
-- screen, so nothing on the HUD can be clicked. Alt frees it and Alt locks it again. It is also free
-- while a panel, the plot picker or the wiring close-up is open. A dot marks the middle meanwhile.
--
-- A visible GuiButton with Modal = true is Roblox's own switch for this: the mouse is not locked while
-- one is shown, and the view stays still. (Setting MouseBehavior does not last: the camera script locks
-- it again every frame.)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ui = script.Parent.Parent:WaitForChild("ui")
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any

local FIRST_PERSON = 0.9 -- studs between the camera and what it follows; Roblox uses 0.5 there

-- Meta (Windows, Command) too: with swapped keys, as on Mac layouts or with a key remapper, the key
-- labelled Alt arrives as Meta.
local SWITCH_KEYS = {
	[Enum.KeyCode.LeftAlt] = true,
	[Enum.KeyCode.RightAlt] = true,
	[Enum.KeyCode.LeftMeta] = true,
	[Enum.KeyCode.RightMeta] = true,
}

local CursorController = {}

local freed = false

local function inFirstPerson(): boolean
	local camera = Workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom then
		return false
	end
	return (camera.CFrame.Position - camera.Focus.Position).Magnitude < FIRST_PERSON
end

function CursorController.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CursorMode"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20

	local modal = Instance.new("TextButton")
	modal.Name = "FreeMouse"
	modal:SetAttribute("Quiet", true)
	modal.Modal = true
	modal.Text = ""
	modal.BackgroundTransparency = 1
	modal.Size = UDim2.fromOffset(1, 1)
	modal.Visible = false
	modal.Parent = gui

	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(6, 6)
	dot.BackgroundColor3 = Theme.color.text
	dot.Visible = false
	Theme.corner(dot, 3)
	Theme.stroke(dot, Theme.color.ink)
	dot.Parent = gui

	local hint = Theme.text(gui, "", "small", Theme.color.text)
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.Position = UDim2.new(0.5, 0, 0.5, 14)
	hint.Size = UDim2.fromOffset(220, 20)
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.TextStrokeTransparency = 0.5
	hint.Visible = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	UserInputService.InputBegan:Connect(function(input)
		if SWITCH_KEYS[input.KeyCode] then
			freed = not freed and inFirstPerson()
		end
	end)
	RunService.RenderStepped:Connect(function()
		local close = inFirstPerson()
		if not close then
			freed = false
		end
		local open = HudController.needsCursor()
		modal.Visible = open or freed
		dot.Visible = close and not modal.Visible
		hint.Visible = close and not open and UserInputService.KeyboardEnabled
		hint.Text = Theme.say(if freed then "Alt: look around again" else "Alt: use the cursor")
	end)
end

return CursorController
