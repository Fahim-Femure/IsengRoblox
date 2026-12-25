--!strict
-- What the player's studios are known for (M2 K6): a prompt at the sign over each door opens the list of
-- styles. Display only: the server decides (RequestStyle).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local Studios = require(Shared:WaitForChild("studio"):WaitForChild("Studios") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local archetypes = require(config:WaitForChild("archetypes") :: ModuleScript) :: any
local styles = require(config:WaitForChild("styles") :: ModuleScript) :: any

local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local HudView =
	require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("HudView") :: ModuleScript) :: any
local OwnPlot =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("OwnPlot") :: ModuleScript) :: any
local Prompts =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("Prompts") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local REACH = 14 -- the sign hangs high over the door
local NEWS_DELAY = 5 -- after the message about the new room
local NEWS_SECONDS = 9

local StyleController = {}

local shown: string? = nil -- the studio the open list is about
local wereOpen: boolean? = nil

local function titleOf(studioId: string): string
	local def = Studios.def(studioId)
	return if def then "Style: " .. def.displayName else "Style"
end

-- A picture for a style: whoever speaks for the best paying client who likes it.
local function faceOf(style: any): string?
	local best = nil
	for _, archetype in archetypes do
		if table.find(style.likes, archetype.id) and (best == nil or archetype.basePay > best.basePay) then
			best = archetype
		end
	end
	return if best then UiModels.speaker(best.id) else nil
end

local function render(studioId: string)
	local state, now = StateController.get(), StateController.styleOf(studioId)
	if not (state and now) then
		return
	end
	local rows = {}
	for _, style in styles.list do
		local current = now.style == style.id
		local affordable = state.cash >= now.cost
		table.insert(rows, {
			text = style.displayName,
			gain = string.format("+%d%% Cash", math.round((style.pay - 1) * 100)),
			sub = table.concat(style.text, "\n"),
			model = faceOf(style),
			button = if current
				then "Yours"
				elseif now.cost > 0 then "Switch " .. HudView.short(now.cost)
				else "Choose",
			enabled = not current and affordable,
			onClick = function()
				local remote =
					ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestStyle") :: RemoteEvent
				remote:FireServer(studioId, style.id)
				Panel.close()
				shown = nil
			end,
		})
	end
	shown = studioId
	Panel.open(titleOf(studioId), rows, function()
		shown = nil
	end)
end

local function dress(sign: BasePart)
	local studioId = sign:GetAttribute("StudioId")
	if typeof(studioId) ~= "string" then
		return
	end
	Prompts.new(sign, {
		object = "Studio style",
		action = if sign:GetAttribute("Style") == "none" then "Pick" else "Change",
		reach = REACH,
		offset = Vector2.new(0, -70), -- below the sign, not over it
	}, function()
		render(studioId)
	end)
end

function StyleController.start()
	StateController.onChanged(function(state)
		local studioId = shown
		if studioId and Panel.isOpen(titleOf(studioId)) then
			render(studioId)
		else
			shown = nil
		end
		local open = next(state.styles) ~= nil
		if open and wereOpen == false then
			task.delay(NEWS_DELAY, function()
				HudController.showMessage(
					"New: give each studio a style. Look at the sign over its door.",
					"success",
					NEWS_SECONDS
				)
			end)
		end
		wereOpen = open
	end)
	OwnPlot.watch("StyleSign", dress)
end

return StyleController
