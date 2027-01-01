-- The special bands out of plain parts (D75, D76): everybody is there, stands on the ground and can move; what parts do by
-- themselves is understood; a higher grade has more to show; and the game puts all of it in place.
local roblox = require("@lune/roblox")

local Offline = require("./lib/Offline")
local UiModels = require("../src/shared/ui/UiModels")
local archetypes = require("../src/shared/config/archetypes")
local config = require("../src/shared/config/bands")
local npcs = require("../src/shared/config/npcs")
local staff = require("../src/shared/config/staff")

local CFrame, Color3, Vector3 = roblox.CFrame, roblox.Color3, roblox.Vector3
-- As in art/bands/build.py: how many parts a figure, its gear and the display may have, and how high and wide that is.
local MOST = {
	rare = { person = 136, gear = 90, display = 136, high = 5, wide = 3.6 },
	epic = { person = 180, gear = 110, display = 170, high = 5, wide = 3.6 },
	legendary = { person = 200, gear = 150, display = 230, high = 5, wide = 4 },
	mythical = { person = 252, gear = 170, display = 300, high = 6, wide = 4 }, -- it stands on the pool
}
-- How many numbers each thing takes that a part does by itself (client/world/Live).
local NUMBERS = {
	spin = 7,
	swing = { 8, 9 },
	bob = { 4, 5 },
	hang = 3,
	blink = 1,
	glow = 2,
	window = 3,
	smoke = { 1, 2 },
	spark = 2,
}

local env = Offline.new()
local BandArt = env.require("shared/ui/BandArt")
local Live = env.require("client/world/Live")
local Neon = env.require("shared/ui/Neon")
local Pose = env.require("client/world/Pose")

local gradeById = {}
for _, grade in config.grades do
	gradeById[grade.id] = grade
end

local function personOf(band, member)
	return "CH_" .. band.model .. "_" .. member.name
end

local function eachPerson(call)
	for _, band in config.list do
		for _, member in band.members do
			call(personOf(band, member), band, member)
		end
	end
end

local function nearly(a, b): boolean
	return math.abs(a - b) < 1e-3
end

local function same(a, b): boolean
	return (a.Position - b.Position).Magnitude < 1e-3
		and a.LookVector:Dot(b.LookVector) > 0.9999
		and a.UpVector:Dot(b.UpVector) > 0.9999
end

-- The lowest and the highest point of a part.
local WEDGE = { { -1, -1, -1 }, { 1, -1, -1 }, { -1, -1, 1 }, { 1, -1, 1 }, { -1, 1, 1 }, { 1, 1, 1 } }
local CORNER = { { -1, -1, -1 }, { 1, -1, -1 }, { -1, -1, 1 }, { 1, -1, 1 }, { 1, 1, -1 } }
local function heights(part): (number, number)
	local cf, h = part.CFrame, part.Size / 2
	local x, y, z = cf.XVector.Y * h.X, cf.YVector.Y * h.Y, cf.ZVector.Y * h.Z
	local middle = cf.Position.Y
	local points = if part:IsA("WedgePart") then WEDGE elseif part:IsA("CornerWedgePart") then CORNER else nil
	if points then
		local low, high = 1e9, -1e9
		for _, p in points do
			local at = middle + p[1] * x + p[2] * y + p[3] * z
			low, high = math.min(low, at), math.max(high, at)
		end
		return low, high
	end
	local far = math.abs(x) + math.abs(y) + math.abs(z)
	if part:FindFirstChildOfClass("SpecialMesh") or part.Shape.Name == "Ball" then
		far = math.sqrt(x * x + y * y + z * z)
	elseif part.Shape.Name == "Cylinder" then
		far = math.abs(x) + math.sqrt(y * y + z * z)
	end
	return middle - far, middle + far
end

