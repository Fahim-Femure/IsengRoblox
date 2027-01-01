--!strict
-- The gear of the newer special bands moves on its pedestal (D75): the lamp of a controller goes round, moths circle a
-- lantern, embers glow, the windows of a keyboard go dark. What a part does is written on it (shared/ui/BandArt,
-- world/Live). Only on this screen, only near the camera, and not for players who want less movement.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BandArt = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ui"):WaitForChild("BandArt") :: ModuleScript
) :: any
local Assemble = require(script.Parent:WaitForChild("Assemble") :: ModuleScript) :: any
local Live = require(script.Parent:WaitForChild("Live") :: ModuleScript) :: any

local NEAR = 90 -- studs from the camera
local LOOK_SECONDS = 0.5

type Piece = { part: BasePart, live: any, rest: CFrame }
type Gear = { pieces: { Piece }, pivot: CFrame, scale: number }

local LiveGear = {}

-- The parts of a model that do something, and where they stand.
function LiveGear.read(model: Model): Gear
	local scale = model:GetAttribute("Scale")
	local gear: Gear =
		{ pieces = {}, pivot = model:GetPivot(), scale = if typeof(scale) == "number" then scale else 1 }
	for _, part in model:GetChildren() do
		local what = part:GetAttribute(BandArt.LIVE)
		if part:IsA("BasePart") and typeof(what) == "string" then
			local live = Live.read(what)
			table.insert(
				gear.pieces,
				{ part = part, live = live, rest = gear.pivot:ToObjectSpace(part.CFrame) }
			)
			Live.start(part, live)
		end
	end
	return gear
end

function LiveGear.update(gear: Gear, now: number)
	for _, piece in gear.pieces do
		local move = Live.move(piece.live, now)
		if move then
			piece.part.CFrame = gear.pivot * (move.Rotation + move.Position * gear.scale) * piece.rest
		end
		if #piece.live.looks > 0 then
			piece.part.LocalTransparencyModifier = Live.clear(piece.live, now)
		end
	end
end

function LiveGear.start()
	if GuiService.ReducedMotionEnabled then
		return
	end
	local models: { [Model]: boolean } = {}
	local seen: { [Model]: Gear } = {}
	local function look(inst: Instance)
		if inst:IsA("Model") and inst:GetAttribute(BandArt.LIVE) == true then
			models[inst] = true
		end
	end
	local plots = Workspace:WaitForChild("Plots")
	plots.DescendantAdded:Connect(look)
	for _, inst in plots:GetDescendants() do
		look(inst)
	end
	local lastLook = 0
	RunService.PreRender:Connect(function()
		local now, camera = os.clock(), Workspace.CurrentCamera
		if now - lastLook > LOOK_SECONDS and camera then
			lastLook = now
			for model in models do
				if not model:IsDescendantOf(plots) then
					models[model], seen[model] = nil, nil
				elseif (model:GetPivot().Position - camera.CFrame.Position).Magnitude > NEAR then
					seen[model] = nil
				elseif not seen[model] and model.Parent and not Assemble.isBusy(model.Parent) then
					seen[model] = LiveGear.read(model)
				end
			end
		end
		for model, gear in seen do
			-- While it is put together its parts are on their way (world/Assemble).
			if model.Parent and not Assemble.isBusy(model.Parent) then
				LiveGear.update(gear, now)
			end
		end
	end)
end

return LiveGear
