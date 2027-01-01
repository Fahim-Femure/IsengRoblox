--!strict
-- Brings client NPCs to life (D31, D36): they walk where the server sends them, idle, and play along
-- during the session. The server only says which way a figure goes and since when (attributes, see
-- ClientFigures); all motion is local, so it costs no network traffic and decides nothing.
--
-- Figures are separate parts named after the R15 limbs, with the feet at the pivot and the front at -Z: 15 meshes, or
-- up to 160 plain parts for somebody in a band of D75, where several move with one limb and some also by themselves
-- (world/Live). Each frame every part is placed from its rest offset and the joints above it.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Walk = require(Shared:WaitForChild("clients"):WaitForChild("Walk") :: ModuleScript) :: any
local BandArt = require(Shared:WaitForChild("ui"):WaitForChild("BandArt") :: ModuleScript) :: any
local Live = require(script.Parent.Parent:WaitForChild("world"):WaitForChild("Live") :: ModuleScript) :: any
local PayText =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("PayText") :: ModuleScript) :: any
local Pose = require(script.Parent.Parent:WaitForChild("world"):WaitForChild("Pose") :: ModuleScript) :: any
local Sfx = require(script.Parent.Parent:WaitForChild("world"):WaitForChild("Sfx") :: ModuleScript) :: any
local WireCamera =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("WireCamera") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local messages = require(Shared:WaitForChild("config"):WaitForChild("messages") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local VIEW_DISTANCE = 220
-- Who is made of many parts and further away than this many studs is moved in every second or only every third frame.
local MIDDLE, FAR = 48, 110
local SPEED = plotConfig.visitors.speed
local TURN = 9 -- how quickly a figure turns
local GHOST = 0.65 -- how little is seen of people in the Wire view
local GHOST_MANY = 0.93 -- the same for who is made of many parts, which lie one behind the other
local PART_COUNT = 15
local SIT_SPEED = 5 -- per second
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local PHOTO_REACH = 42 -- studs from which people take pictures of a band
local FLASH_MIN, FLASH_MAX = 0.8, 2.6 -- seconds between two pictures of one of them

type Figure = {
	parts: { BasePart },
	names: { string }, -- R15 name of each part, same order
	live: { [number]: any }, -- what some of them do by themselves (world/Live), by their place in `parts`
	rig: any?, -- its own joints (world/Pose), nil for the imported ones
	turn: number, -- which of the three frames it is moved in when it is far away
	rest: { CFrame }, -- of each part from the feet
	frames: { CFrame },
	hip: number, -- height of a plain rig's pivot; it is moved as a whole
	walk: any?, -- Walk in world coordinates
	startsAt: number, -- server time
	look: Vector3, -- the way it looks when it has arrived
	sits: boolean, -- and whether it sits down there
	seated: number, -- 0..1, how far it sat down
	facing: Vector3?, -- the way it looks now
	phase: number, -- so two NPCs never move in step
	at: Vector3?, -- where it is now
	watches: number?, -- the id of the figure it takes pictures of
	photo: number, -- 0..1, how far its phone is up
	nextFlash: number,
	ghost: boolean, -- see-through, so it does not hide the ports in the close-up while there is something to connect
}

local NpcController = {}

local figures: { [Model]: Figure } = {}
local frame, count = 0, 0
local byId: { [number]: Figure } = {}

-- Takes over the way the server sent.
local function follow(model: Model, f: Figure)
	local path, startsAt = model:GetAttribute("Path"), model:GetAttribute("StartsAt")
	local look = model:GetAttribute("Look")
	if typeof(path) == "string" and typeof(startsAt) == "number" and typeof(look) == "Vector3" then
		f.walk, f.startsAt, f.look = Walk.decode(path), startsAt, look
		f.sits = model:GetAttribute("Sits") == true
	end
end

local function add(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local hip = model:GetAttribute("Hip")
	if typeof(hip) ~= "number" then
		-- The model streams in as a whole, but its children may arrive a moment after it.
		local deadline = os.clock() + 5
		local parts = model:GetAttribute(BandArt.COUNT)
		local wanted = (if typeof(parts) == "number" then parts else PART_COUNT)
			+ (if model:GetAttribute("Watches") then 1 else 0) -- with the phone
		while #model:GetChildren() < wanted and os.clock() < deadline do
			task.wait()
		end
	end
	if not model:IsDescendantOf(Workspace) then
		return
	end
	local home = model:GetPivot()
	local rig = model:GetAttribute(BandArt.RIG)
	count += 1
	local f: Figure = {
		parts = {},
		names = {},
		live = {},
		rig = if typeof(rig) == "string" then Pose.rig(rig) else nil,
		turn = count % 3,
		rest = {},
		frames = {},
		hip = if typeof(hip) == "number" then hip else 0,
		walk = nil,
		startsAt = 0,
		look = home.LookVector,
		sits = false,
		seated = 0,
		facing = nil,
		phase = math.random() * 10,
		at = nil,
		watches = nil,
		photo = 0,
		nextFlash = 0,
		ghost = false,
	}
	if f.hip == 0 then
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(f.parts, part)
				table.insert(f.names, string.sub(part.Name, #model.Name + 2))
				table.insert(f.rest, home:ToObjectSpace(part.CFrame))
				table.insert(f.frames, part.CFrame)
				local live = part:GetAttribute(BandArt.LIVE)
				if typeof(live) == "string" then
					f.live[#f.parts] = Live.read(live)
					if not GuiService.ReducedMotionEnabled then
						Live.start(part, f.live[#f.parts])
					end
				end
			end
		end
	end
	local watches, id = model:GetAttribute("Watches"), model:GetAttribute("FigureId")
	f.watches = if typeof(watches) == "number" then watches else nil
	follow(model, f)
	figures[model] = f
	if typeof(id) == "number" then
		byId[id] = f
	end
	model:GetAttributeChangedSignal("PathId"):Connect(function()
		follow(model, f)
	end)
	model:GetAttributeChangedSignal("PaidId"):Connect(function()
		local cash, reputation = model:GetAttribute("PaidCash"), model:GetAttribute("PaidReputation")
		local head = model:FindFirstChild(model.Name .. "_Tag") -- of a special band: the head is under a hat
			or model:FindFirstChild(model.Name .. "_Head")
			or model:FindFirstChild("Head")
		if
			model:GetAttribute("PaidTo") == Players.LocalPlayer.UserId
			and head
			and head:IsA("BasePart")
			and typeof(cash) == "number"
			and typeof(reputation) == "number"
		then
			local remark = model:GetAttribute("PaidRemark")
			local advice = messages.advice[remark or ""]
			if advice and HudController.isTeaching() then
				remark, advice = nil, nil -- the first one is a success, and every step has its own words
			end
			PayText.show(head, cash, reputation, if typeof(remark) == "string" then remark else nil)
			Sfx.play("paid", head.Position, true)
			if advice then -- what would bring more, twice at most
				HudController.hint("remark_" .. remark, advice)
			end
		end
	end)
end

local function setGhost(f: Figure, ghost: boolean)
	if f.ghost ~= ghost then
		f.ghost = ghost
		local clear = if not ghost then 0 elseif f.rig then GHOST_MANY else GHOST
		for _, part in f.parts do
			part.LocalTransparencyModifier = clear
			-- A special band's light would tint the ports, which are told apart by colour (D17).
			for _, extra in part:GetChildren() do
				if extra:IsA("BillboardGui") or extra:IsA("Light") or extra:IsA("ParticleEmitter") then
					extra.Enabled = not ghost
				end
			end
			if string.find(part.Name, "_Beam$") or string.find(part.Name, "_Ring$") then
				part.LocalTransparencyModifier = if ghost then 1 else 0
			end
		end
	end
end

-- The light of a phone that takes a picture.
local function flash(f: Figure)
	local phone = nil
	for i, name in f.names do
		phone = if name == "Phone" then f.parts[i] else phone
	end
	if not phone then
		return
	end
	local spark = phone:FindFirstChildOfClass("ParticleEmitter")
	if not spark then
		local new = Instance.new("ParticleEmitter")
		new.Texture = SPARK
		new.Color = ColorSequence.new(Color3.new(1, 1, 1))
		new.LightEmission = 1
		new.LightInfluence = 0
		new.Rate = 0
		new.Speed = NumberRange.new(0)
		new.Lifetime = NumberRange.new(0.16)
		new.Rotation = NumberRange.new(0, 90)
		new.Size = NumberSequence.new(2.6, 0.4)
		new.Parent = phone
		spark = new
		local light = Instance.new("PointLight")
		light.Range = 11
		light.Brightness = 0
		light.Shadows = false
		light.Parent = phone
	end
	spark:Emit(1)
	local light = phone:FindFirstChildOfClass("PointLight")
	if light then
		light.Brightness = 3
		task.delay(0.09, function()
			light.Brightness = 0
		end)
	end
end

-- Puts every part in its place. `joints`: from world/Pose.
local function place(f: Figure, root: CFrame, joints: { [string]: CFrame }, now: number, still: boolean)
	local at: { [string]: CFrame } = {} -- of each limb; several parts share one
	local upright = root.Rotation
	for i, name in f.names do
		local limb = at[name]
		if not limb then
			limb = root * (joints[name] or CFrame.identity)
			at[name] = limb
		end
		local live = f.live[i]
		if live then
			limb = Live.limb(live, limb, upright, now, still)
			if not (still or f.ghost) and #live.looks > 0 then
				f.parts[i].LocalTransparencyModifier = Live.clear(live, now + f.phase)
			end
		end
		f.frames[i] = limb * f.rest[i]
	end
	Workspace:BulkMoveTo(f.parts, f.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function step(dt: number)
	local closeUp = WireCamera.isOpen()
	local still = GuiService.ReducedMotionEnabled
	frame += 1
	local camera = Workspace.CurrentCamera
	local now, serverNow = os.clock(), Workspace:GetServerTimeNow()
	for model, f in figures do
		local walk = f.walk
		if walk then
			local distance = math.max(0, serverNow - f.startsAt) * SPEED
			local p, direction = Walk.at(walk, distance)
			local at = Vector3.new(p.x, p.y, p.z)
			setGhost(f, closeUp and model:GetAttribute("Playing") ~= true) -- a show is there to be seen
			f.at = at
			local away = (at - camera.CFrame.Position).Magnitude
			if
				f.rig
				and away > MIDDLE
				and away < VIEW_DISTANCE
				and frame % (if away > FAR then 3 else 2) ~= f.turn % 2
			then
				continue
			elseif away < VIEW_DISTANCE then
				local walking = distance < walk.length and direction ~= nil
				local goal = if walking then Vector3.new(direction.x, 0, direction.z) else f.look
				-- Whoever came for a band turns to it, and the phone goes up while it is near.
				local star = if f.watches then byId[f.watches] else nil
				local wants = 0
				if star and star.at and not walking then
					local to = (star.at - at) * Vector3.new(1, 0, 1)
					if to.Magnitude > 0.5 and to.Magnitude < PHOTO_REACH then
						goal, wants = to.Unit, 1
					end
				end
				f.photo += math.clamp(wants - f.photo, -3 * dt, 3 * dt)
				if f.photo > 0.9 and now > f.nextFlash and not closeUp then
					if f.nextFlash > 0 then
						flash(f)
					end
					f.nextFlash = now + FLASH_MIN + math.random() * (FLASH_MAX - FLASH_MIN)
				end
				local facing = f.facing or goal
				-- Turning right round goes by the side, not through zero.
				if facing:Dot(goal) < -0.98 then
					facing = (facing + Vector3.new(-facing.Z, 0, facing.X) * 0.3).Unit
				end
				facing = facing:Lerp(goal, 1 - math.exp(-TURN * dt)).Unit
				f.facing = facing
				local root = CFrame.lookAlong(at, facing)
				-- Down onto the seat once they have turned round, and up again before the first step.
				local turned = not walking and facing:Dot(goal) > 0.96
				local wish = if f.sits and turned then 1 else 0
				f.seated += math.clamp(wish - f.seated, -2 * SIT_SPEED * dt, SIT_SPEED * dt)
				if f.hip > 0 then
					model:PivotTo(root + Vector3.new(0, f.hip, 0))
				else
					local stride = if walking then distance else nil
					local joints = Pose.at(
						f.phase,
						f.seated,
						now,
						model:GetAttribute("Playing") == true,
						model:GetAttribute("Plays"),
						stride,
						f.photo,
						f.rig
					)
					place(f, root, joints, now, still)
				end
			else
				f.facing, f.seated = nil, 0
			end
		end
	end
end

function NpcController.start()
	local folder = Workspace:WaitForChild("Npcs")
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(function(model)
		local f, id = figures[model :: Model], model:GetAttribute("FigureId")
		if f and typeof(id) == "number" and byId[id] == f then
			byId[id] = nil
		end
		figures[model :: Model] = nil
	end)
	for _, model in folder:GetChildren() do
		task.spawn(add, model)
	end
	RunService.RenderStepped:Connect(step)
end

return NpcController
