--!strict
-- The language of the game (D74): Indonesian for an account that is set to it, English for everybody else, until the
-- player taps the key on the HUD. Texts on the screen are translated where they are drawn (ui/Theme); the words in the
-- world are written by the server in English and translated here, on this player's screen only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Lang = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("lang"):WaitForChild("Lang") :: ModuleScript
) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any

local LanguageController = {}

-- What the server wrote on a label, and what stands on it now.
type Sign = { english: string, shown: string }
local signs: { [TextLabel]: Sign } = {}

local function write(label: TextLabel)
	local sign = signs[label]
	if sign then
		sign.shown = Lang.text(sign.english)
		if label.Text ~= sign.shown then
			label.Text = sign.shown
		end
	end
end

local function add(inst: Instance)
	if not inst:IsA("TextLabel") or signs[inst] then
		return
	end
	local label = inst :: TextLabel
	signs[label] = { english = Lang.english(label.Text), shown = label.Text }
	write(label)
	label:GetPropertyChangedSignal("Text"):Connect(function()
		local sign = signs[label]
		if sign and label.Text ~= sign.shown then
			sign.english = Lang.english(label.Text)
			write(label)
		end
	end)
end

function LanguageController.init()
	Lang.set(Lang.ofLocale(Players.LocalPlayer.LocaleId))
end

function LanguageController.start()
	Workspace.DescendantAdded:Connect(add)
	Workspace.DescendantRemoving:Connect(function(inst)
		-- Streamed out or moved: the English words go back on, for when it comes again.
		local sign = signs[inst :: any]
		if sign then
			signs[inst :: any] = nil
			(inst :: TextLabel).Text = sign.english
		end
	end)
	for _, inst in Workspace:GetDescendants() do
		add(inst)
	end
	Lang.onChanged(function()
		for label in signs do
			write(label)
		end
	end)
	HudController.onLanguage(function()
		Lang.set(if Lang.get() == "id" then "en" else "id")
	end)
end

return LanguageController
