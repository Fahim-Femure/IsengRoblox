--!strict
-- The lamps in the studios (lib/Shells). Light from a lamp goes through walls: with all of them on, the houses and the
-- lawns around them were white. So they are off, and only those of the studio the player is in, or looks into in the
-- close-up, come on. On this screen only. They come so slowly that it does not look as if the screen itself got brighter.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Roofs = require(script.Parent:WaitForChild("Roofs") :: ModuleScript) :: any

local LOOK_SECONDS = 0.15 -- how often the player's place is looked at
local FADE = 1.5 -- how quickly the light comes and goes: half of it in half a second, all of it in two
local OPEN = 0.5 -- of the light while the roof is out of the way (world/Roofs), when the sun may shine in as well
local DOORSTEP = 3 -- studs in front of a studio where its light comes on already

local RoomLight = {}

type Lamp = { full: number, share: number }
local lamps: { [Light]: Lamp } = {} -- those that are on, or going out
local lit: Instance? = nil
local goal = 1 -- share of the light in `lit`
local closeUp: Instance? = nil
local lastLook = 0

-- Whether somebody at `at`, seen from the middle of the floor, is in a studio with a floor of this size.
function RoomLight.isIn(at: Vector3, size: Vector3, ceiling: number): boolean
	return math.abs(at.X) < size.X / 2 + 1
		and math.abs(at.Z) < size.Z / 2 + DOORSTEP
		and at.Y > -3
		and at.Y < ceiling
end

-- Lights the studio (its folder), and lets the others go out. Also finds lamps that have streamed in since.
-- `open`: its roof is out of the way.
function RoomLight.light(studio: Instance?, open: boolean?)
	lit = studio
	goal = if open then OPEN else 1
	local roof = studio and studio:FindFirstChild("Roof")
	for _, inst in if roof then roof:GetDescendants() else {} do
		if inst:IsA("PointLight") and not lamps[inst] then
			lamps[inst] = { full = inst.Brightness, share = 0 }
			inst.Brightness = 0
			inst.Enabled = true
		end
	end
end

function RoomLight.step(dt: number)
	local change = 1 - math.exp(-FADE * dt)
	for light, lamp in lamps do
		if not light.Parent then
			lamps[light] = nil
			continue
		end
		local want = if lit and light:IsDescendantOf(lit) then goal else 0
		if lamp.share ~= want then
			local share = lamp.share + (want - lamp.share) * change
			lamp.share = if math.abs(want - share) < 0.02 then want else share
			light.Brightness = lamp.full * lamp.share
		end
		if want == 0 and lamp.share == 0 then
			light.Enabled = false
			light.Brightness = lamp.full -- as it was, for the next time
			lamps[light] = nil
		end
	end
end

-- The studio seen in the close-up, nil for none (WiringController).
function RoomLight.lookInto(studio: Instance?)
	closeUp = studio
	lastLook = 0
end

local function around(): Instance?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local plots = Workspace:FindFirstChild("Plots")
	if not (plots and root and root:IsA("BasePart")) then
		return nil
	end
	for _, plot in plots:GetChildren() do
		local studios = plot:FindFirstChild("Studios")
		for _, studio in if studios then studios:GetChildren() else {} do
			local floor = studio:FindFirstChild("StudioFloor")
			if floor and floor:IsA("BasePart") then
				local ceiling = floor:GetAttribute("Ceiling")
				local at = floor.CFrame:PointToObjectSpace(root.Position)
				if RoomLight.isIn(at, floor.Size, if type(ceiling) == "number" then ceiling else 15) then
					return studio
				end
			end
		end
	end
	return nil
end

function RoomLight.start()
	RunService.Heartbeat:Connect(function(dt: number)
		local now = os.clock()
		if now - lastLook > LOOK_SECONDS then
			lastLook = now
			local studio = closeUp or around()
			RoomLight.light(studio, studio ~= nil and Roofs.isOpen(studio))
		end
		RoomLight.step(dt)
	end)
end

return RoomLight
