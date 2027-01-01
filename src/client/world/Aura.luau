--!strict
-- Auras round the band gear on show (D54, config/auras): rings of light over the ground, sparks, lights that circle
-- with a tail, and for the rarest a turning ring over it and rays behind. Only on this screen, only near the camera.
-- The server marks the block under a piece ("Pedestal") with the attribute `Grade`.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local Assemble = require(script.Parent:WaitForChild("Assemble") :: ModuleScript) :: any
local Neon = require(Shared:WaitForChild("ui"):WaitForChild("Neon") :: ModuleScript) :: any
local auras = require(config:WaitForChild("auras") :: ModuleScript) :: any
local bands = require(config:WaitForChild("bands") :: ModuleScript) :: any

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local NEAR = 150 -- studs from the camera; further away nothing is drawn
local LOOK_SECONDS = 0.5
local GROW = 0.9 -- seconds until a new aura has its full size
local TAU = 2 * math.pi

export type Drawn = { update: (t: number) -> (), remove: () -> (), pieces: number }

local Aura = {}

local function glow(
	name: string,
	shape: Enum.PartType?,
	size: Vector3,
	color: Color3,
	clear: number,
	parent: Instance
): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = Neon.color(color)
	p.Transparency = clear
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function sparks(rate: number, color: Color3, parent: Instance): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5), color)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = rate
	e.Lifetime = NumberRange.new(1.6, 2.8)
	e.Speed = NumberRange.new(1.2, 2.6)
	e.SpreadAngle = Vector2.new(14, 14)
	e.Rotation = NumberRange.new(0, 360)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.25, 0.42),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Parent = parent
	return e
end

