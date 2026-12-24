--!strict
-- The reception desk (M2 K7): a prompt for the owner opens the list of people to hire, and to send on a
-- break. Display only: the server decides (RequestHire, RequestDuty).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local staffList = require(Shared:WaitForChild("config"):WaitForChild("staff") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local HudView = require(ui:WaitForChild("HudView") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local DESK = "Reception" -- the part PlotBuilder makes
local REACH = 12

local StaffController = {}

local player = Players.LocalPlayer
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
				text = person.npc.name .. " · " .. person.title,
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
	local plots = Workspace:WaitForChild("Plots")
	local function look(inst: Instance)
		if inst.Name == DESK and inst:IsA("BasePart") then
			dress(inst)
		end
	end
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

return StaffController
