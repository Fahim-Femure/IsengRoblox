-- New things on a plot are put together instead of just being there, and end up exactly where they belong (D54).
local roblox = require("@lune/roblox")

local Assembly = require("../src/shared/plot/Assembly")
local Offline = require("./lib/Offline")

local SECTIONS = { "StudioFloor", "Carpet", "Walls", "Front", "Inside", "Roof", "Items", "StyleSign" }

return function(T)
	T.describe("Assembly", function()
		T.it("every piece starts out of sight and ends on its place, for good", function()
			for _, kind in { "studio", "item", "ground" } do
				for _, section in SECTIONS do
					local step = Assembly.step(kind, section)
					for turn = 0, 0.99, 0.33 do
						local _, clear, there = Assembly.pose(step, turn, 0)
						T.eq(clear, 1, kind .. " " .. section .. " cannot be seen at first")
						T.falsy(there)
						local up, last, done = Assembly.pose(step, turn, Assembly.length(kind))
						T.eq(up .. " " .. last, "0 0", section)
						T.truthy(done, section .. " has landed when it is all over")
					end
				end
			end
		end)

		T.it("nothing jumps: from one picture to the next a piece moves a little", function()
			for _, kind in { "studio", "item", "ground", "leave" } do
				for _, section in SECTIONS do
					local step = Assembly.step(kind, section)
					local before, clear = Assembly.pose(step, 0.5, 0)
					for t = 1 / 60, Assembly.length(kind) + 0.1, 1 / 60 do
						local up, now = Assembly.pose(step, 0.5, t)
						T.truthy(math.abs(up - before) <= step.reach * 0.15, section .. " jumps")
						T.truthy(math.abs(now - clear) < 0.2, section .. " blinks")
						before, clear = up, now
					end
				end
			end
		end)

		T.it("a studio goes up in the order one is built, in a few seconds", function()
			local last = -1
			for _, section in { "StudioFloor", "Walls", "Front", "Inside", "Roof", "Items" } do
				local start = Assembly.step("studio", section).start
				T.truthy(start > last or start == 0, section)
				last = start
			end
			T.eq(
				Assembly.step("studio", "Carpet").start,
				0,
				"the carpet is the floor one sees: it is there first"
			)
			T.eq(Assembly.step("studio", "Carpet").motion, "appear", "and does not fall in with the gear")
			T.truthy(Assembly.length("studio") > 2 and Assembly.length("studio") < 4)
			T.truthy(Assembly.length("item") < 1, "gear is there quickly")
		end)

		T.it("what goes sinks, and is gone before the server throws it away", function()
			local up, clear = Assembly.pose(Assembly.step("leave"), 1, Assembly.LEAVE_SECONDS)
			T.truthy(up < -10)
			T.eq(clear, 1)
			T.truthy(Assembly.pose(Assembly.step("leave"), 0, 0.5) < -1)
		end)
	end)

	T.describe("Assemble", function()
		-- The clock of that client stands still: with the real one a slow computer is so late with the last parts that they
		-- can be seen already.
		local NOW = 100
		-- A plot with a studio that has just been built, on a client.
		local function plotWith(build)
			local env = Offline.new({
				Sfx = { -- tests/Sounds has what is heard
					has = function()
						return false
					end,
				},
			})
			env.clock = function()
				return NOW
			end
			local world = roblox.Instance.new("Folder")
			env.services.Workspace = world
			local Actions = env.require("shared/game/Actions")
			local PlotBuilder = env.require("server/lib/PlotBuilder")
			local plots = roblox.Instance.new("Folder")
			plots.Name = "Plots"
			plots.Parent = world
			local data, ctx = env.require("shared/save/Schema").template(), Actions.context()
			Actions.claim(data, ctx, 1)
			local owner = { Name = "Owner", DisplayName = "Owner", UserId = 1 }
			local function show()
				PlotBuilder.build(owner, 1, data, ctx, plots, {})
			end
			show()
			build(data, ctx, Actions)
			show()
			return env.require("client/world/Assemble"), plots, data, show, Actions
		end
		local function homes(root)
			local list = {}
			for _, part in root:GetDescendants() do
				if part:IsA("BasePart") then
					list[part] = part.CFrame
				end
			end
			return list
		end

		T.it("moves every part of a new studio, and leaves all of them where the server has them", function()
			local Assemble, plots = plotWith(function(data, ctx, Actions)
				assert(Actions.build(data, ctx, "garage_booth", { x = 60, z = 100, r = 90 }))
			end)
			local studio = plots:FindFirstChild("1"):FindFirstChild("Studios"):FindFirstChild("garage_booth")
			local before = homes(studio)
			local n, off = 0, 0
			for part in before do
				Assemble.adopt(part, plots)
				n += 1
				off += if part.LocalTransparencyModifier > 0.9 then 1 else 0
			end
			T.truthy(n > 60)
			T.eq(off, n, "none is seen on its place before it has come there")
			T.truthy(Assemble.isBusy(studio))
			Assemble.step(NOW + 1.2)
			local moving = 0
			for part, home in before do
				moving += if (part.CFrame.Position - home.Position).Magnitude > 0.5 then 1 else 0
			end
			T.truthy(moving > 10, "half-way through some are on their way")
			Assemble.step(NOW + 10)
			T.falsy(Assemble.isBusy(studio))
			for part, home in before do
				T.truthy((part.CFrame.Position - home.Position).Magnitude < 1e-3, part.Name .. " is home")
				T.eq(part.LocalTransparencyModifier, 0)
			end
		end)

		T.it("new gear drops in, also into a studio that was new a while ago", function()
			local Assemble, plots, save, show, rules = plotWith(function(data, ctx, Actions)
				assert(Actions.build(data, ctx, "garage_booth", { x = 60, z = 100, r = 90 }))
			end)
			local studio = plots:FindFirstChild("1"):FindFirstChild("Studios"):FindFirstChild("garage_booth")
			studio:SetAttribute("Born", 1000 - 60)
			local ctx = rules.context()
			save.city.sessions = 1
			local item = rules.buy(save, ctx, "buy_mic_dynamic").itemId
			assert(rules.place(save, ctx, item, "garage_booth", 12, 14, 0))
			show()
			local model = studio:FindFirstChild("Items"):FindFirstChild(item)
			for part in homes(model) do
				Assemble.adopt(part, plots)
			end
			T.truthy(Assemble.isBusy(model))
			T.falsy(Assemble.isBusy(studio))
		end)

		T.it("does not touch what stood there before", function()
			local Assemble, plots = plotWith(function(data, ctx, Actions)
				assert(Actions.build(data, ctx, "garage_booth", { x = 60, z = 100, r = 90 }))
			end)
			local room = plots:FindFirstChild("1"):FindFirstChild("Studios"):FindFirstChild("garage_booth")
			for _, inst in plots:GetDescendants() do
				inst:SetAttribute("Born", nil)
			end
			for part in homes(room) do
				Assemble.adopt(part, plots)
			end
			T.falsy(Assemble.isBusy(room))
		end)
	end)

	T.describe("Aura", function()
		local env = Offline.new()
		local world = roblox.Instance.new("Folder")
		env.services.Workspace = world
		local Aura = env.require("client/world/Aura")
		local auras = env.require("shared/config/auras")
		local bands = env.require("shared/config/bands")
		local block = roblox.Instance.new("Part")
		block.Size = roblox.Vector3.new(3, 1.4, 3)
		block.CFrame = roblox.CFrame.new(10, 1.1, 20)
		block.Parent = world

		T.it("the rarer the grade, the more there is of it", function()
			local pieces, light, spark = 0, 0, 0
			for _, grade in bands.grades do -- from the most common to the rarest
				local aura, look = Aura.new(block, grade.id), auras[grade.id]
				T.truthy(aura, grade.id .. " has one")
				T.truthy(aura.pieces > pieces and look.light > light and look.sparks > spark, grade.id)
				T.truthy(aura.pieces < 40, "not too much for a phone")
				pieces, light, spark = aura.pieces, look.light, look.sparks
				aura.remove()
			end
			T.eq(Aura.new(block, "common"), nil)
			T.eq(#world:GetChildren(), 1, "nothing is left behind")
		end)

		T.it("moves round its piece, never far from it, and stands still for who wants that", function()
			for _, still in { false, true } do
				local aura = Aura.new(block, "mythical", still)
				local folder = world:FindFirstChild("Aura")
				local function places()
					local list = {}
					for _, p in folder:GetChildren() do
						if p:IsA("BasePart") then
							T.truthy((p.CFrame.Position - block.CFrame.Position).Magnitude < 14, p.Name)
							table.insert(list, tostring(p.CFrame.Position))
						end
					end
					return table.concat(list, " ")
				end
				aura.update(100)
				aura.update(105)
				local before = places()
				aura.update(105.5)
				T.eq(places() == before, still)
				aura.remove()
			end
		end)

		T.it("is round the piece, not on it: no lamp that colours it, no line round every part", function()
			for _, grade in bands.grades do
				local aura = Aura.new(block, grade.id)
				aura.update(100)
				aura.update(107)
				local folder = world:FindFirstChild("Aura")
				local lamp = folder:FindFirstChild("Source"):FindFirstChildOfClass("PointLight")
				T.truthy(lamp.Brightness > 0 and lamp.Brightness < 0.5, grade.id .. ": " .. lamp.Brightness)
				T.falsy(folder:FindFirstChildWhichIsA("Highlight", true), grade.id)
				-- Seen in the colour of the plate, not as a lamp (ui/Neon).
				local wave = folder:FindFirstChild("Wave")
				T.truthy(wave.Color.R < 0.6 and wave.Color.G < 0.6 and wave.Color.B < 0.6, grade.id)
				aura.remove()
			end
		end)

		T.it("waits until a new piece has come up out of the ground", function()
			local busy, step, now = true, nil, 10
			local place = roblox.Instance.new("DataModel"):GetService("Workspace")
			local plots = roblox.Instance.new("Folder")
			plots.Name = "Plots"
			plots.Parent = place
			local camera = roblox.Instance.new("Camera")
			camera.CFrame = roblox.CFrame.new(0, 5, 0)
			camera.Parent = place
			place.CurrentCamera = camera
			local late = Offline.new({
				Assemble = {
					isBusy = function()
						return busy
					end,
				},
			}, {
				Workspace = place,
				GuiService = { ReducedMotionEnabled = false },
				RunService = {
					PreRender = {
						Connect = function(_, callback)
							step = callback
						end,
					},
				},
			})
			late.clock = function()
				return now
			end
			local group = roblox.Instance.new("Folder")
			group.Parent = plots
			local pedestal = block:Clone()
			pedestal.Name = "Pedestal"
			pedestal:SetAttribute("Grade", "legendary")
			pedestal.CFrame = roblox.CFrame.new(10, -7, 20)
			pedestal.Parent = group
			late.require("client/world/Aura").start()
			step()
			T.eq(place:FindFirstChild("Aura"), nil, "still on its way")
			busy = false
			pedestal.CFrame = roblox.CFrame.new(10, 1.1, 20)
			now += 1
			step()
			local source = place:FindFirstChild("Aura"):FindFirstChild("Source")
			T.truthy(math.abs(source.CFrame.Position.Y - 0.52) < 0.01, "on the ground")
		end)
	end)

	T.describe("Roofs", function()
		local env = Offline.new()
		local Roofs = env.require("client/world/Roofs")
		local size = roblox.Vector3.new(24, 0.25, 24)
		local function at(x, y, z)
			return roblox.Vector3.new(x, y, z)
		end

		T.it("steps aside for a camera above the room, only for who is in it", function()
			T.truthy(Roofs.isInTheWay(at(0, 3, 0), at(0, 18, 10), size, 15), "looking in from above")
			T.truthy(Roofs.isInTheWay(at(0, 3, -8), at(0, 8, -20), size, 15), "through the front")
			T.falsy(Roofs.isInTheWay(at(0, 3, 0), at(0, 5, 8), size, 15), "at eye level there is a ceiling")
			T.falsy(Roofs.isInTheWay(at(0, 3, 0), at(0, 14, 8), size, 15), "a high one")
			T.falsy(
				Roofs.isInTheWay(at(0, 3, -20), at(0, 13, -30), size, 15),
				"from the street it is a house"
			)
			T.falsy(Roofs.isInTheWay(at(0, 30, 0), at(0, 40, 0), size, 15), "nor for somebody on top of it")
		end)

		T.it("in the close-up the walls the camera looks over step aside, the others stay", function()
			local eye = at(18, 20, -4)
			T.truthy(Roofs.isAt("+X", eye, size, 0))
			T.falsy(Roofs.isAt("-X", eye, size, 0))
			T.falsy(Roofs.isAt("+Z", eye, size, 0))
			T.truthy(Roofs.isAt("+X", at(11.6, 5, 3), size, 1.6), "a panel on that wall")
			T.falsy(Roofs.isAt("+X", at(9, 5, 3), size, 1.6), "gear in front of it")
			T.truthy(Roofs.isAt("+Z", at(0, 5, 11.8), size, 1.6))
		end)

		T.it(
			"a player who wants none has none on their own studios, wherever they are; the others keep theirs",
			function()
				local time = 0
				local step
				local plots = roblox.Instance.new("Folder")
				plots.Name = "Plots"
				local function studio(owner, id)
					local plot = plots:FindFirstChild(owner)
					if not plot then
						plot = roblox.Instance.new("Folder")
						plot.Name = owner
						plot.Parent = plots
						local folder = roblox.Instance.new("Folder")
						folder.Name = "Studios"
						folder.Parent = plot
					end
					local root = roblox.Instance.new("Folder")
					root.Name = id
					local floor = roblox.Instance.new("Part")
					floor.Name = "StudioFloor"
					floor.Size = size
					floor.Parent = root
					for _, name in { "Roof", "Front", "Walls", "Inside" } do
						local folder = roblox.Instance.new("Folder")
						folder.Name = name
						local part = roblox.Instance.new("Part")
						part.Size = roblox.Vector3.new(10, 1, 10)
						part.CastShadow = true
						part.Parent = folder
						folder.Parent = root
					end
					root.Parent = plot:FindFirstChild("Studios")
					return root
				end
				local mine, second, theirs =
					studio("7", "garage_booth"), studio("7", "band_room"), studio("8", "garage_booth")
				local here = Offline.new({ Assemble = { isBusy = function() end } }, {
					Players = { LocalPlayer = { UserId = 7 } },
					RunService = {
						PreRender = {
							Connect = function(_, callback)
								step = callback
							end,
						},
					},
					Workspace = {
						CurrentCamera = { CFrame = roblox.CFrame.new(0, 40, -200) },
						FindFirstChild = function(_, name)
							return if name == "Plots" then plots else nil
						end,
					},
				})
				here.clock = function()
					return time
				end
				local World = here.require("client/world/Roofs")
				World.start()
				local function run(seconds)
					for _ = 1, seconds * 20 do
						time += 0.05
						step(0.05)
					end
				end
				local function clear(root, name)
					local part = root:FindFirstChild(name):FindFirstChild("Part")
					local touched, value = pcall(function() -- Lune knows it only after somebody has set it
						return part.LocalTransparencyModifier
					end)
					return if touched then value else 0
				end
				run(2)
				T.eq(clear(mine, "Roof"), 0)
				World.setShown(false)
				run(3)
				for _, root in { mine, second } do
					T.eq(clear(root, "Roof"), 1, root.Name)
					T.eq(clear(root, "Front"), 0, "the front stays")
					T.eq(clear(root, "Walls"), 0)
					local roof = root:FindFirstChild("Roof"):FindFirstChild("Part")
					T.eq(roof.CastShadow, true)
					T.eq(roof.CanQuery, false, "a tap goes through it, to the gear in the room")
					T.eq(roof.CanCollide, true, "whoever stands on it does not fall")
					T.truthy(World.isOpen(root))
				end
				T.eq(clear(theirs, "Roof"), 0, "not of somebody else")
				-- What streams in later, or is built, follows.
				local late = roblox.Instance.new("Part")
				late.Name = "Late"
				late.Parent = mine:FindFirstChild("Roof")
				local new = studio("7", "practice_room")
				run(3)
				T.eq(late.LocalTransparencyModifier, 1)
				T.eq(clear(new, "Roof"), 1)
				World.setShown(true)
				run(3)
				for _, root in { mine, second, new } do
					T.eq(clear(root, "Roof"), 0, root.Name)
					T.falsy(World.isOpen(root))
					T.eq(root:FindFirstChild("Roof"):FindFirstChild("Part").CanQuery, true)
				end
			end
		)
	end)
end