-- An aura on `block`, which stands under the piece. `still`: for players who want no movement.
function Aura.new(block: BasePart, gradeId: string, still: boolean?): Drawn?
	local look = auras[gradeId]
	local color: Color3? = nil
	for _, grade in bands.grades do
		if grade.id == gradeId then
			color = Color3.fromHex(grade.color)
		end
	end
	if not (look and color) then
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "Aura"
	folder.Parent = Workspace
	local tint: Color3 = color
	local hue, saturation, value = tint:ToHSV()
	local pieces: { Part } = {}
	local function make(
		name: string,
		shape: Enum.PartType?,
		size: Vector3,
		clear: number,
		share: number
	): Part
		local p = glow(name, shape, size, tint:Lerp(Color3.new(1, 1, 1), share), clear, folder)
		table.insert(pieces, p)
		return p
	end

	local r = math.min(3.4, math.max(block.Size.X, block.Size.Z) / 2)
	-- The wide, low one in the middle carries the rings on its top.
	local low = if block.Size.Y < 1 then block.Size.Y / 2 + 0.03 else 0.12 - block.Size.Y / 2
	local ground = block.CFrame.Position + Vector3.new(0, low, 0)
	local top = block.CFrame.Position + Vector3.new(0, block.Size.Y / 2, 0)
	local high = 2.4 + r * 1.5

	local waves, orbs, halo, rays = {}, {}, {}, {}
	for i = 1, look.waves do
		waves[i] = make("Wave", Enum.PartType.Cylinder, Vector3.new(0.06, 2 * r, 2 * r), 0.5, 0.1)
	end
	for i = 1, look.orbs do
		local orb = make("Orb", Enum.PartType.Ball, Vector3.new(0.34, 0.34, 0.34), 0, 0.45)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(0, 0.15, 0), Vector3.new(0, -0.15, 0)
		a.Parent, b.Parent = orb, orb
		local tail = Instance.new("Trail")
		tail.Attachment0, tail.Attachment1 = a, b
		tail.Lifetime = 0.9
		tail.LightEmission = 1
		tail.LightInfluence = 0
		tail.FaceCamera = true
		tail.Color = ColorSequence.new(tint:Lerp(Color3.new(1, 1, 1), 0.4), tint)
		tail.Transparency = NumberSequence.new(0.15, 1)
		tail.WidthScale = NumberSequence.new(1, 0)
		tail.Parent = orb
		orbs[i] = orb
	end
	for i = 1, look.halo do
		local long = TAU * r / look.halo * 0.62
		halo[i] = make("Halo", nil, Vector3.new(long, 0.14, 0.3), 0.15, if i % 2 == 0 then 0.5 else 0.05)
	end
	for i = 1, look.rays do
		rays[i] = make("Ray", nil, Vector3.new(0.5, high * 1.7, 0.04), 0.84, 0.35)
	end

	-- What the sparks rise from, and the lamp.
	local source = glow("Source", nil, Vector3.new(2 * r, 0.1, 2 * r), tint, 1, folder)
	source.CFrame = CFrame.new(ground)
	local emitter = sparks(look.sparks, tint, source)
	local lamp = Instance.new("PointLight")
	lamp.Color = tint
	lamp.Range = look.range
	lamp.Shadows = false
	lamp.Parent = source

	local began: number? = nil
	local function update(t: number)
		began = began or t
		local size = math.min(1, (t - (began :: number)) / GROW)
		size = 1 - (1 - size) ^ 3
		local turn = if still then 0 else t * look.speed
		for i, wave in waves do
			local share = (if still then 0.2 else t * 0.32) + i / look.waves
			share %= 1
			local wide = 2 * r * (1 + share * 1.15) * size
			wave.Size = Vector3.new(0.06, wide, wide)
			wave.CFrame = CFrame.new(ground + Vector3.new(0, 0.02 * i, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			wave.Transparency = 0.35 + 0.65 * share
		end
		for i, orb in orbs do
			local a = turn * (if i % 2 == 0 then 1 else -1) + i * TAU / look.orbs
			local y = high * (0.45 + 0.4 * math.sin(turn * 0.8 + i * 1.9))
			orb.CFrame = CFrame.new(top + Vector3.new(math.cos(a) * r * 1.2, y, math.sin(a) * r * 1.2) * size)
		end
		local ring = CFrame.new(top + Vector3.new(0, high * 1.12 * size, 0))
			* CFrame.Angles(0.16 * math.sin(turn * 0.5), turn * 0.6, 0.16 * math.cos(turn * 0.5))
		for i, piece in halo do
			local a = i * TAU / look.halo
			piece.CFrame = ring * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r * size)
		end
		for i, ray in rays do
			local a = turn * 0.25 + i * TAU / look.rays
			ray.CFrame = CFrame.new(top + Vector3.new(0, 0.2, 0))
				* CFrame.Angles(0, a, 0)
				* CFrame.new(0, 0, r) -- from beside the piece, not through it
				* CFrame.Angles(0.42, 0, 0)
				* CFrame.new(0, high * 0.85 * size, 0)
			ray.Transparency = 0.8 + 0.12 * math.sin(turn * 1.3 + i * 2.1)
		end
		lamp.Brightness = look.light * size * (1 + 0.25 * math.sin(turn * 1.7))
		if look.shift > 0 and not still then
			local now = Color3.fromHSV((hue + look.shift * math.sin(turn * 0.6)) % 1, saturation, value)
			lamp.Color = now
			local shown = Neon.color(now)
			for _, wave in waves do
				wave.Color = shown
			end
		end
	end
	emitter:Emit(look.sparks * 2) -- it has just been put there, or has come into sight
	return {
		update = update,
		remove = function()
			folder:Destroy()
		end,
		pieces = #pieces,
	}
end

-- On all plots ------------------------------------------------------------------------

function Aura.start()
	local blocks: { [BasePart]: string } = {}
	local drawn: { [BasePart]: Drawn } = {}
	local function look(inst: Instance)
		local grade = inst:GetAttribute("Grade")
		if inst.Name == "Pedestal" and inst:IsA("BasePart") and typeof(grade) == "string" then
			blocks[inst] = grade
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
			for block, grade in blocks do
				local here = block:IsDescendantOf(Workspace)
				local near = here and (block.CFrame.Position - camera.CFrame.Position).Magnitude < NEAR
				if not near and drawn[block] then
					drawn[block].remove()
					drawn[block] = nil
				elseif near and not drawn[block] and not Assemble.isBusy(block.Parent) then
					-- Not before it stands where it belongs: a new one comes up out of the ground (world/Assemble).
					drawn[block] = Aura.new(block, grade, GuiService.ReducedMotionEnabled)
				end
				if not here then
					blocks[block] = nil
				end
			end
		end
		for _, aura in drawn do
			aura.update(now)
		end
	end)
end

return Aura
