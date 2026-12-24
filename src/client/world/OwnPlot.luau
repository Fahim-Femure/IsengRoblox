--!strict
-- Finds things on the player's own plot as they stream in or are built again.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local OwnPlot = {}

-- Calls `found` for every part with this name, now and later.
function OwnPlot.watch(name: string, found: (part: BasePart) -> ())
	local function look(inst: Instance)
		if inst.Name == name and inst:IsA("BasePart") then
			found(inst)
		end
	end
	local function adopt(plot: Instance)
		if plot.Name == tostring(Players.LocalPlayer.UserId) then
			plot.DescendantAdded:Connect(look)
			for _, inst in plot:GetDescendants() do
				look(inst)
			end
		end
	end
	local plots = Workspace:WaitForChild("Plots")
	plots.ChildAdded:Connect(adopt)
	for _, plot in plots:GetChildren() do
		adopt(plot)
	end
end

return OwnPlot
