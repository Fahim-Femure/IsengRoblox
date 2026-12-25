--!strict
-- Takes the roof off a studio on this screen while the player is in it and the camera looks in from above, and the
-- front as well for the close-up (WireCamera). From inside, at the height of the player, the ceiling is there.
-- The parts come from lib/Shells: "Roof" and "Front" are folders of a studio.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Assemble = require(script.Parent:WaitForChild("Assemble") :: ModuleScript) :: any

local CEILING = 9.6 -- studs over the floor: a camera below this is in the room
local LOOK_SECONDS = 0.1 -- how often the studios are looked at
local FADE = 9 -- how quickly a roof goes and comes
local FRONT_CLEAR = 0.88 -- the front in the close-up: a hint of it stays
-- Bars and boards of a studio that cross the view from above.
local BARS = { StyleSign = true, ControlPost = true }

type House = { roof: number, front: number, wantRoof: number, wantFront: number, before: { [BasePart]: any } }

local Roofs = {}

local houses: { [Instance]: House } = {}
local closeUp: Instance? = nil
local lastLook = 0

-- Whether the roof is in the way. `at`, `eye`: the player and the camera in the studio's own frame, from the middle
-- of its floor; `size`: of the floor.
function Roofs.isInTheWay(at: Vector3, eye: Vector3, size: Vector3): boolean
	local inside = math.abs(at.X) < size.X / 2 and math.abs(at.Z) < size.Z / 2 and at.Y > -2 and at.Y < 14
	if not inside then
		return false
	end
	local within = math.abs(eye.X) < size.X / 2 and math.abs(eye.Z) < size.Z / 2 and eye.Y < CEILING
	return not within
end

local function show(house: House, part: BasePart, clear: number, touch: boolean)
	local before = house.before[part]
	if clear > 0 and not before then
		before = { shadow = part.CastShadow, solid = part.CanCollide, query = part.CanQuery }
		house.before[part] = before
	end
	part.LocalTransparencyModifier = clear
	for _, gui in part:GetChildren() do
		if gui:IsA("SurfaceGui") then
			gui.Enabled = clear < 0.5
		end
	end
	if before then
		part.CastShadow = before.shadow and clear < 0.5
		if touch then -- what is seen through is reached through: sockets lie behind the front
			part.CanCollide = before.solid and clear < 0.5
			part.CanQuery = before.query and clear < 0.5
		end
		if clear <= 0 then
			house.before[part] = nil
		end
	end
end

local function apply(studio: Instance, house: House)
	local roof, front = studio:FindFirstChild("Roof"), studio:FindFirstChild("Front")
	for _, part in if roof then roof:GetChildren() else {} do
		if part:IsA("BasePart") then
			show(house, part, house.roof, false)
		end
	end
	for _, part in if front then front:GetChildren() else {} do
		if part:IsA("BasePart") then
			show(house, part, house.front, true)
		end
	end
	for _, part in studio:GetChildren() do
		if part:IsA("BasePart") and (BARS :: any)[part.Name] then
			show(house, part, house.front, true)
		end
	end
end

-- The studio (its folder) that is seen in the close-up, nil for none.
function Roofs.lookInto(studio: Instance?)
	closeUp = studio
	lastLook = 0
end

local function look()
	local camera = Workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local plots = Workspace:FindFirstChild("Plots")
	if not (camera and plots) then
		return
	end
	for _, plot in plots:GetChildren() do
		local studios = plot:FindFirstChild("Studios")
		for _, studio in if studios then studios:GetChildren() else {} do
			local floor = studio:FindFirstChild("StudioFloor")
			local open = studio == closeUp
			local off = open
			if not open and floor and floor:IsA("BasePart") and root and root:IsA("BasePart") then
				off = Roofs.isInTheWay(
					floor.CFrame:PointToObjectSpace(root.Position),
					floor.CFrame:PointToObjectSpace(camera.CFrame.Position),
					floor.Size
				)
			end
			local house = houses[studio]
			if off and not house then
				house = { roof = 0, front = 0, wantRoof = 0, wantFront = 0, before = {} }
				houses[studio] = house
			end
			if house then
				house.wantRoof = if off then 1 else 0
				house.wantFront = if open then FRONT_CLEAR else 0
			end
		end
	end
end

local function step(dt: number)
	local now = os.clock()
	local again = now - lastLook > LOOK_SECONDS
	if again then
		lastLook = now
		look()
	end
	for studio, house in houses do
		if not studio.Parent then
			houses[studio] = nil
		elseif not Assemble.isBusy(studio) then
			local share = 1 - math.exp(-FADE * dt)
			local function towards(from: number, to: number): number
				return if math.abs(to - from) < 0.02 then to else from + (to - from) * share
			end
			local roof, front = towards(house.roof, house.wantRoof), towards(house.front, house.wantFront)
			-- Now and then also when nothing changes: parts may have streamed in.
			if roof ~= house.roof or front ~= house.front or again then
				house.roof, house.front = roof, front
				apply(studio, house)
			end
			if roof == 0 and front == 0 then
				houses[studio] = nil
			end
		end
	end
end

function Roofs.start()
	RunService.PreRender:Connect(step)
end

return Roofs
