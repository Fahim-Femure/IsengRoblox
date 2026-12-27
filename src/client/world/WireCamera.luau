--!strict
-- The close-up of a studio, for wiring and for placing gear (D36). It looks down from the street side,
-- framed so that what matters fills the part of the screen the HUD leaves free. Dragging turns it, the
-- wheel or a pinch moves it closer to the pointer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FitView = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ui"):WaitForChild("FitView") :: ModuleScript
) :: any

local Modes = require(script.Parent:WaitForChild("Modes") :: ModuleScript) :: any

local PITCH = math.rad(56) -- steep enough to see the ports behind a mic stand
local PITCH_MIN, PITCH_MAX = math.rad(32), math.rad(86)
local TURN = 0.0065 -- radians per pixel of drag
local MARGIN = 18 -- pixels kept free around the framed points
local MIN_BACK = 13 -- studs; a single device does not fill the screen
local MIN_DEPTH = 6
local FOLLOW = 13 -- how quickly the camera reaches its goal

export type Area = { left: number, top: number, right: number, bottom: number } -- viewport pixels

-- `at` stays on the same pixel while the camera turns and zooms: a zoomed-in view.
type Held = { at: Vector3, x: number, y: number, depth: number }

local WireCamera = {}

local open = false
local floor: BasePart
local framed: () -> { Vector3 }
local area: () -> Area
local nearest: () -> number
local yaw, pitch = 0, PITCH
local held: Held? = nil
local shown: CFrame? = nil

function WireCamera.isOpen(): boolean
	return open
end

local function rotation(): CFrame
	return CFrame.lookAlong(Vector3.zero, -floor.CFrame.LookVector)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(-pitch, 0, 0)
end

-- A pixel as slopes from the lens. The camera itself is asked, because ViewportSize leaves out the
-- system bars of some phones while the picture does not.
local function slopes(camera: Camera, x: number, y: number): (number, number)
	local look = camera.CFrame:VectorToObjectSpace(camera:ViewportPointToRay(x, y).Direction)
	return look.X / -look.Z, look.Y / -look.Z
end

-- The whole framed set in the free area. Second value: how far back that is.
local function fitted(camera: Camera, rot: CFrame): (CFrame, number)
	local free = area()
	local left, top = slopes(camera, free.left + MARGIN, free.top + MARGIN)
	local right, bottom = slopes(camera, free.right - MARGIN, free.bottom - MARGIN)
	local origin = floor.Position
	local points = {}
	for _, p in framed() do
		local v = rot:VectorToObjectSpace(p - origin)
		table.insert(points, { x = v.X, y = v.Y, d = -v.Z })
	end
	local window = {
		left = left,
		right = math.max(right, left + 0.1),
		bottom = bottom,
		top = math.max(top, bottom + 0.1),
	}
	local x, y, back = FitView.fit(points, window, nearest())
	return rot + origin + rot:VectorToWorldSpace(Vector3.new(x, y, back)), back
end

local function goal(camera: Camera): CFrame
	local rot = rotation()
	local h = held
	if h then
		return rot + h.at - rot:VectorToWorldSpace(Vector3.new(h.x, h.y, -1) * h.depth)
	end
	return (fitted(camera, rot))
end

-- `points`: what must be in view. `free`: the part of the screen to show it in. `minBack`: how near the camera may come,
-- in studs, however little there is to show (MIN_BACK).
function WireCamera.open(
	studioFloor: BasePart,
	points: () -> { Vector3 },
	free: () -> Area,
	minBack: (() -> number)?
)
	local camera = Workspace.CurrentCamera
	if not open then
		yaw, pitch = 0, PITCH
		shown = if camera then camera.CFrame else nil
	elseif studioFloor ~= floor then
		yaw, pitch = 0, PITCH
	end
	held = nil
	open = true
	floor, framed, area = studioFloor, points, free
	nearest = minBack or function()
		return MIN_BACK
	end
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
	end
end

function WireCamera.close()
	local camera = Workspace.CurrentCamera
	if open and camera then
		camera.CameraType = Enum.CameraType.Custom
	end
	open = false
	held = nil
	shown = nil
end

-- Drag by this many pixels.
function WireCamera.turn(delta: Vector2)
	yaw -= delta.X * TURN
	pitch = math.clamp(pitch + delta.Y * TURN, PITCH_MIN, PITCH_MAX)
end

-- `factor` > 1 moves closer to what lies under the pointer; all the way out shows everything again.
function WireCamera.zoom(factor: number, x: number, y: number)
	local camera = Workspace.CurrentCamera
	if not (open and camera) then
		return
	end
	local from = goal(camera)
	local sx, sy = slopes(camera, x, y)
	local direction = from:VectorToWorldSpace(Vector3.new(sx, sy, -1))
	local height = from.Position.Y - (floor.Position.Y + floor.Size.Y / 2)
	if direction.Y > -0.05 then
		return -- pointing at the horizon
	end
	local depth = height / -direction.Y -- `direction` is one stud deep
	local at = from.Position + direction * depth
	local closer = math.max(MIN_DEPTH, depth / factor)
	local _, whole = fitted(camera, rotation())
	if factor < 1 and closer >= whole then
		held = nil
	else
		held = { at = at, x = sx, y = sy, depth = closer }
	end
end

-- The player moved closer to something themself.
function WireCamera.isZoomed(): boolean
	return held ~= nil
end

function WireCamera.update(dt: number)
	local camera = Workspace.CurrentCamera
	if Modes.scene or not (open and camera and floor.Parent) then
		return
	end
	local target = goal(camera)
	local from = shown
	local now = if from then from:Lerp(target, 1 - math.exp(-FOLLOW * dt)) else target
	shown = now
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = now
	camera.Focus = floor.CFrame
end

return WireCamera
