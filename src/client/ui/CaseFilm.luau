--!strict
-- Plays the film of a case being opened over the whole screen (D64, D65). All films are one video: this jumps to the
-- right one and stops before the next. The screen stays black and silent until the video really runs inside that film,
-- so nobody sees a piece of another one. Whatever goes wrong, the caller hears of it and draws the opening itself
-- (ui/CaseView). Knows nothing about the game.
--
-- About a VideoFrame: create.roblox.com/docs/ui/video-frames and reference/engine/classes/VideoFrame, read 2026-12-25.
-- Its position may be set before and while it plays. Not said there: whether one that cannot be seen is loaded, so
-- while it waits it is one pixel large; and how soon a jump lands, so this looks where it is and asks again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Films = require(Shared:WaitForChild("cases"):WaitForChild("Films") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("caseFilms") :: ModuleScript) :: any

local Taps = require(script.Parent:WaitForChild("Taps") :: ModuleScript) :: any

local STEP = 0.05 -- seconds between two looks at the video
local GRACE = 0.5 -- seconds a video still gets that has had its time to load
local EARLY = 0.05 -- seconds before its end a film is stopped
local AGAIN = 1 -- seconds a jump gets to land before it is asked for again
local BLACK = Color3.new()

local CaseFilm = {}

-- What the caller does meanwhile.
export type Show = {
	wait: (seconds: number) -> (), -- task.wait, or a spec's
	skipped: () -> boolean, -- asked at every step
	onStart: () -> (), -- the film can be seen
	onName: () -> (), -- it is nearly over: time for the words
}
-- ended: its last picture stays until `rest`. skipped: by the player, or it got stuck on the way. failed: nothing of
-- it was seen.
export type Ending = "ended" | "skipped" | "failed"

type Screen = {
	gui: ScreenGui,
	front: ScreenGui, -- for the words and the keys, over the film
	black: Frame,
	video: VideoFrame,
	curtain: Frame, -- black, over the video
	askedAt: number,
}
local screen: Screen? = nil
local run = 0 -- which film plays: a newer one ends the one before
local on = false

