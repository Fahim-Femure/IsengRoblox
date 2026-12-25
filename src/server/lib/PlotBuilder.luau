--!strict
-- Builds one player's plot from config (MAP.md §8, D25, D27 K6, D35, D54): the land and the yard (lib/Yard), the
-- Green Room (lib/Lounge), the studios wherever their owner put them (lib/Shells) with the gear in them (lib/Gear),
-- and the pedestals along the street. Also the empty plots nobody has claimed.
-- Blocks carry collision, taps and reach; the imported models are laid over them (D31). Without
-- the Assets folder the blocks stay visible as a greybox.
--
-- Plot frame: origin at the street edge, +Z away from the street. Models face the street (-Z); placed
-- gear faces the way its owner turned it (D36), with its ports in front.
-- A plot is made of sections, each a folder with a `Sign` that says what it shows. Building again only touches the
-- sections whose sign has changed; what is new carries `Born`, the server time, and is put together on every
-- screen (client/world/Assemble).
-- Attributes for the client: ports carry StudioId/DeviceId/PortId, placed items StudioId/ItemId; the
-- plot folder carries OwnerUserId.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = Shared:WaitForChild("config")
local plotConfig = require(config:WaitForChild("plot") :: ModuleScript) :: any
local economy = require(config:WaitForChild("economy") :: ModuleScript) :: any
local studioFolder = Shared:WaitForChild("studio")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Assembly = require(Shared:WaitForChild("plot"):WaitForChild("Assembly") :: ModuleScript) :: any
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local Cases = require(Shared:WaitForChild("cases"):WaitForChild("Cases") :: ModuleScript) :: any
local City = require(Shared:WaitForChild("city"):WaitForChild("City") :: ModuleScript) :: any
local Collection =
	require(Shared:WaitForChild("collection"):WaitForChild("Collection") :: ModuleScript) :: any
