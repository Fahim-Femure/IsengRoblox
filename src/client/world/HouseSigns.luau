--!strict
-- Keeps what is written in the air around the studios readable on this screen. The sign with what a studio earns hangs in
-- its doorway (lib/Shells) and turns to the camera; from the side half of it was inside the wall, so it comes towards the
-- camera, further the further away that is (audit D3). And the name of a device makes way for the name of whoever stands
-- at it (audit D4).
local Workspace = game:GetService("Workspace")

local LOOK_SECONDS = 0.2
local NEAR = 60 -- studs from the camera to a studio whose gear can be read
local BESIDE = 4.5 -- studs across the floor: somebody stands at this device
local STEP, SHARE, SMALL = 2, 0.08, 0.3 -- studs towards the camera: at first, per stud of distance, and at most of it

local HouseSigns = {}

-- How far a sign that is `distance` studs away comes towards the camera.
function HouseSigns.towards(distance: number): number
	return math.min(STEP + SHARE * distance, SMALL * distance)
end

-- Whether one of `people` stands at `at`.
function HouseSigns.isTaken(at: Vector3, people: { Vector3 }): boolean
	for _, who in people do
		local dx, dz = who.X - at.X, who.Z - at.Z
		if dx * dx + dz * dz < BESIDE * BESIDE and math.abs(who.Y - at.Y) < 8 then
			return true
		end
	end
	return false
end

local function peopleNear(eye: Vector3): { Vector3 }
	local list = {}
	local folder = Workspace:FindFirstChild("Npcs")
	for _, figure in if folder then folder:GetChildren() else {} do
		local body = figure:FindFirstChild(figure.Name .. "_UpperTorso")
			or figure:FindFirstChild("UpperTorso")
		if body and body:IsA("BasePart") and (body.Position - eye).Magnitude < NEAR + 20 then
			table.insert(list, body.Position)
		end
	end
	return list
end

local function nameGear(studio: Instance, people: { Vector3 })
	local items = studio:FindFirstChild("Items")
	for _, model in if items then items:GetChildren() else {} do
		local body = model:IsA("Model") and model.PrimaryPart
		if body then
			local free = not HouseSigns.isTaken(body.Position, people)
			for _, tag in body:GetChildren() do
				if tag:IsA("BillboardGui") and tag.Enabled ~= free then
					tag.Enabled = free
				end
			end
		end
	end
end

-- `closeUp`: tells the studio (its folder) that is seen in the close-up; there client/world/GearTags decides.
local function look(closeUp: () -> Instance?)
	local camera, plots = Workspace.CurrentCamera, Workspace:FindFirstChild("Plots")
	if not (camera and plots) then
		return
	end
	local eye = camera.CFrame.Position
	local people = peopleNear(eye)
	for _, plot in plots:GetChildren() do
		local studios = plot:FindFirstChild("Studios")
		for _, studio in if studios then studios:GetChildren() else {} do
			local floor = studio:FindFirstChild("StudioFloor")
			if not (floor and floor:IsA("BasePart")) then
				continue
			end
			local income = floor:FindFirstChild("Income")
			local spot = income and income:IsA("BillboardGui") and income.Adornee
			if spot and spot:IsA("Attachment") then
				local distance = (spot.WorldPosition - eye).Magnitude;
				(income :: BillboardGui).StudsOffset = Vector3.new(0, 0, HouseSigns.towards(distance))
			end
			if studio ~= closeUp() and (floor.Position - eye).Magnitude < NEAR then
				nameGear(studio, people)
			end
		end
	end
end

function HouseSigns.start(closeUp: () -> Instance?)
	while true do
		look(closeUp)
		task.wait(LOOK_SECONDS)
	end
end

return HouseSigns