local function layer(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order
	return gui
end

local function blackBox(name: string, parent: Instance): Frame
	local box = Instance.new("Frame")
	box.Name = name
	box.BorderSizePixel = 0
	box.BackgroundColor3 = BLACK
	box.Size = UDim2.fromScale(1, 1)
	box.Parent = parent
	return box
end

-- Asks Roblox for the video, if there is one. False: nothing to do, or it was asked for before.
function CaseFilm.load(): boolean
	if screen or not Films.isReady() then
		return false
	end
	local gui = layer("CaseFilm", 10) -- over the HUD, the lists and the guide (8), under the cursor (20)
	gui.ScreenInsets = Enum.ScreenInsets.None -- also beside a notch
	local black = blackBox("Black", gui)
	black.Size = UDim2.fromOffset(1, 1)
	black.Active = true -- no tap reaches the game behind it
	local video = Instance.new("VideoFrame")
	video.Name = "Video"
	video.BorderSizePixel = 0
	video.BackgroundColor3 = BLACK
	video.AnchorPoint = Vector2.new(0.5, 0.5)
	video.Position = UDim2.fromScale(0.5, 0.5)
	video.Size = UDim2.fromScale(1, 1)
	video.Looped = false
	video.Volume = 0
	local shape = Instance.new("UIAspectRatioConstraint")
	shape.AspectRatio = 16 / 9
	shape.Parent = video
	video.Video = Films.url()
	video.Parent = black
	local curtain = blackBox("Curtain", black)
	curtain.ZIndex = 2
	local front = layer("CaseFront", 11)
	front.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	Taps.watch(front)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.Parent = playerGui
	front.Parent = playerGui
	screen = {
		gui = gui,
		front = front,
		black = black,
		video = video,
		curtain = curtain,
		askedAt = os.clock(),
	}
	return true
end

-- The layer over the film, for the words and the keys. Nil before `load`.
function CaseFilm.front(): ScreenGui?
	return if screen then screen.front else nil
end

-- Whether a film or its last picture is on the screen, or anything stands on the layer over it: then it must not be
-- unloaded. That layer is also used before the film begins, and without it when it fails.
function CaseFilm.isOn(): boolean
	return on or (screen ~= nil and screen.front:FindFirstChildWhichIsA("GuiObject") ~= nil)
end

-- Off the screen and silent, but still loaded.
function CaseFilm.rest()
	on = false
	if screen then
		screen.video:Pause()
		screen.video.Volume = 0
		screen.curtain.Visible = true
		screen.black.Size = UDim2.fromOffset(1, 1)
	end
end

-- Gives the memory back.
function CaseFilm.unload()
	run += 1
	CaseFilm.rest()
	if screen then
		screen.video.Video = "" -- as the documentation asks for
		screen.gui:Destroy()
		screen.front:Destroy()
		screen = nil
	end
end

-- Until it has loaded. False: it has not.
local function loaded(s: Screen, show: Show, stop: () -> boolean): boolean
	local left = math.clamp(s.askedAt + config.patience - os.clock(), GRACE, config.patience)
	local till = os.clock() + left
	while not s.video.IsLoaded and not stop() and os.clock() < till do
		show.wait(STEP)
	end
	return s.video.IsLoaded
end

-- Jumps to the film and stays with it to its end.
local function follow(s: Screen, film: any, show: Show, stop: () -> boolean): Ending
	local video = s.video
	if not loaded(s, show, stop) then
		return if stop() then "skipped" else "failed"
	end
	-- A jump may land in the black before the film. After it, the last picture stays for a moment.
	local first, last = film.from - config.black, film.from + config.slot - config.black
	local jumpedAt, movedAt, was = 0, os.clock(), film.from
	local till = movedAt + film.to - film.from + 2 * config.patience
	local started, visible, named = false, false, false

	local function hide()
		visible = false
		s.curtain.Visible, video.Volume = true, 0
	end
	local function jump()
		jumpedAt, was = os.clock(), film.from
		video.TimePosition = film.from
	end
	local function name()
		if not named then
			named = true
			show.onName()
		end
	end

	jump()
	video:Play()
	while true do
		show.wait(STEP)
		if stop() then
			return "skipped"
		end
		local now, clock = video.TimePosition, os.clock()
		if now >= first and now <= last then
			if now ~= was then
				was, movedAt = now, clock
				if not visible then
					visible = true
					s.curtain.Visible, video.Volume = false, config.volume
				end
				if not started then
					started = true
					show.onStart()
				end
			end
			if visible and now >= film.to - math.max(config.words, EARLY) then
				name()
			end
			if visible and now >= film.to - EARLY then
				return "ended"
			end
		elseif visible and now > last then
			-- This computer hung, and the video ran on into the next film. The words stand on black.
			hide()
			name()
			return "ended"
		else
			-- Not there yet, or Roblox put it somewhere else. Asking at every step would begin the jump anew each time.
			hide()
			if clock - jumpedAt >= AGAIN then
				jump()
			end
		end
		if clock - movedAt >= config.patience or clock >= till then
			return if named then "ended" elseif started then "skipped" else "failed"
		end
	end
	return "failed"
end

-- Yields until it is over.
function CaseFilm.play(film: any, show: Show): Ending
	CaseFilm.load()
	local s = screen
	if not s then
		return "failed"
	end
	run += 1
	local mine = run
	CaseFilm.rest()
	on = true
	s.black.Size = UDim2.fromScale(1, 1)
	local ending = follow(s, film, show, function()
		return run ~= mine or show.skipped()
	end)
	if run ~= mine then
		return "skipped" -- the screen belongs to somebody else now
	elseif ending == "ended" then
		s.video:Pause()
	else
		CaseFilm.rest()
	end
	return ending
end

return CaseFilm