local Income = require(Shared:WaitForChild("clients"):WaitForChild("Income") :: ModuleScript) :: any
local Inventory = require(studioFolder:WaitForChild("Inventory") :: ModuleScript) :: any
local Layout = require(studioFolder:WaitForChild("Layout") :: ModuleScript) :: any
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Robux = require(Shared:WaitForChild("robux"):WaitForChild("Robux") :: ModuleScript) :: any
local Site = require(Shared:WaitForChild("plot"):WaitForChild("Site") :: ModuleScript) :: any
local Studios = require(studioFolder:WaitForChild("Studios") :: ModuleScript) :: any
local Style = require(Shared:WaitForChild("clients"):WaitForChild("Style") :: ModuleScript) :: any
local AssetLibrary = require(script.Parent:WaitForChild("AssetLibrary") :: ModuleScript) :: any
local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local Gear = require(script.Parent:WaitForChild("Gear") :: ModuleScript) :: any
local EncoreStage = require(script.Parent:WaitForChild("EncoreStage") :: ModuleScript) :: any
local GradeTag = require(script.Parent:WaitForChild("GradeTag") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any
local Lounge = require(script.Parent:WaitForChild("Lounge") :: ModuleScript) :: any
local Park = require(script.Parent:WaitForChild("Park") :: ModuleScript) :: any
local Props = require(script.Parent:WaitForChild("Props") :: ModuleScript) :: any
local Shells = require(script.Parent:WaitForChild("Shells") :: ModuleScript) :: any
local VipTag = require(script.Parent:WaitForChild("VipTag") :: ModuleScript) :: any
local Yard = require(script.Parent:WaitForChild("Yard") :: ModuleScript) :: any

local boardText, boxIn, hideIf, label, part =
	Blocks.boardText, Blocks.boxIn, Blocks.hideIf, Blocks.label, Blocks.part
local plotBox, plotPoint = Blocks.plotBox, Blocks.plotPoint

local STREET_HALF = plotConfig.street.half -- the boulevard is centred on world z = 0
local GROUND, FLOOR_TOP = Blocks.GROUND, Blocks.FLOOR_TOP
local PLOT_W = plotConfig.size[1]

local PlotBuilder = {}
PlotBuilder.GROUND = GROUND
PlotBuilder.FLOOR_TOP = FLOOR_TOP
PlotBuilder.LOBBY_TOP = GROUND + 0.25

local hex = Color3.fromHex
local CHALK, CHARCOAL = hex("#FAF6EF"), hex("#2B2A2E")

function PlotBuilder.portKey(studioId: string, deviceId: string, portId: string): string
	return studioId .. "/" .. deviceId .. "/" .. portId
end

-- World frame of plot `index` (0-based): 3 plots north of the street facing south, 3 south facing north.
function PlotBuilder.plotFrame(index: number): CFrame
	local w, gap = plotConfig.size[1], plotConfig.plotGap
	local col = index % 3
	local rowWidth = 3 * w + 2 * gap
	local x0 = col * (w + gap) - rowWidth / 2
	if index < 3 then
		return CFrame.new(x0, 0, STREET_HALF)
	end
	return CFrame.new(x0 + w, 0, -STREET_HALF) * CFrame.Angles(0, math.pi, 0)
end

-- Players start on the street, not on the place's own spawn plate. Once per server.
function PlotBuilder.hideSpawnPlate()
	-- New players arrive on the street: keep the place's spawn point, but not its big plate.
	for _, inst in Workspace:GetDescendants() do
		if inst:IsA("SpawnLocation") then
			inst.Transparency = 1
			inst.CanCollide = false
			for _, face in inst:GetChildren() do
				if face:IsA("Decal") then
					face.Transparency = 1
				end
			end
		end
	end
end

-- A plot nobody owns yet: a park behind a low fence, with a sign (D35, D53). The folder's attributes
-- tell the client's plot picker where it is; parts far away may not have streamed in.
function PlotBuilder.buildVacant(index: number, parent: Instance): Folder
	local frame = PlotBuilder.plotFrame(index)
	local w, depth = plotConfig.size[1], plotConfig.size[2]
	local g = GROUND
	local folder = Instance.new("Folder")
	folder.Name = "Vacant_" .. index
	folder:SetAttribute("Index", index)
	folder:SetAttribute("Center", frame * CFrame.new(w / 2, g, depth / 2))
	folder:SetAttribute("Size", Vector3.new(w, 0, depth))
	-- The lawn itself lies under all plots, taken or not (lib/Scenery).
	local at, middle = frame * CFrame.new(w, g, 0), w / 2
	Park.free(at, w, index, folder)
	local fence = Kit.at(at, folder, "FenceFader")
	Props.faders(fence, 0, middle - 14, 1.15)
	Props.faders(fence, middle + 14, w, 1.15)
	Props.board(Kit.at(at, folder, "SignBoard"), middle, 12, "FREE PLOT " .. index + 1).Name = "Sign"
	folder.Parent = parent
	return folder
end

-- Studios -----------------------------------------------------------------------

-- Frame of a studio (plot/Site): x from its right wall as seen from in front of the door, z from its front.
function PlotBuilder.studioFrame(frame: CFrame, site: any): CFrame
	return frame
		* CFrame.new(PLOT_W - site.x, 0, site.z)
		* CFrame.Angles(0, math.rad(site.r), 0)
		* CFrame.new(-site.w / 2, 0, -site.d / 2)
end

-- Just inside a studio's door, looking in. The floor there is always free (studio/Layout).
function PlotBuilder.doorway(index: number, site: any): CFrame
	local frame = PlotBuilder.plotFrame(index)
	local door = Site.toPlot(site, { x = site.w / 2, z = Layout.DOOR_DEPTH / 2 })
	return CFrame.lookAt(
		plotPoint(frame, door.x, 4, door.z).Position,
		plotPoint(frame, site.x, 4, site.z).Position
	)
end

-- In front of a studio's door, looking at it.
function PlotBuilder.doorstep(index: number, site: any): CFrame
	local frame = PlotBuilder.plotFrame(index)
	local out = Site.outside(site)
	return CFrame.lookAt(
		plotPoint(frame, out.x, 4, out.z).Position,
		plotPoint(frame, site.x, 4, site.z).Position
	)
end

-- Where things go that are taken away: every screen lets them sink into the ground (client/world/Assemble).
function PlotBuilder.leaving(parent: Instance): Instance
	local folder = parent:FindFirstChild("Leaving")
	if not folder then
		local created = Instance.new("Folder")
		created.Name = "Leaving"
		created.Parent = parent
		return created
	end
	return folder
end

function PlotBuilder.dismiss(inst: Instance, parent: Instance)
	inst.Parent = PlotBuilder.leaving(parent)
	Debris:AddItem(inst, Assembly.LEAVE_SECONDS)
end

-- The number on the plate of a display model. `size` and `at`: of the plate, as the model has it at scale 1.
local function numberPlate(
	base: CFrame,
	scale: number,
	size: Vector3,
	at: Vector3,
	text: string,
	parent: Instance
)
	local plate = part("NumberPlate", size * scale, base * CFrame.new(at * scale), hex("#C9CDD2"), parent)
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CastShadow = false
	boardText(plate, text).PixelsPerStud = 160
end

-- The pedestals along the street and the pool between the paths, each with the piece of band gear its owner
-- shows there (collection/Collection). Only what changed is built again.
-- `quiet`: with everything else, for somebody who comes back.
local function buildDisplays(frame: CFrame, data: any, plot: Instance, parent: Instance, quiet: boolean)
	local folder = plot:FindFirstChild("Displays")
	if not folder then
		local created = Instance.new("Folder")
		created.Name = "Displays"
		created.Parent = plot
		folder = created
	end
	local ped, pool = plotConfig.pedestals, plotConfig.zones.mythicSlot
	for slot = 1, Collection.POOL do
		local key = data.collection.shown[tostring(slot)] or ""
		local name = "Slot" .. slot
		local old = (folder :: Instance):FindFirstChild(name)
		if old and old:GetAttribute("Shows") == key then
			continue
		elseif old then
			PlotBuilder.dismiss(old, parent)
		end
		local group = Instance.new("Folder")
		group.Name = name
		group:SetAttribute("Shows", key)
		local item = data.collection.items[key]
		local grade = if item then Bands.gradeOf(item.band) else nil
		local isPool = slot == Collection.POOL
		local x = if isPool then pool.position[1] + pool.size[1] / 2 else ped.x[slot]
		local z = if isPool then pool.position[2] + pool.size[2] / 2 else ped.z
		local block: Part
		if isPool then
			local w, d = pool.size[1] / 2 - 1, pool.size[2] / 2 - 1
			block = plotBox(frame, "Pedestal", x - w, GROUND, z - d, x + w, GROUND + 0.4, z + d, CHALK, group)
		else
			local r = 1.3 * ped.scale
			block = plotBox(
				frame,
				"Pedestal",
				x - r,
				GROUND,
				z - r,
				x + r,
				GROUND + 1.1 * ped.scale,
				z + r,
				CHARCOAL,
				group
			)
		end
		block:SetAttribute("Slot", slot)
		local base = plotPoint(frame, x, GROUND + (if isPool then 0.4 else 0), z)
		local scale = if isPool then pool.scale else ped.scale
		if grade then
			block:SetAttribute("Grade", grade.id) -- for its aura (client/world/Aura)
			local model = AssetLibrary.clone(Bands.displayOf(item.band), base, scale, group)
			if not isPool then
				hideIf(model, { block })
			end
			local top = if isPool then 5.7 else 4.8
			local text = string.format("#%03d / %d", item.serial, grade.supply)
			if isPool then
				numberPlate(
					base,
					scale,
					Vector3.new(0.9, 0.24, 0.02),
					Vector3.new(0, 0.24, -1.715),
					text,
					group
				)
			else
				numberPlate(
					base,
					scale,
					Vector3.new(0.84, 0.3, 0.02),
					Vector3.new(0, 0.45, -1.33),
					text,
					group
				)
			end
			GradeTag.add(
				block,
				grade,
				Bands.gearName(item.band),
				text,
				top * scale + 1.4 - block.Size.Y / 2,
				70
			)
		elseif isPool then
			label(block, "Mythic display", 2, 1, 60)
		else
			hideIf(AssetLibrary.clone(ped.asset, base, scale, group), { block })
		end
		if not quiet then
			group:SetAttribute("Born", Workspace:GetServerTimeNow())
		end
		group.Parent = folder
	end
end

-- Builds again what stands in front of the plot of `owner`, and nothing else.
function PlotBuilder.refreshDisplays(owner: Player, index: number, data: any, parent: Instance)
	local plot = parent:FindFirstChild(tostring(owner.UserId))
	if plot then
		buildDisplays(PlotBuilder.plotFrame(index), data, plot, parent, false)
	end
end

-- The plot, section by section -----------------------------------------------------

-- `quiet`: it all comes at once with its owner, so nothing is new. `parent`: the folder of all plots.
type Making = { folder: Folder, quiet: boolean, frame: CFrame, parent: Instance }

-- What is put up on a plot that stands already is new to everybody who sees it.
local function born(making: Making, inst: Instance)
	if not making.quiet then
		inst:SetAttribute("Born", Workspace:GetServerTimeNow())
	end
end

-- Takes a section down. The gear of a studio does not go with it: it stands somewhere else, or is put away.
local function dismiss(making: Making, inst: Instance)
	local items = inst:FindFirstChild("Items")
	if items then
		items:Destroy()
	end
	if making.quiet then
		inst:Destroy()
	else
		PlotBuilder.dismiss(inst, making.parent)
	end
end

-- The section `name`, built again if it does not show `sign` yet.
local function section(
	making: Making,
	parent: Instance,
	name: string,
	sign: string,
	make: (Folder) -> ()
): Folder
	local old = parent:FindFirstChild(name)
	if old and old:GetAttribute("Sign") == sign then
		return old :: Folder
	elseif old then
		dismiss(making, old)
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder:SetAttribute("Sign", sign)
	make(folder)
	born(making, folder)
	folder.Parent = parent
	return folder
end

-- Takes down the children of `parent` that are not in `names`.
local function keepOnly(making: Making, parent: Instance, names: { [string]: boolean })
	for _, child in parent:GetChildren() do
		if not names[child.Name] then
			dismiss(making, child)
		end
	end
end

local function holder(parent: Instance, name: string): Instance
	local found = parent:FindFirstChild(name)
	if not found then
		local created = Instance.new("Folder")
		created.Name = name
		created.Parent = parent
		return created
	end
	return found
end

local function buildYard(making: Making, owner: Player, data: any, perks: { [string]: boolean })
	local frame, plot = making.frame, making.folder
	local city, vip = City.get(data.city.id), perks.vip == true
	local accent = hex(city.accent)
	local look = city.id .. (if vip then " vip" else "")
	local names = { Studios = true, Displays = true, Lawn = true }
	local function put(name: string, sign: string, make: (Folder) -> ())
		names[name] = true
		section(making, plot, name, sign, make)
	end
	put("Ground", "", function(folder)
		Yard.ground(frame, folder)
	end)
	put("FrontYard", look, function(folder)
		Yard.front(frame, owner.DisplayName, city, vip, folder)
		Yard.buildTable(frame, accent, folder)
	end)
	local lobby = Actions.hasLobby(data)
	if lobby then
		put("Lobby", look, function(folder)
			Yard.lobby(frame, accent, if vip then VipTag.GOLD else accent, folder)
		end)
	end
	if lobby or data.city.moves > 0 then
		put("CityBoards", look .. (if lobby then " lobby" else ""), function(folder)
			Yard.cityBoard(frame, city, lobby, folder)
		end)
	end
	if Cases.hasAny(data.cases) then
		put("EncoreStage", EncoreStage.sign(data.cases), function(folder)
			EncoreStage.build(frame, data.cases, folder)
		end)
	end
	-- One place more than the line is long, for a special band.
	local places = economy.queue.maxSize + 1 + Robux.places(perks)
	put("GreenRoom", look .. " " .. places, function(folder)
		Lounge.build(frame, GROUND, places, accent, vip, folder)
	end)
	keepOnly(making, plot, names)
end

-- The paths to the studios, and the gardens and trees where there is room.
-- `accent`: of the owner's city.
local function buildLawn(making: Making, sites: { any }, accent: string)
	local lawn = holder(making.folder, "Lawn")
	local names: { [string]: boolean } = {}
	local blocks, ways = Site.blocks(sites), {}
	for _, site in sites do
		local way = Yard.way(site, blocks)
		ways[site.id] = way
		local parts = { string.format("%d %d %d", site.x, site.z, site.r) }
		for _, p in way do
			table.insert(parts, string.format("%.1f %.1f", p.x, p.z))
		end
		local name = "Path_" .. site.id
		names[name] = true
		section(making, lawn, name, table.concat(parts, ","), function(folder)
			Yard.path(making.frame, site, way, folder)
		end)
	end
	for i = 1, Yard.GARDENS do
		if Yard.gardenHasRoom(i, sites, ways) then
			names["Garden_" .. i] = true
			section(making, lawn, "Garden_" .. i, accent, function(folder)
				Yard.garden(making.frame, i, hex(accent), folder)
			end)
		end
	end
	for i = 1, Yard.SPOTS do
		if Yard.hasRoom(i, sites, ways) then
			names["Tree_" .. i] = true
			section(making, lawn, "Tree_" .. i, "", function(folder)
				Yard.tree(making.frame, i, folder)
			end)
		end
	end
	keepOnly(making, lawn, names)
end

-- Over the door, once styles are open: what the studio is known for, or that the owner can choose.
local function buildStyleSign(
	making: Making,
	sframe: CFrame,
	studio: any,
	data: any,
	ctx: any,
	folder: Instance
)
	if not Actions.stylesOpen(data, ctx) then
		return
	end
	local style = Style.get(Actions.styleOf(data, studio.id))
	local value = if style then style.id else "none"
	local old = folder:FindFirstChild("StyleSign")
	if old then
		if old:GetAttribute("Style") == value then
			return
		end
		dismiss(making, old)
	end
	local middle, at = studio.size[1] / 2, Shells.SIGN
	local face = if style then hex(style.accent) else CHALK
	local board = boxIn(
		sframe,
		"StyleSign",
		middle - 4.4,
		at.low,
		at.front,
		middle + 4.4,
		at.high,
		at.back,
		face,
		folder
	)
	board.CanCollide = false
	born(making, board)
	board:SetAttribute("Style", value)
	board:SetAttribute("StudioId", studio.id)
	boardText(board, if style then string.upper(style.displayName) else "PICK A STYLE")
end

-- What a studio earns with what stands in it, over its roof.
local EARNS, IDLE = hex("#FFD27A"), hex("#C4BEB6")
local function writeIncome(studio: Instance, data: any, ctx: any, perks: { [string]: boolean })
	local floor = studio:FindFirstChild("StudioFloor")
	local gui = floor and floor:FindFirstChild("Income")
	local words = gui and gui:FindFirstChildOfClass("TextLabel")
	if words then
		local rate = Income.of(data, ctx, studio.Name, perks)
		local text = if rate > 0 then "+" .. Money.rate(rate) .. " Cash/s" else "No income yet"
		if words.Text ~= text then
			words.Text = text
			words.TextColor3 = if rate > 0 then EARNS else IDLE
		end
	end
end

-- The same for all studios of a player, when something else than the plot has changed (PlotService).
function PlotBuilder.refreshIncome(
	owner: Player,
	data: any,
	ctx: any,
	parent: Instance,
	perks: { [string]: boolean }
)
	local plot = parent:FindFirstChild(tostring(owner.UserId))
	local studios = plot and plot:FindFirstChild("Studios")
	for _, studio in if studios then studios:GetChildren() else {} do
		if data.studios[studio.Name] then
			writeIncome(studio, data, ctx, perks)
		end
	end
end

local function buildStudios(making: Making, data: any, ctx: any, sites: { any }, perks: { [string]: boolean })
	local studios = holder(making.folder, "Studios")
	local names: { [string]: boolean } = {}
	for _, site in sites do
		local studio = Studios.def(site.id)
		local sframe = PlotBuilder.studioFrame(making.frame, site)
		names[site.id] = true
		local folder = section(
			making,
			studios,
			site.id,
			string.format("%d %d %d", site.x, site.z, site.r),
			function(new)
				new:SetAttribute("StudioId", site.id)
				new:SetAttribute("Kind", studio.typeId)
				Shells.build(sframe, studio, new)
			end
		)
		buildStyleSign(making, sframe, studio, data, ctx, folder)
		writeIncome(folder, data, ctx, perks)
		local placed = Inventory.placedIn(data.inventory, site.id)
		local isNew = folder:FindFirstChild("Items") == nil -- then the gear comes with the room
		Gear.update(sframe, studio, placed, ctx.catalog.devices, holder(folder, "Items"), function(model)
			if not isNew then
				born(making, model)
			end
		end, function(model)
			dismiss(making, model)
		end)
	end
	keepOnly(making, studios, names)
end

export type Built = {
	folder: Folder,
	spawnCFrame: CFrame,
}

-- Builds or updates the plot of `owner` in `parent`. `perks`: the passes the owner has now (config/robux).
function PlotBuilder.build(
	owner: Player,
	index: number,
	data: any,
	ctx: any,
	parent: Instance,
	perks: { [string]: boolean }
): Built
	local frame = PlotBuilder.plotFrame(index)
	local plot = parent:FindFirstChild(tostring(owner.UserId))
	if plot and plot:GetAttribute("PlotIndex") ~= index then
		plot:Destroy()
		plot = nil
	end
	local isNew = plot == nil
	if not plot then
		local created = Instance.new("Folder")
		created.Name = tostring(owner.UserId)
		created:SetAttribute("OwnerUserId", owner.UserId)
		created:SetAttribute("PlotIndex", index)
		plot = created
	end
	local sites = Site.list(data.studios)
	-- Somebody who takes their first plot sees it grow; whoever comes back finds everything as they left it.
	local making: Making = {
		folder = plot :: Folder,
		quiet = isNew and #sites > 0,
		frame = frame,
		parent = parent,
	}
	buildYard(making, owner, data, perks)
	buildLawn(making, sites, City.get(data.city.id).accent)
	buildStudios(making, data, ctx, sites, perks)
	buildDisplays(frame, data, plot :: Instance, parent, making.quiet)
	making.folder.Parent = parent

	local sp = plotConfig.zones.spawn
	local x, z = sp.position[1] + sp.size[1] / 2, sp.position[2] + sp.size[2] / 2
	-- Facing the first studio, or the land it will stand on.
	local first = sites[1] or plotConfig.usual.garage_booth
	local spawnCFrame =
		CFrame.lookAt(plotPoint(frame, x, 4, z).Position, plotPoint(frame, first.x, 4, first.z).Position)
	return { folder = making.folder, spawnCFrame = spawnCFrame }
end

return PlotBuilder
