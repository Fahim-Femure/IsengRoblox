--!strict
-- Takes the roof off a studio on this screen while the player is in it and the camera looks in from above, and off all
-- studios of a player who wants none (`setShown`). For the
-- close-up (WireCamera) the front goes as well, and every wall the camera looks over. From inside, at the height of
-- the player, the ceiling is there. The parts come from lib/Shells: "Roof", "Front", "Walls" and "Inside" are
-- folders of a studio.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Assemble = require(script.Parent:WaitForChild("Assemble") :: ModuleScript) :: any

local BELOW = 0.5 -- studs under the ceiling: a camera below this is in the room
local AT_WALL = 1.6 -- so near a wall a part belongs to it
local LOOK_SECONDS = 0.1 -- how often the studios are looked at
local SETTLED_SECONDS = 1 -- how often one is gone through again that only has its roof off
local FADE = 9 -- how quickly a roof goes and comes
local FRONT_CLEAR = 0.88 -- the front in the close-up: a hint of it stays
-- Bars and boards of a studio that cross the view from above.
local BARS = { StyleSign = true, ControlPost = true }

-- How far each side is gone, 0 to 1. Of `sides`, by "+X", "-X" and "+Z" in the floor's frame (the front is -Z).
type House = {
	roof: number,
	front: number,
	sides: { [string]: number },
	wantRoof: number,
	wantFront: number,
	wantSides: { [string]: number },
	before: { [BasePart]: any },
	near: boolean, -- the player is in it, or looks into it
	sided: boolean, -- a wall is, or was, out of the way
	again: number, -- when its parts are gone through again
}
local SIDES = { "+X", "-X", "+Z" }

local Roofs = {}

local houses: { [Instance]: House } = {}
local closeUp: Instance? = nil
local wanted = true -- the player wants to see roofs
local lastLook = 0

-- Whether the roof is in the way. `at`, `eye`: the player and the camera in the studio's own frame, from the middle
-- of its floor; `size`: of the floor; `ceiling`: how high the room is.
function Roofs.isInTheWay(at: Vector3, eye: Vector3, size: Vector3, ceiling: number): boolean
	local inside = math.abs(at.X) < size.X / 2
		and math.abs(at.Z) < size.Z / 2
		and at.Y > -2
		and at.Y < ceiling
	if not inside then
		return false
	end
	local within = math.abs(eye.X) < size.X / 2 and math.abs(eye.Z) < size.Z / 2 and eye.Y < ceiling - BELOW
	return not within
end

-- Whether `at` is beyond the wall on this side of the room, or at it (`reach` studs into the room).
function Roofs.isAt(side: string, at: Vector3, size: Vector3, reach: number): boolean
	if side == "+Z" then
		return at.Z > size.Z / 2 - reach
	end
	return (if side == "+X" then at.X else -at.X) > size.X / 2 - reach
end

local function show(house: House, part: BasePart, clear: number, isRoof: boolean)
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
		part.CanQuery = before.query and clear < 0.5 -- what is seen through is reached through: gear, sockets
		-- The roof keeps its shadow, or the sun would come on over a player who walks in, and it carries who stands on it.
		if not isRoof then
			part.CastShadow = before.shadow and clear < 0.5
			part.CanCollide = before.solid and clear < 0.5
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
			show(house, part, house.roof, true)
		end
	end
	for _, part in if front then front:GetChildren() else {} do
		if part:IsA("BasePart") then
			show(house, part, house.front, false)
		end
	end
	for _, part in studio:GetChildren() do
		if part:IsA("BasePart") and (BARS :: any)[part.Name] then
			show(house, part, house.front, false)
		end
	end
	local sided = false
	for _, side in SIDES do
		sided = sided or house.sides[side] > 0
	end
	local floor = studio:FindFirstChild("StudioFloor") :: BasePart?
	if not floor or not (sided or house.sided) then
		return
	end
	house.sided = sided
	for _, name in { "Walls", "Inside" } do
		local folder = studio:FindFirstChild(name)
		for _, part in if folder then folder:GetChildren() else {} do
			if part:IsA("BasePart") then
				local at = floor.CFrame:PointToObjectSpace(part.Position)
				local clear = 0
				for _, side in SIDES do
					if house.sides[side] > clear and Roofs.isAt(side, at, floor.Size, AT_WALL) then
						clear = house.sides[side]
					end
				end
				if clear > 0 or house.before[part] then
					show(house, part, clear, false)
				end
			end
		end
	end
end

-- The studio (its folder) that is seen in the close-up, nil for none.
function Roofs.lookInto(studio: Instance?)
	closeUp = studio
	lastLook = 0
end

-- Whether the player's own studios show their roofs while nothing else takes them off.
function Roofs.setShown(on: boolean)
	wanted = on
	lastLook = 0
end

-- Whether the roof of this studio is out of the way, or about to be.
function Roofs.isOpen(studio: Instance): boolean
	local house = houses[studio]
	return house ~= nil and house.wantRoof > 0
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
		local bare = not wanted and plot.Name == tostring(Players.LocalPlayer.UserId)
		for _, studio in if studios then studios:GetChildren() else {} do
			local floor = studio:FindFirstChild("StudioFloor")
			if not (floor and floor:IsA("BasePart")) then
				continue
			end
			local open = studio == closeUp
			local off = open
			local eye = floor.CFrame:PointToObjectSpace(camera.CFrame.Position)
			if not open and root and root:IsA("BasePart") then
				local ceiling = floor:GetAttribute("Ceiling")
				off = Roofs.isInTheWay(
					floor.CFrame:PointToObjectSpace(root.Position),
					eye,
					floor.Size,
					if type(ceiling) == "number" then ceiling else 10
				)
			end
			local near = off
			off = off or bare
			local house = houses[studio]
			if off and not house then
				house = {
					roof = 0,
					front = 0,
					sides = { ["+X"] = 0, ["-X"] = 0, ["+Z"] = 0 },
					wantRoof = 0,
					wantFront = 0,
					wantSides = {},
					before = {},
					near = false,
					sided = false,
					again = 0,
				}
				houses[studio] = house
			end
			if house then
				house.near = near
				house.wantRoof = if off then 1 else 0
				house.wantFront = if open then FRONT_CLEAR else 0
				for _, side in SIDES do
					local over = open and Roofs.isAt(side, eye, floor.Size, 0)
					house.wantSides[side] = if over then FRONT_CLEAR else 0
				end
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
			local moved, gone = roof ~= house.roof or front ~= house.front, roof == 0 and front == 0
			for _, side in SIDES do
				local clear = towards(house.sides[side], house.wantSides[side] or 0)
				moved = moved or clear ~= house.sides[side]
				gone = gone and clear == 0
				house.sides[side] = clear
			end
			-- Now and then also when nothing changes: parts may have streamed in.
			if moved or (again and (house.near or now >= house.again)) then
				house.roof, house.front = roof, front
				house.again = now + SETTLED_SECONDS
				apply(studio, house)
			end
			if gone then
				houses[studio] = nil
			end
		end
	end
end

function Roofs.start()
	RunService.PreRender:Connect(step)
end

return Roofs
