--!strict
-- Plays the opening of an Encore case on this screen, as real 3D (D67): builds its set far above the town (CaseSet),
-- takes the camera and the light of the place for as long as it runs, and gives everything back. The last picture goes
-- on moving behind the words until the player has read them (`rest`). Whatever goes wrong, the caller hears of it and
-- draws the opening itself (ui/CaseView). Which instrument it is was decided by the server; this only shows it.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local cases = Shared:WaitForChild("cases")
local Reel = require(cases:WaitForChild("Reel") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("caseScenes") :: ModuleScript) :: any
local caseConfig = require(Shared:WaitForChild("config"):WaitForChild("cases") :: ModuleScript) :: any

local CaseSet = require(script.Parent:WaitForChild("CaseSet") :: ModuleScript) :: any
local CaseSound = require(script.Parent:WaitForChild("CaseSound") :: ModuleScript) :: any
local Modes = require(script.Parent:WaitForChild("Modes") :: ModuleScript) :: any
local WireCamera = require(script.Parent:WaitForChild("WireCamera") :: ModuleScript) :: any
local Taps = require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("Taps") :: ModuleScript) :: any

local STEP = 0.05 -- seconds between two looks at how far a scene is
local LAYER = 10 -- over the HUD, the lists and the guide (8), under the cursor (20)
local BIND = "CaseScene"
local BLACK = Color3.new()

local CaseScene = {}

-- What the caller does meanwhile.
export type Show = {
	wait: (seconds: number) -> (), -- task.wait, or a spec's
	skipped: () -> boolean, -- asked at every step
	onStart: () -> (), -- the scene can be seen
	onName: () -> (), -- it is nearly over: time for the words
}
-- ended: its last picture goes on until `rest`. skipped: somebody else has the screen now. failed: nothing was shown.
export type Ending = "ended" | "skipped" | "failed"

type Screen = { gui: ScreenGui, black: Frame, front: ScreenGui }
local screen: Screen? = nil

-- What a scene is made of. `ready`: it can be played; `broken`: it cannot.
type Built = { itemId: string, scene: any, set: any, sound: any, ready: boolean, broken: boolean }
local built: Built? = nil -- the next one
local showing: Built? = nil -- the one on the screen, until `rest`

local run = 0 -- which opening this is: a newer one ends the one before
local giveBack: (() -> ())? = nil -- puts camera, light and screens back as they were

