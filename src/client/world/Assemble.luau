--!strict
-- Puts together what the server has just built on any plot, and takes down what it has taken away (shared/plot/
-- Assembly has the timing). The server marks new sections with `Born`, its own time, and moves what goes into the
-- folder "Leaving" (lib/PlotBuilder). Only on this screen: the parts are where they belong for the server at once.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Assembly = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("plot"):WaitForChild("Assembly") :: ModuleScript
) :: any
local Modes = require(script.Parent:WaitForChild("Modes") :: ModuleScript) :: any
local Mixer = require(script.Parent:WaitForChild("Mixer") :: ModuleScript) :: any
local Sfx = require(script.Parent:WaitForChild("Sfx") :: ModuleScript) :: any

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local THUD = "rbxasset://sounds/action_jump_land.mp3" -- until there are sounds of our own (config/soundSheet)
local DUST = Color3.fromHex("#D8CDBB")
local PUFFS = 14 -- of dust round a studio

type Piece = { part: BasePart, home: CFrame, step: any, turn: number }
type Job = { kind: string, pieces: { Piece }, began: number, spot: any, landed: boolean }

local Assemble = {}

local jobs: { [Instance]: Job } = {}
local listeners: { () -> () } = {}
local connection: RBXScriptConnection? = nil

-- Calls back when gear has landed: cables were drawn to where it was in the air.
function Assemble.onLanded(callback: () -> ())
	table.insert(listeners, callback)
end

function Assemble.isBusy(root: Instance): boolean
	return jobs[root] ~= nil
end

-- Whether it stands on the plot of this player.
local function isOwn(inst: Instance): boolean
	local at: Instance? = inst
	while at do
		local owner = at:GetAttribute("OwnerUserId")
		if owner ~= nil then
			return owner == Players.LocalPlayer.UserId
		end
		at = at.Parent
	end
	return false
end

-- Dust where something large meets the ground, and the sound of it (sound/Cues). `own`: it is this player's.
local function dust(cf: CFrame, size: Vector3, puffs: number, cue: string, own: boolean)
	local part = Instance.new("Part")
	part.Name = "Dust"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(size.X + 2, 0.4, size.Z + 2)
	part.CFrame = cf
	local cloud = Instance.new("ParticleEmitter")
	cloud.Texture = SMOKE
	cloud.Color = ColorSequence.new(DUST)
	cloud.Lifetime = NumberRange.new(0.7, 1.3)
	cloud.Speed = NumberRange.new(2, 5)
	cloud.SpreadAngle = Vector2.new(70, 70)
	cloud.Rotation = NumberRange.new(0, 360)
	cloud.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(1, 4.5),
	})
	cloud.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	cloud.Rate = 0
	cloud.Parent = part
	part.Parent = Workspace
	cloud:Emit(puffs)
	if Sfx.has(cue) then
		Sfx.play(cue, cf.Position, own)
	else
		local thud = Instance.new("Sound")
		thud.SoundId = THUD
		thud.PlaybackSpeed = 0.55
		thud.Volume = 0.5
		thud.RollOffMaxDistance = 120
		Mixer.route(thud, "Effects")
		thud.Parent = part
		thud:Play()
	end
	Debris:AddItem(part, 2)
end

local function put(piece: Piece, seconds: number): boolean
	local up, clear, there = Assembly.pose(piece.step, piece.turn, seconds)
	piece.part.CFrame = if up == 0 then piece.home else piece.home + Vector3.new(0, up, 0)
	piece.part.LocalTransparencyModifier = clear
	return there
end

local function step(at: number?)
	local now = at or os.clock()
	local landed = false
	for root, job in jobs do
		local seconds = now - job.began
		local moved = job.kind == "item" and root:GetAttribute("Spot") ~= job.spot
		local open = false
		-- What the server moved meanwhile is where it belongs already.
		for i = if moved then 0 else #job.pieces, 1, -1 do
			local piece = job.pieces[i]
			if not piece.part.Parent or put(piece, seconds) then
				table.remove(job.pieces, i)
			else
				open = true
			end
		end
		if moved then
			for _, piece in job.pieces do
				piece.part.LocalTransparencyModifier = 0
			end
		end
		-- Parts may still stream in while it goes up.
		if not open and (moved or seconds > Assembly.length(job.kind)) then
			jobs[root] = nil
			landed = landed or job.kind ~= "leave"
		end
	end
	if landed then
		for _, callback in listeners do
			task.spawn(callback)
		end
	end
	if next(jobs) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function jobOf(root: Instance, kind: string): Job
	local job = jobs[root]
	if not job then
		job = {
			kind = kind,
			pieces = {},
			began = os.clock(),
			spot = root:GetAttribute("Spot"),
			landed = false,
		}
		jobs[root] = job
		if not connection then
			connection = RunService.PreRender:Connect(function()
				step()
			end)
		end
	end
	return job
