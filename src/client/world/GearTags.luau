--!strict
-- The names over the gear in the studios (lib/Gear). Walls hide them, and they show only close by; in the close-up of a
-- studio, where the camera looks down from far above, those of that studio can be read from there (WiringController).
-- What an instrument brings makes way there: it would cover the sockets.
local GearTags = {}

GearTags.FAR = 140 -- studs from the camera, in the close-up

local shown: Instance? = nil
local near: { [BillboardGui]: number } = {} -- how far they could be seen before
local connection: RBXScriptConnection? = nil

local function open(inst: Instance)
	if inst:IsA("BillboardGui") and not near[inst] then
		near[inst] = inst.MaxDistance
		inst.MaxDistance = GearTags.FAR
		inst.Enabled = inst.Name ~= "Gain"
	end
end

-- `studio`: the folder of the one seen in the close-up, nil for none.
function GearTags.lookInto(studio: Instance?)
	if studio == shown then
		return
	end
	shown = studio
	if connection then
		connection:Disconnect()
		connection = nil
	end
	for gui, distance in near do
		gui.MaxDistance = distance
		gui.Enabled = true
	end
	table.clear(near)
	local items = studio and studio:FindFirstChild("Items")
	if items then
		for _, inst in items:GetDescendants() do
			open(inst)
		end
		connection = items.DescendantAdded:Connect(open)
	end
end

-- The studio that is seen in the close-up.
function GearTags.studio(): Instance?
	return shown
end

return GearTags