return function(T)
	T.describe("Bands out of plain parts", function()
		T.it("all of them, with everybody, their gear and its display", function()
			T.eq(#config.list, 23)
			local people = 0
			for _, band in config.list do
				T.truthy(BandArt.has(band.item.asset), band.item.asset)
				T.truthy(BandArt.has("SM_Display_" .. band.model), band.id)
			end
			eachPerson(function(name)
				people += 1
				T.truthy(BandArt.has(name), name)
				T.truthy(#BandArt.read(name).groups > 10, name)
			end)
			T.eq(people, 74)
			T.falsy(BandArt.has("CH_c01_Ava"), "ordinary clients are imported")
		end)

		T.it("nobody has the name of somebody else in town", function()
			local taken = {}
			for _, npc in npcs do
				taken[npc.name] = npc.id
			end
			for _, person in staff do
				taken[person.npc.name] = person.id
			end
			-- There are two of these since M3: one is a client, one plays in a band.
			for name, id in { Otis = "c44", Remy = "c51" } do
				T.eq(taken[name], id)
				taken[name] = nil
			end
			eachPerson(function(_, band, member)
				T.falsy(taken[member.name], member.name .. " is also in " .. tostring(taken[member.name]))
				taken[member.name] = band.id
			end)
		end)

		T.it("every part belongs to a limb that moves, and there are not too many", function()
			local limbs = Pose.at(0, 0, 0, false, nil, nil, 0)
			eachPerson(function(name, band)
				local model = BandArt.model(name)
				local parts = model:GetChildren()
				T.truthy(#parts <= MOST[band.grade].person, name .. ": " .. #parts)
				T.eq(model:GetAttribute(BandArt.COUNT), #parts, name)
				for _, part in parts do
					local limb = string.sub(part.Name, #name + 2)
					T.truthy(limb ~= "Phone" and limbs[limb], part.Name)
					T.truthy(part.Anchored and not part.CanCollide and not part.CanQuery, part.Name)
				end
			end)
		end)

		T.it("the first part of a head is the face: a list shows what is around it", function()
			eachPerson(function(name)
				local model = BandArt.model(name, "bust")
				local head, chest =
					model:FindFirstChild(name .. "_Head"), model:FindFirstChild(name .. "_UpperTorso")
				T.truthy(head and head.Size.X > 1.1 and head.Size.Y > 0.5, name)
				T.truthy(chest and chest.CFrame.Position.Y < head.CFrame.Position.Y, name)
				T.eq(model:FindFirstChild(name .. "_LeftHand"), nil, "a bust has no hands")
			end)
		end)

		T.it("what glows is seen in the colour it was given", function()
			local function near(wanted, r, g, b, off)
				local c = Neon.color(Color3.fromRGB(wanted[1], wanted[2], wanted[3]))
				local text = string.format("%d %d %d", c.R * 255, c.G * 255, c.B * 255)
				T.truthy(math.abs(c.R * 255 - r) <= off, text)
				T.truthy(math.abs(c.G * 255 - g) <= off, text)
				T.truthy(math.abs(c.B * 255 - b) <= off, text)
			end
			-- Seen in Studio, between the two tone mappers, and the colour the patch had.
			near({ 184, 184, 183 }, 112, 112, 112, 3)
			near({ 108, 108, 108 }, 88, 88, 88, 3)
			near({ 249, 106, 1 }, 136, 88, 40, 10)
			near({ 40, 110, 193 }, 64, 88, 112, 8)
			near({ 246, 186, 30 }, 136, 112, 64, 10)
			local last = -1
			for v = 0, 255, 5 do
				local c = Neon.color(Color3.fromRGB(v, v, v)).G
				T.truthy(c >= last, "brighter stays brighter")
				last = c
			end

			-- In the world only; on a card it has the colour of the drawing.
			local name = "CH_ClinkerLoom_Tarn"
			local world, card = BandArt.model(name):GetChildren(), BandArt.model(name, "whole"):GetChildren()
			local glowing = 0
			for i, part in world do
				if part.Material == roblox.Enum.Material.Neon then
					glowing += 1
					T.eq(part.Color, Neon.color(card[i].Color))
					T.truthy(part.Color.G < card[i].Color.G, "fainter than the drawing")
				else
					T.eq(part.Color, card[i].Color)
				end
			end
			T.truthy(glowing > 0)
		end)

		T.it("they stand on the ground, and know how tall they are", function()
			eachPerson(function(name)
				local model = BandArt.model(name)
				local low, high = 1e9, -1e9
				for _, part in model:GetChildren() do
					local bottom, top = heights(part)
					low, high = math.min(low, bottom), math.max(high, top)
				end
				local top = model:GetAttribute(BandArt.TOP)
				T.truthy(math.abs(high - top) < 0.06, string.format("%s: %.2f, says %.2f", name, high, top))
				T.truthy(top > 4.5 and top < 8, name .. " fits through a door")
				local floats = Pose.rig(model:GetAttribute(BandArt.RIG)).floats
				T.truthy(low > -0.08 and low < (if floats > 0 then 0.6 else 0.1), name .. " at " .. low)
			end)
		end)

		T.it("their gear stands on the ground, its display fits in front of a plot", function()
			for _, band in config.list do
				local most = MOST[band.grade]
				local gear = BandArt.model(band.item.asset)
				local count = #gear:GetChildren()
				T.truthy(count >= 20 and count <= most.gear, band.item.asset .. ": " .. count)
				T.eq(gear:GetAttribute(BandArt.RIG), nil)
				local display = BandArt.model("SM_Display_" .. band.model)
				count = #display:GetChildren()
				T.truthy(count <= most.display, band.id .. ": " .. count)
				-- The plate with the grade hangs over it, the next pedestal stands beside it.
				local low, high, wide = 1e9, -1e9, 0
				for _, part in display:GetChildren() do
					local bottom, top = heights(part)
					low, high = math.min(low, bottom), math.max(high, top)
					local at = part.CFrame.Position
					wide = math.max(wide, math.abs(at.X), math.abs(at.Z))
				end
				T.truthy(low > -0.06, band.id .. " at " .. low)
				T.truthy(high < most.high, band.id .. ": " .. high)
				T.truthy(wide * 2 < most.wide, band.id .. ": " .. wide * 2)
			end
		end)

		T.it("a higher grade has more to show: light, its colours, and how much of it moves", function()
			local light, colours, moving = {}, {}, {}
			for _, band in config.list do
				local names = { band.item.asset, "SM_Display_" .. band.model }
				for _, member in band.members do
					table.insert(names, personOf(band, member))
				end
				local glowing, seen, kinds, live = 0, {}, 0, 0
				for _, name in names do
					for _, part in BandArt.model(name, "whole"):GetChildren() do
						if part.Material == roblox.Enum.Material.Neon then
							glowing += 1
							if not seen[part.Color:ToHex()] then
								seen[part.Color:ToHex()] = true
								kinds += 1
							end
						end
						local does = part:GetAttribute(BandArt.LIVE)
						if does and not string.find(does, "^blink") then
							live += 1
						end
					end
				end
				if band.grade == "rare" then
					T.eq(glowing, 0, band.id .. " glows")
				else
					T.truthy(glowing > 0, band.id .. " does not glow")
				end
				local function least(of, value)
					of[band.grade] = math.min(of[band.grade] or math.huge, value)
				end
				least(light, glowing)
				least(colours, kinds)
				least(moving, live)
			end
			T.truthy(colours.legendary >= 2, "two colours of light")
			T.truthy(colours.mythical >= 3, "and three")
			T.truthy(light.epic < light.legendary and light.legendary < light.mythical, "light")
			T.truthy(moving.rare < moving.legendary and moving.legendary < moving.mythical, "moving")
		end)

		T.it("what parts do by themselves is understood", function()
			local kinds = {}
			for _, band in config.list do
				local names = { band.item.asset, "SM_Display_" .. band.model }
				for _, member in band.members do
					table.insert(names, personOf(band, member))
				end
				for _, name in names do
					for _, group in BandArt.read(name).groups do
						for one in string.gmatch(group.live or "", "[^|]+") do
							local words = string.split(string.match(one, "^%s*(.-)%s*$"), " ")
							local want = NUMBERS[words[1]]
							T.truthy(want, name .. ": " .. one)
							local least = if type(want) == "table" then want[1] else want
							local most = if type(want) == "table" then want[2] else want
							T.truthy(#words - 1 >= least and #words - 1 <= most, name .. ": " .. one)
							-- Smoke and sparks end with their colour.
							local coloured = words[1] == "spark" or (words[1] == "smoke" and #words == 3)
							for i = 2, #words do
								local isColour = coloured and i == #words
								local value = tonumber(words[i], if isColour then 16 else 10)
								T.truthy(value and (not isColour or #words[i] == 6), name .. ": " .. one)
							end
							kinds[words[1]] = true
						end
					end
				end
			end
			for kind in NUMBERS do
				T.truthy(kinds[kind], "nobody uses " .. kind)
			end
		end)

		T.it("everybody blinks, or has a reason not to", function()
			local hidden = { Blaise = true, Dorian = true, Saul = true, Lume = true } -- behind dark glasses, a visor
			eachPerson(function(name, _, member)
				local blinks = false
				for _, group in BandArt.read(name).groups do
					blinks = blinks or string.find(group.live or "", "blink", 1, true) ~= nil
				end
				T.eq(blinks, not hidden[member.name], member.name)
			end)
		end)
	end)

	T.describe("What a part does by itself", function()
		T.it("goes round a point and comes back", function()
			local live = Live.read("spin 1 2 3 0 1 0 90")
			T.truthy(same(Live.move(live, 0), CFrame.new()), "starts where it stands")
			local half = Live.move(live, 2) * CFrame.new(2, 2, 3)
			T.truthy((half.Position - Vector3.new(0, 2, 3)).Magnitude < 1e-3, "on the other side")
			T.truthy(same(Live.move(live, 4), CFrame.new()), "once round in four seconds")
		end)

		T.it("does several things at once, the outer one first", function()
			local live = Live.read("bob 0 1 0 4 0 | spin 0 0 0 0 1 0 90")
			local at = Live.move(live, 1) * CFrame.new(1, 0, 0) -- up by one, a quarter round
			T.truthy((at.Position - Vector3.new(0, 1, -1)).Magnitude < 1e-3, tostring(at.Position))
		end)

		T.it("closes its eyes for a moment, and only then", function()
			local live = Live.read("blink 4")
			T.eq(Live.clear(live, 8.05), 1)
			T.eq(Live.clear(live, 8.5), 0)
			T.eq(Live.clear(live, 11.9), 0)
			T.eq(Live.move(live, 1), nil)
		end)

		T.it("windows are dark for part of the time, embers never go out", function()
			local window, glow = Live.read("window 10 0.7 0"), Live.read("glow 2 0.4")
			T.eq(Live.clear(window, 6.9), 0)
			T.eq(Live.clear(window, 7.1), 1)
			for i = 0, 100 do
				local clear = Live.clear(glow, i * 0.13)
				T.truthy(clear >= 0 and clear <= 0.4, "at " .. i)
			end
		end)

		T.it("a lantern hangs down whatever the arm does", function()
			local live = Live.read("hang 1 1.5 0")
			local raised = CFrame.new(1, 2.5, 0) * CFrame.Angles(1.2, 0, 0) * CFrame.new(-1, -2.5, 0)
			local at = Live.limb(live, raised, CFrame.new(), 0, false)
			T.truthy(at.UpVector.Y > 0.9999, "upright")
			T.truthy(
				((at * CFrame.new(1, 1.5, 0)).Position - (raised * CFrame.new(1, 1.5, 0)).Position).Magnitude
					< 1e-3,
				"from the same place"
			)
		end)

		T.it("nothing moves for who wants less movement, but things still hang", function()
			local live = Live.read("hang 0 1 0 | spin 0 0 0 0 1 0 90")
			local at = Live.limb(live, CFrame.Angles(0.5, 0, 0), CFrame.new(), 1, true)
			T.truthy(at.UpVector.Y > 0.9999 and at.LookVector.Z < -0.9999)
		end)
	end)

	T.describe("How they move", function()
		local rig = Pose.rig("3.3 1.66 1.36 2.98 2.34 0.54 1.42 0.82 0")
		local ghost = Pose.rig("3.86 2.56 0.94 3.62 2.94 0.42 1.86 0.98 0.35")

		T.it("the joints are their own", function()
			T.truthy(nearly(rig.neck.Y, 3.3))
			T.truthy(nearly(rig.shoulder.X, 1.36))
			T.truthy(nearly(rig.seat, 0.37), "short legs go down less to sit")
			T.eq(Pose.rig("1 1 1 1 1 1 0.9 1 0").seat, 0)
			-- A limb turns round its joint: that point stays where it is.
			for _, plays in { "mic_dynamic", "drum_kit", "keyboard", "bass" } do
				local limbs = Pose.at(0.3, 0, 7.7, true, plays, nil, 0, rig)
				local shoulder = CFrame.new(rig.shoulder)
				local off = (limbs.RightUpperArm * shoulder).Position - (limbs.UpperTorso * shoulder).Position
				T.truthy(off.Magnitude < 1e-3, plays)
				local elbow = CFrame.new(rig.elbow)
				off = (limbs.RightLowerArm * elbow).Position - (limbs.RightUpperArm * elbow).Position
				T.truthy(off.Magnitude < 1e-3, plays)
			end
		end)

		T.it("singers lift one arm after the other", function()
			local left, right = 0, 0
			for i = 0, 200 do
				local limbs = Pose.at(0, 0, i * 0.1, true, "mic_dynamic", nil, 0, rig)
				left = math.max(left, limbs.LeftUpperArm.LookVector.Y)
				right = math.max(right, limbs.RightUpperArm.LookVector.Y)
			end
			T.truthy(left > 0.9 and right > 0.9, left .. ", " .. right)
		end)

		T.it("ghosts hover, and do not sit down", function()
			local low, high = 1e9, -1e9
			for i = 0, 100 do
				local y = Pose.at(0, 0, i * 0.1, false, nil, nil, 0, ghost).UpperTorso.Position.Y
				low, high = math.min(low, y), math.max(high, y)
			end
			T.truthy(high - low > 0.15 and high - low < 0.4, tostring(high - low))
			local seated = Pose.at(0, 1, 2, false, nil, nil, 0, ghost)
			T.truthy(seated.UpperTorso.Position.Y > 0.4, "over the sofa")
			T.truthy(Pose.at(0, 1, 2, false, nil, nil, 0, rig).UpperTorso.Position.Y < -0.3, "others sit")
		end)
	end)

	T.describe("In the game", function()
		T.it("the server copies none of them for the pictures: every screen makes its own", function()
			local listed = UiModels.all()
			for _, band in config.list do
				T.falsy(table.find(listed, band.item.asset), band.id)
				T.falsy(table.find(listed, personOf(band, band.members[1])), band.id)
				T.eq(UiModels.npc(band.members[1].name, band.id), personOf(band, band.members[1]))
			end
		end)

		T.it("they play what the kind of client they are like plays", function()
			for _, band in config.list do
				local has = {}
				for _, archetype in archetypes do
					if archetype.id == band.base then
						for _, item in archetype.items do
							has[item.defId] = true
						end
					end
				end
				for _, member in band.members do
					T.truthy(has[member.at], band.id .. ": " .. member.name .. " at " .. member.at)
				end
			end
		end)

		-- The real server code makes a figure, the real client code moves it.
		T.it("a band walks in: names over their hats, all parts in place, eyes and lights", function()
			local world = roblox.Instance.new("DataModel"):GetService("Workspace")
			local camera = roblox.Instance.new("Camera")
			camera.Parent = world
			world.CurrentCamera = camera
			roblox.implementMethod("Instance", "GetAttributeChangedSignal", function()
				return { Connect = function() end }
			end)
			local step = nil
			local now, wire = 3, false
			local game_ = Offline.new({
				HudController = {},
				PayText = {},
				Sfx = {},
				WireCamera = {
					isOpen = function()
						return wire
					end,
				},
			}, {
				Workspace = world,
				GuiService = { ReducedMotionEnabled = false },
				RunService = {
					RenderStepped = {
						Connect = function(_, callback)
							step = callback
						end,
					},
				},
			})
			game_.clock = function()
				return now
			end
			game_.task.spawn = function(call, ...)
				call(...)
			end
			local ClientFigures = game_.require("server/lib/ClientFigures")
			ClientFigures.init()
			local figures = {}
			for _, band in config.list do
				local grade = gradeById[band.grade]
				local lights = #grade.floor.discs
				for _, ring in grade.floor.rings do
					lights += ring.n
				end
				for i, member in band.members do
					local npc = { id = band.id, name = member.name, model = personOf(band, member) }
					local f =
						ClientFigures.new(1, npc, 1, member.at, { grade = grade, name = band.name }, i == 1)
					T.truthy(f.model, member.name)
					table.insert(figures, f)
					local model = f.model
					local ground = model:GetPivot().Position.Y
					local top = ground + model:GetAttribute(BandArt.TOP)
					-- Roblox draws no sign of a part that is hidden behind others: it hangs on one over the hat.
					local sign = model:FindFirstChild(npc.model .. "_Tag")
					T.eq(sign.Transparency, 1, "which nobody sees")
					local tag = sign:FindFirstChild("NameTag")
					local low = sign.CFrame.Position.Y + tag.StudsOffsetWorldSpace.Y - 0.45
					T.truthy(low > top and low < top + 0.5, member.name .. ": the name is just over the hat")
					local found, sparks = 0, nil
					for _, part in model:GetChildren() do
						if part.Name == npc.model .. "_Ring" then
							found += 1
							local does = part:GetAttribute(BandArt.LIVE)
							if does and string.find(does, "^spark") then
								sparks = does
							end
						end
					end
					T.eq(found, lights, member.name .. " stands in the light of the grade")
					T.eq(sparks ~= nil, grade.floor.sparks > 0, member.name .. ": sparks")
					T.eq(
						model:GetAttribute(BandArt.COUNT),
						#model:GetChildren(),
						"screens wait for all of it"
					)
					local plate = sign:FindFirstChild("GradeTag")
					T.eq(plate ~= nil, i == 1, member.name .. ": one plate for a band")
					if plate then
						local bottom = sign.CFrame.Position.Y + plate.StudsOffsetWorldSpace.Y - 0.95
						T.truthy(bottom > low + 0.9, member.name .. ": and the plate over the name")
					end
				end
			end
			T.eq(#game_.warnings, 1, "only the missing Assets folder")
			camera.CFrame = figures[1].model:GetPivot() * CFrame.new(0, 5, -20)
			game_.require("client/controllers/NpcController").start()
			T.truthy(step)
			for _ = 1, 6 do
				now += 1 / 60
				step(1 / 60)
			end
			for _, f in figures do
				local model = f.model
				local at = model:GetPivot().Position
				for _, part in model:GetChildren() do
					local off = part.CFrame.Position - at
					T.truthy(
						off.Magnitude < 12 and off.Magnitude == off.Magnitude,
						part.Name .. " is not where it belongs"
					)
				end
			end
			-- In the Wire view the ports behind them have to be seen, through all their parts.
			local function look(open)
				wire = open
				now += 1 / 60
				step(1 / 60)
			end
			look(true)
			for _, f in figures do
				for _, part in f.model:GetChildren() do
					T.truthy(part.LocalTransparencyModifier >= 0.9, part.Name .. " hides the ports")
				end
				T.eq(f.model:FindFirstChild("NameTag", true).Enabled, false)
			end
			look(false)
			for _, f in figures do
				local chest = f.model:FindFirstChild(f.model.Name .. "_UpperTorso")
				T.eq(chest.LocalTransparencyModifier, 0, "and back again")
				T.eq(f.model:FindFirstChild("NameTag", true).Enabled, true)
			end

			-- Who is not near is moved in every second frame, who is far away in one out of three.
			local part = figures[1].model:FindFirstChild(figures[1].model.Name .. "_Head")
			for away, want in { [20] = 30, [70] = 15, [160] = 10 } do
				camera.CFrame = figures[1].model:GetPivot() * CFrame.new(0, 5, -away)
				local moved, last = 0, part.CFrame
				for _ = 1, 30 do
					now += 1 / 60
					step(1 / 60)
					if not (part.CFrame == last) then
						moved += 1
						last = part.CFrame
					end
				end
				T.eq(moved, want, away .. " studs away")
			end
		end)

		T.it("what stands on a pedestal moves there, at its size", function()
			local world = roblox.Instance.new("Folder")
			local env2 = Offline.new({
				Assemble = {
					isBusy = function()
						return false
					end,
				},
			})
			local library = env2.require("server/lib/AssetLibrary")
			local LiveGear = env2.require("client/world/LiveGear")
			local place = CFrame.new(40, 3, -20) * CFrame.Angles(0, 1, 0)
			local model = library.clone("SM_Display_BitrateBeacon", place, 1.25, world)
			T.eq(model:GetAttribute("Live"), true)
			T.eq(model:GetAttribute("Scale"), 1.25)
			local gear = LiveGear.read(model)
			T.truthy(#gear.pieces > 5)
			LiveGear.update(gear, 0)
			local turning = nil
			for _, piece in gear.pieces do
				if #piece.live.moves > 0 then
					turning = piece
				end
			end
			T.truthy(turning, "the lamp")
			local first = turning.part.CFrame.Position
			T.truthy(same(turning.part.CFrame, place * turning.rest), "it begins where the server put it")
			LiveGear.update(gear, 360 / 70) -- once round
			T.truthy((turning.part.CFrame.Position - first).Magnitude < 1e-2)
			LiveGear.update(gear, 180 / 70)
			local across = (turning.part.CFrame.Position - first).Magnitude
			T.truthy(across > 0.8 and across < 3, "on the other side of the lamp: " .. across)
			T.truthy(nearly(turning.part.CFrame.Position.Y, first.Y))
		end)
	end)
end