end

-- Made a moment ago, so that it is still put together before the eyes of the player.
local function isNew(inst: Instance): boolean
	local born = inst:GetAttribute("Born")
	return typeof(born) == "number" and Workspace:GetServerTimeNow() - born <= Assembly.TOO_LATE
end

-- The new thing a part belongs to, and which section of it. `top`: the folder of all plots.
local function rootOf(part: Instance, top: Instance): (Instance?, string?)
	local at: Instance? = part
	local root, section, below = nil, nil, part
	while at and at ~= top do
		if isNew(at) then
			root, section = at, if below == at then nil else below.Name -- the outermost: gear comes with its room
		end
		below = at
		at = at.Parent
	end
	return root, section
end

local function adopt(part: Instance, plots: Instance)
	if not part:IsA("BasePart") then
		return
	end
	local root, section = rootOf(part, plots)
	if not root then
		return
	end
	local parent = root.Parent
	local kind = if root:IsA("Model") or root:IsA("BasePart")
		then "item"
		elseif parent and parent.Name == "Studios" then "studio"
		else "ground"
	local isFirst = jobs[root] == nil
	local job = jobOf(root, kind)
	local home = part.CFrame
	-- Gear lands as one piece.
	local model = part:FindFirstAncestorOfClass("Model")
	local at = if model
			and section == "Items"
			and model.PrimaryPart
		then model.PrimaryPart.Position
		else home.Position
	local piece = {
		part = part,
		home = home,
		step = Assembly.step(kind, section),
		turn = if kind == "item" then 0 else Assembly.turn(at.X, at.Z),
	}
	table.insert(job.pieces, piece)
	put(piece, os.clock() - job.began)
	if kind == "studio" and part.Name == "StudioFloor" then
		dust(home, part.Size, PUFFS, "rise", isOwn(part))
		task.delay(Assembly.length("studio") - 0.6, function()
			if part.Parent then
				dust(home, part.Size, PUFFS, "land", isOwn(part))
			end
		end)
	elseif kind == "item" and isFirst then
		task.delay(0.3, function()
			if part.Parent then
				dust(
					home - Vector3.new(0, home.Position.Y - 0.8, 0),
					Vector3.new(1, 0, 1),
					4,
					"place",
					isOwn(part)
				)
			end
		end)
	end
end

local function dismiss(part: Instance, leaving: Instance)
	if not part:IsA("BasePart") then
		return
	end
	local root: Instance = part
	while root.Parent and root.Parent ~= leaving do
		root = root.Parent
	end
	local rising = jobs[root]
	if rising and rising.kind ~= "leave" then -- taken away before it was finished
		jobs[root] = nil
		for _, piece in rising.pieces do
			piece.part.CFrame = piece.home
		end
	end
	local job = jobOf(root, "leave")
	local home = part.CFrame
	table.insert(job.pieces, {
		part = part,
		home = home,
		step = Assembly.step("leave"),
		turn = Assembly.turn(home.X, home.Z),
	})
	if part.Name == "StudioFloor" then
		-- What leaves has no owner any more. Whoever is planning their own plot has just taken it away.
		dust(home, part.Size, PUFFS, "leave", Modes.building)
	end
end

-- For the specs.
Assemble.step, Assemble.adopt, Assemble.dismiss = step, adopt, dismiss

function Assemble.start()
	local plots = Workspace:WaitForChild("Plots")
	local leaving = plots:WaitForChild("Leaving")
	plots.DescendantAdded:Connect(function(inst)
		if not inst:IsDescendantOf(leaving) then
			adopt(inst, plots)
		end
	end)
	leaving.DescendantAdded:Connect(function(inst)
		dismiss(inst, leaving)
	end)
end

return Assemble