local function layer(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order
	return gui
end

local function layers(): Screen
	local s = screen
	if s then
		return s
	end
	local gui = layer("CaseScene", LAYER)
	gui.ScreenInsets = Enum.ScreenInsets.None -- also beside a notch
	local black = Instance.new("Frame")
	black.Name = "Black"
	black.BorderSizePixel = 0
	black.BackgroundColor3 = BLACK
	black.BackgroundTransparency = 1
	black.Size = UDim2.fromScale(1, 1)
	black.Visible = false
	black.Parent = gui
	local front = layer("CaseFront", LAYER + 1)
	front.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	Taps.watch(front)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.Parent = playerGui
	front.Parent = playerGui
	local new = { gui = gui, black = black, front = front }
	screen = new
	return new
end

-- The layer over the scene, for the words and the keys.
function CaseScene.front(): ScreenGui
	return layers().front
end

-- Whoever asks Roblox for less motion gets the drawn opening.
function CaseScene.isWanted(): boolean
	return not GuiService.ReducedMotionEnabled
end

function CaseScene.isOn(): boolean
	return giveBack ~= nil
end

-- Building ---------------------------------------------------------------------------

local function caseOf(itemId: string): any?
	for _, case in caseConfig.cases do
		if case.legend == itemId or case.mythic == itemId then
			return case
		end
	end
	return nil
end

local function throwAway(b: Built)
	b.broken = true -- whoever still builds it stops
	if b.set then
		b.set.remove()
		b.set = nil
	end
	if b.sound then
		b.sound.remove()
		b.sound = nil
	end
end

-- Builds the set of an instrument, a little in every frame. Called as soon as it is known what came out: Roblox's own
-- window is still over the screen then.
function CaseScene.prepare(itemId: string)
	local old = built
	if old and old.itemId == itemId and not old.broken and old ~= showing then
		return
	elseif old and old ~= showing then
		throwAway(old)
	end
	local b: Built = { itemId = itemId, scene = nil, set = nil, sound = nil, ready = false, broken = false }
	built = b
	task.spawn(function()
		local since = os.clock()
		local function breathe()
			if os.clock() - since > config.step then
				task.wait()
				since = os.clock()
				assert(not b.broken, "no longer needed")
			end
		end
		local ok, problem = pcall(function()
			local case = caseOf(itemId)
			assert(case, "no case has it")
			CaseSound.load(layers().gui) -- first: it has to come over the network
			local folder = cases:WaitForChild("scenes")
			local function file(name: string): any
				breathe()
				return require(folder:WaitForChild(name) :: ModuleScript) :: any
			end
			b.scene = Reel.read(file("stage"), file("case_" .. (case :: any).art), file(itemId), breathe)
			local set = CaseSet.new(b.scene, config.origin, Workspace, breathe)
			if b.broken then
				set.remove()
				return
			end
			b.set = set
			b.sound = CaseSound.new(b.scene, itemId, layers().gui)
			set.update(0, (Reel.camera(b.scene, 0, 16 / 9))) -- everything in its place
			b.ready = true
		end)
		if not ok and not b.broken then
			warn("CaseScene: " .. tostring(problem))
			throwAway(b)
		end
	end)
end

-- The place ----------------------------------------------------------------------------

-- Changes properties and remembers what they were. Returns how to undo it.
local function change(inst: any, values: { [string]: any }): () -> ()
	local before: { [string]: any } = {}
	for name, value in values do
		before[name] = inst[name]
		inst[name] = value
	end
	return function()
		for name, value in before do
			inst[name] = value
		end
	end
end

local function effect(class: string, values: { [string]: any }, camera: Camera): any
	local inst: any = Instance.new(class)
	inst.Name = "CaseScene"
	for name, value in values do
		inst[name] = value
	end
	inst.Parent = camera -- only this screen has it
	return inst
end

-- Takes the camera, the light and the screens. Returns what a scene changes while it runs.
local function takeOver(): { camera: Camera, blur: any }
	local camera = Workspace.CurrentCamera :: Camera
	local undo: { () -> () } = {}
	Modes.scene = true
	table.insert(undo, change(camera, { CameraType = Enum.CameraType.Scriptable, FieldOfView = 40 }))
	table.insert(
		undo,
		change(Lighting, {
			Ambient = Color3.fromHex(config.ambient),
			OutdoorAmbient = Color3.fromHex(config.ambient),
			Brightness = 0, -- no sun
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = config.shine,
			ExposureCompensation = 0,
		})
	)
	for _, inst in Lighting:GetChildren() do
		if inst:IsA("PostEffect") and inst.Enabled then
			table.insert(undo, change(inst, { Enabled = false }))
		elseif inst:IsA("Atmosphere") then
			table.insert(undo, change(inst, { Density = 0, Haze = 0, Glare = 0 }))
		end
	end
	local bloom = effect("BloomEffect", config.bloom, camera)
	local blur = effect("DepthOfFieldEffect", {
		FarIntensity = config.blur,
		NearIntensity = config.blur * 0.6,
		InFocusRadius = config.sharp,
		Enabled = false,
	}, camera)
	-- The screens under this one: the HUD, the lists, the thumb stick.
	for _, gui in (Players.LocalPlayer:WaitForChild("PlayerGui") :: Instance):GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled and gui.DisplayOrder < LAYER then
			table.insert(undo, change(gui, { Enabled = false }))
		end
	end
	local chat = Enum.CoreGuiType.Chat
	local ok, on = pcall(function()
		return StarterGui:GetCoreGuiEnabled(chat)
	end)
	if ok and on == true then
		StarterGui:SetCoreGuiEnabled(chat, false)
		table.insert(undo, function()
			StarterGui:SetCoreGuiEnabled(chat, true)
		end)
	end
	giveBack = function()
		giveBack = nil
		RunService:UnbindFromRenderStep(BIND)
		bloom:Destroy()
		blur:Destroy()
		for i = #undo, 1, -1 do
			undo[i]()
		end
		Modes.scene = false
		if camera.CameraType == Enum.CameraType.Scriptable and not WireCamera.isOpen() then
			camera.CameraType = Enum.CameraType.Custom -- the close-up it belonged to was closed meanwhile
		end
	end
	return { camera = camera, blur = blur }
end

-- Black over everything, coming or going.
local function fade(s: Screen, to: number, wait: (seconds: number) -> (), stop: (() -> boolean)?)
	local from, passed = s.black.BackgroundTransparency, 0
	s.black.Visible = true
	while passed < config.fade and not (stop and stop()) do
		passed += STEP
		s.black.BackgroundTransparency = from + (to - from) * math.min(1, passed / config.fade)
		wait(STEP)
	end
	if stop and stop() then
		return -- the black belongs to a newer opening now
	end
	s.black.BackgroundTransparency = to
	s.black.Visible = to < 1
end

-- Playing ------------------------------------------------------------------------------

-- Yields until it is over.
function CaseScene.play(itemId: string, show: Show): Ending
	run += 1
	local mine = run
	local s = layers()
	local function gone(): boolean
		return run ~= mine
	end
	CaseScene.prepare(itemId)
	local b = built :: Built
	fade(s, 0, show.wait, gone)
	local till = os.clock() + config.patience
	while not b.ready and not b.broken and not gone() and os.clock() < till do
		show.wait(STEP)
	end
	if gone() then
		return "skipped"
	elseif not b.ready then
		throwAway(b)
		built = nil
		fade(s, 1, show.wait, gone)
		return "failed"
	end

	if giveBack then
		giveBack() -- of a scene before this one
	end
	if showing then
		throwAway(showing)
	end
	showing, built = b, nil
	local held = takeOver()
	local scene, set, sound = b.scene, b.set, b.sound
	local last, began, jumped, failed = scene.last, os.clock(), 0, false
	local function now(): number
		return (os.clock() - began) * Reel.FPS + jumped
	end
	local function step()
		if failed then
			return
		end
		local ok, problem = pcall(function()
			local t = now()
			local camera = held.camera
			local size = camera.ViewportSize
			local shape = if size.Y > 0 then size.X / size.Y else 16 / 9
			local eye, view, focus = Reel.camera(scene, t, shape)
			if t > last then -- it breathes while the words are read
				local since = (t - last) / Reel.FPS
				eye *= CFrame.new(
					config.drift * math.sin(since * 0.5),
					config.drift * 0.6 * math.sin(since * 0.7),
					0
				)
			end
			local at = eye + config.origin
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = at
			camera.Focus = at * CFrame.new(0, 0, -10)
			camera.FieldOfView = view
			held.blur.Enabled = focus > 0
			if focus > 0 then
				held.blur.FocusDistance = focus
			end
			local flash = scene.flash[math.floor(math.min(t, last)) + 1] or 0
			Lighting.ExposureCompensation = flash * config.flash
			set.update(t, at)
			sound.update(t)
		end)
		if not ok then
			failed = true
			warn("CaseScene: " .. tostring(problem))
		end
	end
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, step)
	step()
	show.onStart()
	fade(s, 1, show.wait, gone)

	while not gone() and not failed and now() < last - config.words * Reel.FPS do
		if show.skipped() then
			jumped += math.max(0, last - now()) -- straight to the last picture
			sound.stop()
			break
		end
		show.wait(STEP)
	end
	if gone() then
		return "skipped"
	elseif failed then
		CaseScene.rest()
		return "failed"
	end
	show.onName()
	return "ended"
end

-- Back to the game: black, everything as it was, and the game again.
function CaseScene.rest()
	run += 1
	local mine = run
	local s = layers()
	local function gone(): boolean
		return run ~= mine
	end
	local function clear()
		if giveBack then
			giveBack()
		end
		if showing then
			throwAway(showing)
			showing = nil
		end
	end
	if not giveBack then
		clear()
		return
	end
	task.spawn(function()
		fade(s, 0, task.wait, gone)
		if gone() then
			return -- the next opening gives it back
		end
		clear()
		fade(s, 1, task.wait, gone)
	end)
end

return CaseScene
