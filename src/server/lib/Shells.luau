--!strict
-- The studios themselves: floor, walls, and the partition of a control room.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local Layout = require(Shared:WaitForChild("studio"):WaitForChild("Layout") :: ModuleScript) :: any

local AssetLibrary = require(script.Parent:WaitForChild("AssetLibrary") :: ModuleScript) :: any
local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any

local boardText, boxIn, hide, label = Blocks.boardText, Blocks.boxIn, Blocks.hide, Blocks.label
local hex = Color3.fromHex
local CREAM, GLASS = hex("#FAF6EF"), hex("#A9D3DC")
local GROUND, FLOOR_TOP = Blocks.GROUND, Blocks.FLOOR_TOP
local WALL_HEIGHT, LOW_WALL = 9, 3
local DOOR_WIDTH, WALL_THICK = Layout.DOOR_WIDTH, Layout.WALL

local Shells = {}

Shells.TOP = GROUND + WALL_HEIGHT -- of the front

-- Floor, walls and the low glazed front (D25). Built once; only the items inside change.
local function buildShell(sframe: CFrame, studio: any, folder: Instance)
	local place = plotConfig.studios[studio.typeId]
	local w, d = studio.size[1], studio.size[2]
	local wall, trim = hex(place.wall), hex(place.trim)
	local floor = boxIn(sframe, "StudioFloor", 0, GROUND, 0, w, FLOOR_TOP - 0.01, d, hex(place.floor), folder)
	floor:SetAttribute("StudioId", studio.id)
	label(floor, studio.displayName, 15, 2, 150) -- clear of the sign over the door
	local top = GROUND + WALL_HEIGHT
	local walls = {
		boxIn(sframe, "WallBack", 0, GROUND, d - WALL_THICK, w, top, d, wall, folder),
		boxIn(sframe, "WallLeft", 0, GROUND, 0, WALL_THICK, top, d, wall, folder),
		boxIn(sframe, "WallRight", w - WALL_THICK, GROUND, 0, w, top, d, wall, folder),
	}

	-- Modules are 4 wide; a wall module's face is its front (-Z) and it is 0.4 thick around z = 0.
	local shell = Instance.new("Folder")
	shell.Name = "Shell"
	local complete = true
	local function module(name: string, cf: CFrame)
		if not AssetLibrary.clone(name, sframe * cf, nil, shell) then
			complete = false
		end
	end
	for x = 2, w - 2, 4 do
		module(place.wallAsset, CFrame.new(x, GROUND, d - 0.2))
		for z = 2, d - 2, 4 do
			module(place.floorAsset, CFrame.new(x, FLOOR_TOP, z))
		end
	end
	for z = 2, d - 2, 4 do
		module(place.wallAsset, CFrame.new(0.2, GROUND, z) * CFrame.Angles(0, -math.pi / 2, 0))
		module(place.wallAsset, CFrame.new(w - 0.2, GROUND, z) * CFrame.Angles(0, math.pi / 2, 0))
	end
	for i = 1, place.panels do
		module("SM_AcousticPanel", CFrame.new(w * i / (place.panels + 1), GROUND + 5.2, d - 0.45))
	end
	if complete then
		for _, p in walls do
			hide(p)
		end
	elseif place.ribs then
		-- No modules yet: sheets between ribs, and the panels against the blocks.
		local rib = hex(place.ribs)
		for x = 4, w - 4, 4 do
			boxIn(sframe, "Rib", x - 0.15, GROUND, d - WALL_THICK - 0.12, x + 0.15, top, d - 0.3, rib, shell)
		end
		for z = 4, d - 4, 4 do
			boxIn(sframe, "Rib", 0.3, GROUND, z - 0.15, WALL_THICK + 0.12, top, z + 0.15, rib, shell)
			boxIn(sframe, "Rib", w - WALL_THICK - 0.12, GROUND, z - 0.15, w - 0.3, top, z + 0.15, rib, shell)
		end
	end
	shell.Parent = folder

	-- Front: low wall, sill, mullions and top rail on both sides of the door gap (MAP.md §7.3).
	local doorX0, doorX1 = w / 2 - DOOR_WIDTH / 2, w / 2 + DOOR_WIDTH / 2
	local low = GROUND + LOW_WALL
	for _, span in { { WALL_THICK, doorX0 }, { doorX1, w - WALL_THICK } } do
		local a, b = span[1], span[2]
		boxIn(sframe, "WallFront", a, GROUND, 0, b, low, WALL_THICK, wall, folder)
		boxIn(sframe, "Sill", a, low, -0.1, b, low + 0.25, WALL_THICK + 0.1, trim, folder)
		boxIn(sframe, "TopRail", a, top - 0.4, 0.1, b, top, 0.5, trim, folder)
		for x = a + 3, b - 2, 4 do
			boxIn(sframe, "Mullion", x - 0.15, low + 0.25, 0.15, x + 0.15, top - 0.4, 0.45, trim, folder)
		end
	end
	for _, x in { doorX0, doorX1 - 0.4 } do
		boxIn(sframe, "DoorPost", x, GROUND, 0, x + 0.4, top, WALL_THICK, trim, folder)
	end
end

-- The partition of a control room (D44): low walls with glass over them, open in the middle. The camera
-- looks in from the street side, so it stays low and clear.
local PARTITION_LOW, PARTITION_TOP = 2.2, 6.5
local function buildPartition(sframe: CFrame, studio: any, folder: Instance)
	if not studio.walls then
		return
	end
	local place = plotConfig.studios[studio.typeId]
	local w = studio.size[1]
	local wall, trim = hex(place.wall), hex(place.trim)
	for i, box in studio.walls do
		local x0, x1, z0, z1 = w - box[3], w - box[1], box[2], box[4]
		local y0, y1, y2 = FLOOR_TOP, GROUND + PARTITION_LOW, GROUND + PARTITION_TOP
		boxIn(sframe, "ControlWall", x0, y0, z0, x1, y1, z1, wall, folder)
		boxIn(sframe, "ControlSill", x0, y1, z0 - 0.1, x1, y1 + 0.2, z1 + 0.1, trim, folder)
		local glass = boxIn(sframe, "ControlGlass", x0, y1 + 0.2, z0 + 0.15, x1, y2, z1 - 0.15, GLASS, folder)
		glass.Transparency = 0.75
		glass.CanQuery = false
		glass.CastShadow = false
		for _, x in { x0, x1 - 0.3 } do
			boxIn(sframe, "ControlPost", x, y1, z0, x + 0.3, y2, z1, trim, folder)
		end
		if i == 1 then
			local middle = (x0 + x1) / 2
			local sign = boxIn(
				sframe,
				"ControlSign",
				middle - 3,
				y0 + 0.4,
				z0 - 0.08,
				middle + 3,
				y1 - 0.3,
				z0,
				trim,
				folder
			)
			boardText(sign, "CONTROL ROOM", CREAM)
		end
	end
	local floor = boxIn(
		sframe,
		"ControlFloor",
		0.6,
		FLOOR_TOP - 0.01,
		0.6,
		w - 0.6,
		FLOOR_TOP + 0.02,
		studio.control,
		trim,
		folder
	)
	floor.CanCollide = false
	floor.CanQuery = false
	floor.Transparency = 0.45
end

-- `sframe`: x from the right wall as seen from in front of the door, z from the front (PlotBuilder).
function Shells.build(sframe: CFrame, studio: any, folder: Instance)
	buildShell(sframe, studio, folder)
	buildPartition(sframe, studio, folder)
end

return Shells
