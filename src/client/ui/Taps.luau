--!strict
-- Makes sure that buttons on the screen take taps.
--
-- Now and then Roblox draws elements that were created in one go, but leaves them out of its list of
-- what lies under the pointer. They look fine and take no hover, click or tap, for as long as they stay
-- as they are (Studio 0.750, December 2026: the HUD after a trip to the Music Store, and the Browse key
-- there). Moving or resizing them does not help; taking them out and putting them back in does, and in
-- the same frame nobody sees it.
--
-- So whenever buttons are added to a watched screen, this looks whether the list knows them, and puts
-- the frame that holds them back in if not. Where nothing is wrong it only looks.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FRAMES = 2 -- to wait for the layout before looking
local TRIES, TRIES_SECONDS = 3, 1 -- at most this many repairs in this time, whatever happens

local Taps = {}

-- The child of the screen that holds a button, if the button can be seen; nil for one that is hidden,
-- off the screen, or in a scrolling list, where it may be out of view on purpose.
local function holderOf(button: GuiButton, gui: ScreenGui, view: Vector2): GuiObject?
	local center = button.AbsolutePosition - gui.AbsolutePosition + button.AbsoluteSize / 2
	if button.AbsoluteSize.X < 1 or button.AbsoluteSize.Y < 1 then
		return nil
	elseif center.X < 0 or center.Y < 0 or center.X > view.X or center.Y > view.Y then
		return nil
	end
	local at: Instance = button
	while at:IsA("GuiObject") and at.Visible and not at:IsA("ScrollingFrame") do
		if at.Parent == gui then
			return at
		elseif not at.Parent then
			return nil
		end
		at = at.Parent :: Instance
	end
	return nil
end

-- The holder of the first button Roblox does not find where it is.
local function missing(gui: ScreenGui, playerGui: PlayerGui): GuiObject?
	for _, d in gui:GetDescendants() do
		if d:IsA("GuiButton") then
			local holder = holderOf(d, gui, gui.AbsoluteSize)
			if holder then
				local center = d.AbsolutePosition + d.AbsoluteSize / 2
				if not table.find(playerGui:GetGuiObjectsAtPosition(center.X, center.Y), d :: any) then
					return holder
				end
			end
		end
	end
	return nil
end

-- Call once for every ScreenGui with buttons.
function Taps.watch(gui: ScreenGui)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local queued = false
	local tries, since = 0, 0

	local function look()
		for _ = 1, FRAMES do
			RunService.Heartbeat:Wait()
		end
		queued = false
		if not gui.Enabled or not gui:IsDescendantOf(playerGui) then
			return
		end
		local holder = missing(gui, playerGui)
		if not holder then
			return
		end
		if os.clock() - since > TRIES_SECONDS then
			tries, since = 0, os.clock()
		end
		tries += 1
		if tries <= TRIES then
			holder.Parent = nil
			holder.Parent = gui -- adds the buttons again, so this looks again
		end
	end

	gui.DescendantAdded:Connect(function(d)
		if d:IsA("GuiButton") and not queued then
			queued = true
			task.spawn(look)
		end
	end)
end

return Taps
