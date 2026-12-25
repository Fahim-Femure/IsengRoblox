-- Writes what the server builds as a list of parts, to look at it without Roblox Studio:
--
--   lune run tools/look town.json            the town, the store, and one plot with every room open
--   lune run tools/look rooms.json rooms     only that plot, with the roofs and the fronts taken away
--   lune run tools/look rooms.json rooms arena     the same with better instruments, of this level
--
-- A picture of it (Blender 3.6 or later):
--   blender -b -P tools/look.py -- town.json picture.png  x y z  x y z     (camera, then what it looks at)
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Offline = require("../tests/lib/Offline")

local env = Offline.new()
local world = roblox.Instance.new("Folder")
world.Name = "World"
local onlyRooms = process.args[2] == "rooms"
if not onlyRooms then
	env.require("server/lib/Scenery").build(world)
	env.require("server/lib/StoreBuilder").build(world)
end

local Actions = env.require("shared/game/Actions")
local Admin = env.require("shared/admin/Admin")
local Schema = env.require("shared/save/Schema")
local Site = env.require("shared/plot/Site")
local PlotBuilder = env.require("server/lib/PlotBuilder")
local ctx = Actions.context()
for index = if onlyRooms then 1 else 0, if onlyRooms then 1 else 5 do
	local data = Schema.template()
	Actions.claim(data, ctx, index)
	local perks = {}
	if index == 1 then
		Admin.openRooms(data, ctx, true)
		Admin.furnish(data, ctx)
		Admin.collectAll(data, 100)
		local level = process.args[3]
		if level then
			local instruments = env.require("shared/config/instruments")
			for _, item in data.inventory.items do
				for _, better in instruments.list do
					local kind = instruments.kindOf[better.kind]
					if
						better.level == level
						and (kind.base == item.defId or better.kind == "mic" and item.defId == "mic_dynamic")
					then
						item.defId = better.id
						break
					end
				end
			end
		end
		data.cases = {
			owned = { forgefire = true, stormsplit = true, goldenhour = true },
			stage = { left = "forgefire", middle = "stormsplit", right = "goldenhour" },
			opened = 3,
		}
	elseif index == 4 then
		data.cash = 1e12
		for i, typeId in
			{
				"garage_booth",
				"garage_booth",
				"practice_room",
				"garage_booth",
				"band_room",
				"garage_booth",
				"recording_studio",
				"practice_room",
				"garage_booth",
				"pro_studio",
				"band_room",
			}
		do
			local wish = { x = 40 + (i * 97) % 250, z = 40 + (i * 61) % 80, r = (i % 4) * 90 }
			local spot = Site.nearest(typeId, wish, Site.list(data.studios))
			if spot then
				Actions.build(data, ctx, typeId, spot)
			end
		end
		Admin.furnish(data, ctx)
		perks = { vip = true, slot = true }
		data.cases = {
			owned = { sirencall = true, eclipse = true },
			stage = { left = "sirencall", middle = "eclipse" },
			opened = 2,
		}
	end
	if index == 1 or index == 4 then
		PlotBuilder.build(
			{ Name = "Owner" .. index, DisplayName = "Owner", UserId = index },
			index,
			data,
			ctx,
			world,
			perks
		)
	else
		PlotBuilder.buildVacant(index, world)
	end
end

-- What every screen draws for itself in the Encore Hall.
if not onlyRooms then
	local CaseHall, Cases = env.require("client/world/CaseHall"), env.require("shared/cases/Cases")
	local index = 0
	for _, podium in world:GetDescendants() do
		if podium.Name == "CasePodium" then
			index += 1
			local case = Cases.get(podium:GetAttribute("Case"))
			local at = podium.CFrame.Position + roblox.Vector3.new(0, podium.Size.X / 2 + 0.5, 0)
			CaseHall.draw(case.art, at, index, world)
		end
	end
end

