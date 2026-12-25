--!strict
-- The cases in the Encore Hall (D57): on every podium the case it is for turns slowly, and "press E" looks into it. Only
-- on this screen, only near the camera. The server marks a podium ("CasePodium", lib/EncoreHall) with the attribute
-- `Case`.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("cases"):WaitForChild("Art") :: ModuleScript) :: any
local Cases = require(Shared:WaitForChild("cases"):WaitForChild("Cases") :: ModuleScript) :: any
local Prompts = require(script.Parent:WaitForChild("Prompts") :: ModuleScript) :: any

local NEAR = 140 -- studs from the camera; further away nothing is drawn
local LOOK_SECONDS = 0.5
local REACH = 8 -- studs from which a case can be used
local WIDE = 4.6 -- studs a case is wide at most
local HOVER, BOB = 0.5, 0.14 -- studs over the podium, and how much it goes up and down
local TURN = 0.55 -- radians per second

type Drawn = {
	parts: { BasePart },
	rest: { CFrame },
	goals: { CFrame },
	folder: Folder,
	at: Vector3,
	index: number,
}

local CaseHall = {}

-- The case over a podium whose middle at the top is `at`.
function CaseHall.draw(artName: string, at: Vector3, index: number, parent: Instance): Drawn
	local shapes = Art.shapes("case_" .. artName, "closed")
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, s in shapes do
		local half = Vector3.one * (math.min(s.size.X, s.size.Y, s.size.Z) / 2)
		low, high = low:Min(s.cf.Position - half), high:Max(s.cf.Position + half)
	end
	local size = high - low
	local scale = WIDE / math.max(size.X, size.Z, size.Y)
	local middle = CFrame.new(-(low.X + high.X) / 2, -low.Y, -(low.Z + high.Z) / 2)
	local folder = Instance.new("Folder")
	folder.Name = "Case"
	local drawn: Drawn = { parts = {}, rest = {}, goals = {}, folder = folder, at = at, index = index }
	for _, s in shapes do
		local part = Art.part(s, CFrame.new(at) * CFrame.new(middle.Position * scale), scale, folder)
		table.insert(drawn.parts, part)
		table.insert(drawn.rest, CFrame.new(-at) * part.CFrame)
		table.insert(drawn.goals, part.CFrame)
	end
	folder.Parent = parent
	return drawn
end

function CaseHall.update(drawn: Drawn, t: number)
	local up = HOVER + BOB * math.sin(t * 1.6 + drawn.index)
	local base = CFrame.new(drawn.at + Vector3.new(0, up, 0))
		* CFrame.Angles(0, t * TURN + drawn.index * math.pi / 3, 0)
	for i, rest in drawn.rest do
		drawn.goals[i] = base * rest
	end
	Workspace:BulkMoveTo(drawn.parts, drawn.goals, Enum.BulkMoveMode.FireCFrameChanged)
end

-- `used`: the player wants to look into this case.
function CaseHall.start(used: (caseId: string) -> ())
	local town = Workspace:WaitForChild("Town")
	local hall = town:WaitForChild("EncoreHall")
	local podiums: { [BasePart]: any } = {}
	local shown: { [BasePart]: Drawn } = {}
	local function look(inst: Instance)
		local caseId = inst:GetAttribute("Case")
		if inst.Name == "CasePodium" and inst:IsA("BasePart") and typeof(caseId) == "string" then
			local case = Cases.get(caseId)
			if case and not podiums[inst] then
				podiums[inst] = case
				Prompts.new(inst, { object = case.name, action = "Look inside", reach = REACH }, function()
					used(case.id)
				end)
			end
		end
	end
	hall.ChildAdded:Connect(look)
	for _, inst in hall:GetChildren() do
		look(inst)
	end
	local lastLook, still = 0, false
	RunService.PreRender:Connect(function()
		local now, camera = os.clock(), Workspace.CurrentCamera
		if now - lastLook > LOOK_SECONDS and camera then
			lastLook = now
			still = GuiService.ReducedMotionEnabled
			local index = 0
			for podium, case in podiums do
				index += 1
				local here = podium:IsDescendantOf(Workspace)
				local near = here and (podium.Position - camera.CFrame.Position).Magnitude < NEAR
				if not near and shown[podium] then
					shown[podium].folder:Destroy()
					shown[podium] = nil
				elseif near and not shown[podium] then
					-- A drum lies on its side: its height is its X.
					local top = podium.Position + Vector3.new(0, podium.Size.X / 2, 0)
					shown[podium] = CaseHall.draw(case.art, top, index, Workspace)
					CaseHall.update(shown[podium], 0)
				end
				if not here then
					podiums[podium] = nil
				end
			end
		end
		if not still then
			for _, drawn in shown do
				CaseHall.update(drawn, now)
			end
		end
	end)
end

return CaseHall
