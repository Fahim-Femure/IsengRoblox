--!strict
-- Choosing a plot (D35): the player walks the street, or jumps from one free plot to the next with the
-- arrows, and builds on the one in front of them. The server hands out the plot; this only shows which
-- ones are free ("Vacant_<index>" folders in Workspace.Plots) and asks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local world = script.Parent.Parent:WaitForChild("world")
local CameraAim = require(world:WaitForChild("CameraAim") :: ModuleScript) :: any
local HudView =
	require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("HudView") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any

local LOOK_SECONDS = 0.25
local STREET_SPOT = 8 -- studs in front of a plot's edge where the arrows put the player
local EDGE = 0.8 -- width of the glowing edge around the plot in front of the player
local GLOW = Color3.fromRGB(0x4F, 0xE3, 0xE0)

local PlotController = {}

local player = Players.LocalPlayer
local plots: Instance
local choosing = false
local current: Instance? = nil
local outline: Folder? = nil

-- Free plots by index.
local function freeLots(): { Instance }
	local list = {}
	for _, inst in plots:GetChildren() do
		if inst:GetAttribute("Index") ~= nil and inst:GetAttribute("Center") ~= nil then
			table.insert(list, inst)
		end
	end
	table.sort(list, function(a, b)
		return (a:GetAttribute("Index") :: number) < (b:GetAttribute("Index") :: number)
	end)
	return list
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function nearest(position: Vector3): Instance?
	local best, bestDistance = nil, math.huge
	for _, lot in freeLots() do
		local distance = ((lot:GetAttribute("Center") :: CFrame).Position - position).Magnitude
		if distance < bestDistance then
			best, bestDistance = lot, distance
		end
	end
	return best
end

local function drawOutline(lot: Instance?)
	if outline then
		outline:Destroy()
		outline = nil
	end
	if not lot then
		return
	end
	local center, size = lot:GetAttribute("Center") :: CFrame, lot:GetAttribute("Size") :: Vector3
	local folder = Instance.new("Folder")
	folder.Name = "PlotOutline"
	local function edge(x: number, z: number, w: number, d: number)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = GLOW
		p.Size = Vector3.new(w, 0.3, d)
		p.CFrame = center * CFrame.new(x, 0.1, z)
		p.Parent = folder
	end
	edge(0, -size.Z / 2, size.X, EDGE)
	edge(0, size.Z / 2, size.X, EDGE)
	edge(-size.X / 2, 0, EDGE, size.Z)
	edge(size.X / 2, 0, EDGE, size.Z)
	folder.Parent = Workspace
	outline = folder
end

local function show(lot: Instance?)
	if lot == current and lot ~= nil then
		return
	end
	current = lot
	drawOutline(lot)
	HudController.setPicker({
		label = if lot
			then string.format("Plot %d is free", (lot:GetAttribute("Index") :: number) + 1)
			else "No free plot",
		free = lot ~= nil,
	})
end

-- Stand on the street in front of the plot, looking at it.
local function visit(lot: Instance)
	local character = player.Character
	if not character then
		return
	end
	local center, size = lot:GetAttribute("Center") :: CFrame, lot:GetAttribute("Size") :: Vector3
	local spot = (center * CFrame.new(0, 3.5, -size.Z / 2 - STREET_SPOT)).Position
	local target = Vector3.new(center.Position.X, spot.Y, center.Position.Z)
	character:PivotTo(CFrame.lookAt(spot, target))
	show(lot)
	local root = rootPart()
	if root then
		CameraAim.behind(root, 5)
	end
end

local function step(by: number)
	local lots = freeLots()
	if #lots == 0 then
		return
	end
	local at = if current then table.find(lots, current) else nil
	visit(lots[((at or 1) - 1 + by) % #lots + 1])
end

local function choose()
	choosing = true
	current = nil
	local character = player.Character or player.CharacterAdded:Wait()
	local root = character:WaitForChild("HumanoidRootPart", 20) :: BasePart?
	task.wait(0.3) -- let the spawn finish, or it would undo the first look
	local first = root and nearest(root.Position)
	if choosing and first then
		visit(first)
	end
	while choosing do
		local now = rootPart()
		show(if now then nearest(now.Position) else current)
		task.wait(LOOK_SECONDS)
	end
end

function PlotController.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local claim = remotes:WaitForChild("RequestClaimPlot") :: RemoteEvent
	plots = Workspace:WaitForChild("Plots")
	HudController.onPick(function(action: string)
		if not choosing then
			return
		end
		if action == "Previous" then
			step(-1)
		elseif action == "Next" then
			step(1)
		elseif current then
			claim:FireServer(current:GetAttribute("Index"))
		end
	end)
	local state = remotes:WaitForChild("PlotState") :: RemoteEvent
	state.OnClientEvent:Connect(function(s: any)
		if typeof(s) ~= "table" then
			return
		end
		if s.choosing then
			if not choosing then
				task.spawn(choose)
			end
			return
		end
		choosing = false
		drawOutline(nil)
		HudController.setPicker(nil)
		if typeof(s.granted) == "number" and s.granted > 0 then
			HudController.showMessage(
				string.format("You got %s Cash to start!", HudView.short(s.granted)),
				"success",
				4
			)
		end
	end)
end

return PlotController