if not onlyRooms then
	local StoreHall = env.require("client/world/StoreHall")
	for _, spot in StoreHall.spots() do
		StoreHall.draw(spot, world)
	end
end

-- People on every seat of the two plots, as plain dummies.
local Pose = env.require("client/world/Pose")
local Route = env.require("shared/clients/Route")
local plotConfig = env.require("shared/config/plot")
local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local BODY = {
	{ "Head", 0, 4.55, 1.05, 1.05, 1.05 },
	{ "UpperTorso", 0, 3.35, 1.9, 1.35, 0.95 },
	{ "LowerTorso", 0, 2.35, 1.9, 0.65, 0.95 },
	{ "LeftUpperArm", -1.45, 3.45, 0.85, 1, 0.85 },
	{ "LeftLowerArm", -1.45, 2.65, 0.8, 0.8, 0.8 },
	{ "LeftHand", -1.45, 2.1, 0.75, 0.4, 0.75 },
	{ "RightUpperArm", 1.45, 3.45, 0.85, 1, 0.85 },
	{ "RightLowerArm", 1.45, 2.65, 0.8, 0.8, 0.8 },
	{ "RightHand", 1.45, 2.1, 0.75, 0.4, 0.75 },
	{ "LeftUpperLeg", -0.5, 1.5, 0.9, 1.05, 0.9 },
	{ "LeftLowerLeg", -0.5, 0.62, 0.85, 0.75, 0.85 },
	{ "LeftFoot", -0.5, 0.13, 0.9, 0.26, 1.15 },
	{ "RightUpperLeg", 0.5, 1.5, 0.9, 1.05, 0.9 },
	{ "RightLowerLeg", 0.5, 0.62, 0.85, 0.75, 0.85 },
	{ "RightFoot", 0.5, 0.13, 0.9, 0.26, 1.15 },
	{ "Phone", 0.75, 1.7, 0.95, 0.52, 0.09, 0.64 },
}
local SHIRTS = { "#7A8FB5", "#C98E6B", "#5C8F6B", "#B5607A", "#4F4B57" }
local function dummy(at, seated, phase, shirt, photo)
	local joints = Pose.at(phase, seated, 3, false, nil, nil, photo)
	for _, b in BODY do
		if b[1] == "Phone" and not photo then
			continue
		end
		local p = roblox.Instance.new("Part")
		p.Name = "Dummy"
		p.Size = Vector3.new(b[4], b[5], b[6])
		p.CFrame = at * joints[b[1]] * CFrame.new(b[2], b[3], 0) * CFrame.Angles(b[7] or 0, 0, 0)
		p.Color = if b[1] == "Head" or string.find(b[1], "Hand")
			then Color3.fromHex("#E0AC84")
			elseif b[1] == "Phone" then Color3.fromHex("#1B1A1D")
			elseif string.find(b[1], "Leg") then Color3.fromHex("#3B4252")
			elseif string.find(b[1], "Foot") then Color3.fromHex("#2B2A2E")
			else Color3.fromHex(shirt)
		p.Parent = world
	end
end
for _, index in if onlyRooms then {} else { 1, 4 } do
	local frame = PlotBuilder.plotFrame(index)
	for place = 1, if index == 4 then 5 else 4 do
		for member = 1, if place % 2 == 1 then 4 else 1 do
			local p, look = Route.queue(place, member)
			local at = frame * Vector3.new(plotConfig.size[1] - p.x, PlotBuilder.GROUND, p.z)
			local way = frame:VectorToWorldSpace(Vector3.new(-look.x, 0, look.z))
			dummy(CFrame.lookAlong(at, way), 1, place * 1.7 + member * 0.61, SHIRTS[(place + member) % 5 + 1])
		end
	end
end

local OFF = { Roof = true, Front = true, StyleSign = true }
for _, studio in if onlyRooms then world:GetChildren()[1]:FindFirstChild("Studios"):GetChildren() else {} do
	for _, inst in studio:GetChildren() do
		if OFF[inst.Name] then
			inst:Destroy()
		end
	end
