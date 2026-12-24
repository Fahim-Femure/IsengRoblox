--!strict
-- The reception desk (M2 K7): a prompt for the owner opens the list of people to hire, and to send on a
-- break. Display only: the server decides (RequestHire, RequestDuty).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local studioList = require(Shared:WaitForChild("config"):WaitForChild("studios") :: ModuleScript) :: any
local staffList = require(Shared:WaitForChild("config"):WaitForChild("staff") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local HudView = require(ui:WaitForChild("HudView") :: ModuleScript) :: any
local OwnPlot =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("OwnPlot") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local DESK = "Reception" -- the part PlotBuilder makes
local REACH = 12

local StaffController = {}

local isOpen = false

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

-- What the server says about somebody: { id, price, hired, on }.
function StaffController.find(staffId: string): any?
	local state = StateController.get()
	for _, person in if state then state.staff else {} do
		if person.id == staffId then
			return person
		end
	end
	return nil
end

local function isOnDuty(staffId: string): boolean
	local person = StaffController.find(staffId)
	return person ~= nil and person.on
end
StaffController.isOnDuty = isOnDuty

local function studioName(stage: number): string
	for _, studio in studioList do
		if studio.stage == stage then
			return studio.displayName
		end
	end
	return "next studio"
end

local function render()
	local state = StateController.get()
	if not state then
		return
	end
	local rows = {}
	for _, person in staffList do
		local known = StaffController.find(person.id)
		if known then
			local row: any = {
				text = person.npc.name .. " · " .. person.title .. (if known.level > 1
					then " " .. known.level
					else ""),
				model = UiModels.staff(person.id),
				enabled = true,
			}
			if known.hired then
				row.sub = person.job .. (if known.on then "" else "\nPaused.")
				row.button = if known.on then "Pause" else "Resume"
				row.onClick = function()
					remote("RequestDuty"):FireServer(person.id, not known.on)
				end
			else
				local short = known.price - state.cash
				row.sub = person.job
					.. (if short > 0 then "\nYou need " .. HudView.withCommas(short) .. " more Cash." else "")
				row.button = "Hire " .. HudView.withCommas(known.price)
				row.enabled = short <= 0
				row.onClick = function()
					remote("RequestHire"):FireServer(person.id)
				end
			end
			table.insert(rows, row)
			if known.hired and known.nextPrice then
				local bigEnough = state.stage >= known.nextStage
				local short = known.nextPrice - state.cash
				table.insert(rows, {
					text = string.format("Train %s to level %d", person.npc.name, known.level + 1),
					sub = string.format(
						"%s, now %s.%s",
						person.says[known.level + 1],
						person.says[known.level],
						if not bigEnough
							then "\nOpens with the " .. studioName(known.nextStage) .. "."
							elseif short > 0 then "\nYou need " .. HudView.withCommas(short) .. " more Cash."
							else ""
					),
					model = UiModels.staff(person.id),
					button = "Train " .. HudView.withCommas(known.nextPrice),
					enabled = bigEnough and short <= 0,
					onClick = function()
						remote("RequestTrain"):FireServer(person.id)
					end,
				})
			end
		end
	end
	isOpen = true
	Panel.open("Your staff", rows, function()
		isOpen = false
	end)
end

local function dress(desk: BasePart)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Reception"
	prompt.ActionText = "Staff"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = REACH
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(render)
	prompt.Parent = desk
end

function StaffController.start()
	StateController.onChanged(function()
		if isOpen and Panel.isOpen("Your staff") then
			render()
		else
			isOpen = false
		end
	end)
	OwnPlot.watch(DESK, dress)
end

return StaffController