end
-- A mythical band on its way, and the people who came for it.
do
	local Fans = env.require("shared/clients/Fans")
	local frame = PlotBuilder.plotFrame(1)
	local data = Schema.template()
	Admin.openRooms(data, ctx, true)
	local blocks = Site.blocks(Site.list(data.studios))
	local station = Route.approach(1, 1)
	local way = Route.toPoint(station[1], Route.lounge, station, blocks)
	table.insert(way, 1, station[1])
	local function person(p, look, phase, photo)
		local at = frame * Vector3.new(plotConfig.size[1] - p.x, PlotBuilder.GROUND, p.z)
		local to = frame:VectorToWorldSpace(Vector3.new(-look.x, 0, look.z))
		dummy(CFrame.lookAlong(at, to), 0, phase, SHIRTS[math.floor(phase) % 5 + 1], photo)
	end
	for i, spot in Fans.spots(way, 10, blocks) do
		person(spot, spot.look, i * 1.3, 1)
	end
	for i = 0, 3 do
		person({ x = 120 - i * 4, z = -2.5 }, { x = 1, z = 0 }, 20 + i, nil)
	end
end

-- A plug in every second socket, with a bit of cable.
if onlyRooms then
	local CableMesh = env.require("client/world/CableMesh")
	local n = 0
	for _, port in world:GetDescendants() do
		local connector = nil
		if port:IsA("BasePart") and port:GetAttribute("PortId") then
			local def = ctx.catalog.devices[port.Parent.Parent and port.Parent:GetAttribute("DefId") or ""]
			for _, p in if def then def.ports else {} do
				connector = if p.id == port:GetAttribute("PortId") then p else connector
			end
		end
		if connector then
			n += 1
			if n % 2 == 0 then
				local out = port.CFrame.LookVector
				local plug = CableMesh.plug(connector.connector, connector.direction, world)
				local from = CableMesh.plugInto(plug, port.CFrame.Position, out)
				local points = {}
				for i = 0, 8 do
					local p = from + out * (i * 0.3) - Vector3.new(0, 0.02 * i * i, 0)
					table.insert(points, { x = p.X, y = math.max(0.75, p.Y), z = p.Z })
				end
				CableMesh.tube(world).draw(points, Color3.fromHex("#3A3632"), 0.085)
			end
		end
	end
end
-- Auras, as they are after a while.
do
	local show = roblox.Instance.new("Folder")
	show.Parent = world
	env.services.Workspace.CurrentCamera = nil
	local real = env.services.Workspace
	env.services.Workspace = show
	local Aura = env.require("client/world/Aura")
	for _, block in world:GetDescendants() do
		local grade = block.Name == "Pedestal" and block:GetAttribute("Grade")
		if grade then
			local aura = Aura.new(block, grade)
			aura.update(20)
			aura.update(33.3)
		end
	end
	local CaseAura = env.require("client/world/CaseAura")
	for _, spot in world:GetDescendants() do
		local itemId = spot.Name == "EncoreSpot" and spot:GetAttribute("Encore")
		if itemId then
			local aura = CaseAura.new(spot.CFrame * CFrame.new(0, spot.Size.Y / 2, 0), itemId, show)
			aura.update(20)
			aura.update(33.3)
		end
	end
	env.services.Workspace = real
end
local parts = Offline.parts(world)
for _, t in env.terrain do
	if t.material ~= "Air" then
		table.insert(parts, {
			name = "Terrain",
			group = "Terrain",
			shape = t.shape,
			size = { t.size.X, t.size.Y, t.size.Z },
			at = { t.cf:GetComponents() },
			color = { 0.42, 0.6, 0.33 },
			material = t.material,
			clear = 0,
			solid = true,
		})
	end
end
fs.writeFile(process.args[1] or "town.json", serde.encode("json", parts))
print(#parts .. " parts")
