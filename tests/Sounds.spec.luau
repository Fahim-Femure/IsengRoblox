-- The sounds of the game (PLAN_SUARA.md): which one belongs to what happened (sound/Cues), and playing them out of one
-- sheet (world/Sfx). How they sound can only be heard.
local roblox = require("@lune/roblox")

local Cues = require("../src/shared/sound/Cues")
local Offline = require("./lib/Offline")
local config = require("../src/shared/config/sounds")
local sheet = require("../src/shared/config/soundSheet")

-- A client with a sheet of its own. Sounds are stand-ins that note what they are told; time stands still until `pass`.
local function client(takes, id, click)
	local now = 10
	local later = {}
	local made = {}
	local env = Offline.new({
		soundSheet = { id = id or 77, cues = takes },
		sounds = {
			volume = 0.5,
			cues = {
				click = click or { volume = 1, pitch = 0, apart = 0.05 },
				land = { volume = 0.8, pitch = 0.1, apart = 0.05, near = 40 },
			},
		},
	})
	env.clock = function()
		return now
	end
	env.task.delay = function(seconds, call)
		table.insert(later, { at = now + seconds, call = call })
	end
	local world = roblox.Instance.new("Folder")
	env.services.Workspace = world
	local real = roblox.Instance.new
	local Sfx = env.require("client/world/Sfx")
	Sfx.ears = function() -- no camera, and nobody there
		return nil, nil
	end
	Sfx.newSound = function(parent)
		local s = { parent = parent, plays = {}, IsLoaded = true, playing = false }
		function s.Play(self)
			self.playing = true
			table.insert(self.plays, {
				at = self.TimePosition,
				volume = self.Volume,
				speed = self.PlaybackSpeed,
			})
		end
		function s.Stop(self)
			self.playing = false
		end
		table.insert(made, s)
		return s
	end
	local c = { Sfx = Sfx, made = made, world = world, new = real }
	function c.pass(seconds)
		now += seconds
		for i = #later, 1, -1 do
			if later[i].at <= now + 1e-9 then
				table.remove(later, i).call()
			end
		end
	end
	function c.plays()
		local list = {}
		for _, s in made do
			for _, p in s.plays do
				table.insert(list, { at = p.at, volume = p.volume, speed = p.speed, sound = s })
			end
		end
		return list
	end
	return c
end

local TAKES =
	{ click = { { at = 1, length = 0.2 } }, land = { { at = 3, length = 1 }, { at = 5, length = 1 } } }

return function(T)
	T.describe("Cues", function()
		T.it("money and people each have a sound of their own", function()
			T.eq(Cues.result("buy", true), "buy")
			T.eq(Cues.result("build", true), "buy")
			T.eq(Cues.result("sell", true), "sell")
			T.eq(Cues.result("sellGear", true, nil, 120), "sell")
			T.eq(Cues.result("quest", true), "reward")
			T.eq(Cues.result("questsPaid", true), "reward")
			T.eq(Cues.result("hire", true), "hire")
			T.eq(Cues.result("robux", true), "robux")
			T.eq(Cues.result("trade", true, nil, { items = {}, cash = 5 }), "deal")
		end)

		T.it("says nothing twice, and nothing over a scene with its own sound", function()
			T.eq(Cues.result("buy", false, "NOT_ENOUGH_CASH"), nil, "the message about it is heard")
			T.eq(Cues.result("case", true), nil)
			T.eq(Cues.result("place", true), nil, "the gear is heard where it lands")
			T.eq(Cues.result("trade", true), nil, "only asked, nothing traded yet")
			T.eq(Cues.result("no such thing", true), nil)
		end)

		T.it("hears a cable go in and out, and the moment everything is connected", function()
			local function snap(n, ready)
				return { connections = table.create(n, {}), ready = ready }
			end
			T.eq(#Cues.cables(nil, snap(3, true)), 0, "how it was when the player came")
			T.eq(table.concat(Cues.cables(snap(1), snap(2)), " "), "plug")
			T.eq(table.concat(Cues.cables(snap(2), snap(1)), " "), "unplug")
			T.eq(table.concat(Cues.cables(snap(2, false), snap(3, true)), " "), "plug ready")
			T.eq(#Cues.cables(snap(2, true), snap(2, true)), 0)
			T.eq(table.concat(Cues.cables(snap(3, true), snap(2, false)), " "), "unplug")
		end)

		T.it("a client who comes is heard once, a special band before all others", function()
			local function waiting(...)
				local list = {}
				for _, w in { ... } do
					table.insert(list, { id = w[1], special = w[2] == true })
				end
				return { waiting = list, active = {} }
			end
			T.eq(Cues.clients(nil, waiting({ 1 })), nil)
			T.eq(Cues.clients(waiting({ 1 }), waiting({ 1 }, { 2 })), "arrive")
			T.eq(Cues.clients(waiting({ 1 }, { 2 }), waiting({ 2 })), nil)
			T.eq(Cues.clients(waiting({ 1 }), waiting({ 1 }, { 2 }, { 3, true })), "band")
		end)

		T.it("trading: who asks, who sits down, what is put on the table and who is ready", function()
			local function seat(keys, cash, ready)
				local items = {}
				for _, key in keys do
					table.insert(items, { key = key })
				end
				return { seat = { theirs = { items = items, cash = cash, ready = ready } } }
			end
			T.eq(Cues.trade(nil, { invite = { id = 5 } }), "ask")
			T.eq(Cues.trade({ invite = { id = 5 } }, { invite = { id = 5 } }), nil)
			T.eq(Cues.trade({}, seat({}, 0, false)), "good")
			T.eq(Cues.trade(seat({}, 0, false), seat({ "a" }, 0, false)), "place")
			T.eq(Cues.trade(seat({ "a" }, 0, false), seat({ "b" }, 0, false)), "place")
			T.eq(Cues.trade(seat({ "a" }, 0, false), seat({ "a" }, 50, false)), "place")
			T.eq(Cues.trade(seat({ "a" }, 0, false), seat({ "a" }, 0, true)), "toggle")
			T.eq(Cues.trade(seat({ "a" }, 0, true), seat({ "a" }, 0, true)), nil)
			T.eq(Cues.trade(seat({}, 0, false), { seat = {} }), nil, "a seat without sides")
			T.eq(Cues.trade(seat({}, 0, false), {}), nil)
		end)

		T.it("the tutorial: a step done, and the end of it", function()
			T.eq(Cues.tutorial(nil, { index = 1 }), nil)
			T.eq(Cues.tutorial({ index = 1 }, { index = 2 }), "step")
			T.eq(Cues.tutorial({ index = 2 }, { index = 2 }), nil)
			T.eq(Cues.tutorial({ index = 9 }, nil), "reward")
			T.eq(Cues.tutorial(nil, nil), nil)
		end)

		T.it("messages: only trouble makes a sound", function()
			T.eq(Cues.message("error"), "wrong")
			T.eq(Cues.message("warn"), "warn")
			T.eq(Cues.message("success"), nil)
			T.eq(Cues.message("info"), nil)
		end)
	end)

	T.describe("The sheet", function()
		T.it("every sound there is has a loudness, and the other way round once there is a sheet", function()
			for _, name in Cues.ALL do
				local cue = config.cues[name]
				T.truthy(cue, name)
				T.truthy(cue.volume > 0 and cue.volume <= 2, name)
				T.truthy(cue.pitch >= 0 and cue.pitch < 0.3, name)
				if sheet.id > 0 then
					T.truthy(sheet.cues[name] and #sheet.cues[name] > 0, name .. " is on the sheet")
				end
			end
			for name in config.cues do
				T.truthy(table.find(Cues.ALL, name), name .. " is used")
			end
		end)

		-- The owner on 2026-12-27: a key like Inventory was far too loud. Small and very thin.
		T.it("a key is hardly there, and nothing is quieter", function()
			local click = config.cues.click
			T.truthy(config.volume * click.volume <= 0.07, "small")
			T.truthy((click.speed or 1) >= 1.5, "thin")
			for name, cue in config.cues do
				T.truthy(name == "click" or cue.volume > click.volume, name)
				T.truthy(config.volume * cue.volume <= 0.5, name .. " is not over the top")
			end
		end)

		T.it("no sound reaches into the next one", function()
			local all = {}
			for name, takes in sheet.cues do
				for _, take in takes do
					table.insert(all, { name = name, at = take.at, to = take.at + take.length })
				end
			end
			table.sort(all, function(a, b)
				return a.at < b.at
			end)
			for i = 2, #all do
				T.truthy(all[i].at - all[i - 1].to >= 0.3, all[i - 1].name .. " and " .. all[i].name)
			end
		end)
	end)

	T.describe("Sfx", function()
		T.it("plays its piece of the sheet, and stops in the silence after it", function()
			local c = client(TAKES)
			c.Sfx.play("click")
			local p = c.plays()
			T.eq(#p, 1)
			T.near(
				p[1].at,
				0.97,
				1e-6,
				"a little early: Roblox swallows the first moment of a player used again"
			)
			T.near(p[1].volume, 0.5)
			T.truthy(p[1].sound.playing)
			c.pass(0.25)
			T.truthy(p[1].sound.playing, "a phone that is late with a click still plays all of it")
			c.pass(0.2)
			T.falsy(p[1].sound.playing, "well before the next one on the sheet, which is 0.3 s away at least")
		end)

		T.it("the end of one sound does not cut off the next one on the same player", function()
			local c = client(TAKES)
			for _ = 1, 40 do -- goes round all players more than once
				c.Sfx.play("land")
				c.pass(0.06)
			end
			local last = nil
			for _, s in c.made do
				if s.playing then
					last = s
				end
			end
			T.truthy(last, "the newest is still heard")
			T.truthy(#c.made <= 16, "not one more for every sound")
			c.pass(2)
			for _, s in c.made do
				T.falsy(s.playing)
			end
		end)

		T.it("a sound that is played faster still begins at its place, and is over sooner", function()
			local c = client(TAKES, nil, { volume = 1, pitch = 0, apart = 0.05, speed = 2 })
			c.Sfx.play("click")
			local p = c.plays()[1]
			T.eq(p.speed, 2)
			T.near(p.at, 0.94, 1e-6, "0.03 s of real time early")
			c.pass(0.24)
			T.falsy(p.sound.playing)
		end)

		T.it("the same sound at the same moment is played once", function()
			local c = client(TAKES)
			c.Sfx.play("click")
			c.Sfx.play("click")
			T.eq(#c.plays(), 1)
			c.pass(0.06)
			c.Sfx.play("click")
			T.eq(#c.plays(), 2)
		end)

		T.it("does not play the same take twice in a row, and changes the pitch a little", function()
			local c = client(TAKES)
			local before = nil
			for _ = 1, 12 do
				c.Sfx.play("land")
				c.pass(1.5)
			end
			for _, s in c.made do
				for _, p in s.plays do
					T.truthy(p.speed >= 0.9 - 1e-6 and p.speed <= 1.1 + 1e-6)
				end
			end
			c = client(TAKES)
			local order = {}
			local new = c.Sfx.newSound
			c.Sfx.newSound = function(parent)
				local s = new(parent)
				local play = s.Play
				function s.Play(self)
					table.insert(order, self.TimePosition)
					play(self)
				end
				return s
			end
			for _ = 1, 12 do
				c.Sfx.play("land")
				c.pass(1.5)
			end
			for _, at in order do
				T.truthy(at ~= before)
				before = at
			end
		end)

		T.it("in the world it comes from where it happens", function()
			local c = client(TAKES)
			c.Sfx.play("land", roblox.Vector3.new(4, 5, 6))
			local p = c.plays()
			T.eq(#p, 1)
			local part = p[1].sound.parent
			T.truthy(part:IsA("BasePart") and part.Anchored and not part.CanCollide and not part.CanQuery)
			T.eq(part.Transparency, 1)
			T.near(part.CFrame.Position.Y, 5)
		end)

		T.it(
			"what goes up is heard as far as the player stands from it, however high the camera is",
			function()
				local V = roblox.Vector3.new
				local c = client(TAKES)
				c.Sfx.ears = function()
					return V(0, 300, 0), V(30, 0, 0)
				end
				c.Sfx.play("land", V(0, 0, 0))
				local s = c.plays()[1].sound
				T.near((s.parent.CFrame.Position - V(0, 300, 0)).Magnitude, 30, 1e-3)
				T.near(s.parent.CFrame.Position.X, 0, 1e-3, "still from the same side")
				T.eq(s.RollOffMinDistance, 40, "a building carries further than a plug")
			end
		)

		T.it("next to the camera, and far from both, it stays where it is", function()
			local V = roblox.Vector3.new
			T.eq(Cues.heardAt(V(5, 0, 0), V(0, 0, 0), V(50, 0, 0)), V(5, 0, 0))
			T.eq(
				Cues.heardAt(V(500, 0, 0), V(0, 0, 0), V(0, 0, 0)),
				V(500, 0, 0),
				"the neighbours are not heard"
			)
			T.eq(Cues.heardAt(V(5, 0, 0), nil, V(5, 0, 0)), V(5, 0, 0))
			T.eq(Cues.heardAt(V(5, 0, 0), V(9, 0, 0), nil), V(5, 0, 0))
			T.eq(Cues.heardAt(V(5, 0, 0), V(5, 0, 0), V(5, 0, 0)), V(5, 0, 0))
		end)

		T.it(
			"what is the player's own is heard from the other end of the plot too, 400 studs away",
			function()
				local V = roblox.Vector3.new
				local c = client(TAKES)
				c.Sfx.ears = function()
					return V(0, 0, 0), V(0, 0, 0)
				end
				c.Sfx.play("land", V(400, 0, 0), true)
				T.near(c.plays()[1].sound.parent.CFrame.Position.X, 30, 1e-3)
				c.pass(2)
				c.Sfx.play("land", V(12, 0, 0), true)
				T.near(c.made[10].parent.CFrame.Position.X, 12, 1e-3, "near by it comes from where it is")
				c.pass(2)
				c.Sfx.play("land", V(400, 0, 0))
				T.near(c.made[11].parent.CFrame.Position.X, 400, 1e-3, "not what is somebody else's")
			end
		)

		T.it("is silent without a sheet, and for a sound that is not on it", function()
			local c = client(TAKES, 0)
			c.Sfx.play("click")
			T.eq(#c.made, 0)
			T.falsy(c.Sfx.has("click"))
			c = client({})
			c.Sfx.play("click")
			T.eq(#c.plays(), 0)
		end)

		T.it("does not play late what had not come from Roblox yet", function()
			local c = client(TAKES)
			local new = c.Sfx.newSound
			c.Sfx.newSound = function(parent)
				local s = new(parent)
				s.IsLoaded = false
				return s
			end
			c.Sfx.play("click")
			T.eq(#c.plays(), 0)
		end)
	end)

	T.describe("SoundController", function()
		-- The controller with a screen and remotes that a test speaks through.
		local function start()
			local heard, listening, added, screen = {}, {}, nil, { asked = {} }
			local gui = roblox.Instance.new("ScreenGui")
			local env = Offline.new({
				Sfx = {
					load = function() end,
					play = function(name)
						table.insert(heard, name)
					end,
				},
				Mixer = {
					set = function(mode)
						screen.mixer = mode
					end,
					route = function() end,
				},
				Music = { start = function() end },
				HudController = {
					setSound = function(mode)
						screen.key = mode
					end,
					onSound = function(call)
						screen.press = call
					end,
					hint = function(_, value)
						screen.hint = value
					end,
				},
				StateController = {
					onChanged = function(call)
						screen.state = call
					end,
				},
			}, {
				Players = {
					GetPlayers = function()
						return {}
					end,
					PlayerAdded = { Connect = function() end },
					LocalPlayer = {
						WaitForChild = function()
							return {
								DescendantAdded = {
									Connect = function(_, call)
										added = call
									end,
								},
								GetDescendants = function()
									return gui:GetDescendants()
								end,
							}
						end,
					},
				},
			}, function(name)
				return {
					OnClientEvent = {
						Connect = function(_, call)
							listening[name] = call
						end,
					},
					FireServer = function(_, value)
						table.insert(screen.asked, name .. " " .. value)
					end,
				}
			end)
			local first = roblox.Instance.new("TextButton")
			first.Parent = gui
			env.require("client/controllers/SoundController").start()
			return {
				first = first,
				screen = screen,
				add = function(inst)
					added(inst)
				end,
				tell = function(name, ...)
					table.clear(heard)
					listening[name](...)
					return table.concat(heard, " ")
				end,
				tap = function(key)
					table.clear(heard)
					Offline.tap(key)
					return table.concat(heard, " ")
				end,
			}
		end

		T.it("every key clicks, those that were there and those that come later", function()
			local s = start()
			T.eq(s.tap(s.first), "click")
			local later = roblox.Instance.new("TextButton")
			s.add(later)
			T.eq(s.tap(later), "click")
			s.add(roblox.Instance.new("Frame"))
			local quiet = roblox.Instance.new("TextButton")
			quiet:SetAttribute("Quiet", true)
			s.add(quiet)
			T.falsy(pcall(s.tap, quiet), "nothing listens to it")
		end)

		T.it("the key for what one hears: as it was last time, and every tap is kept", function()
			local s = start().screen
			s.state({ sound = "effects" })
			T.eq(s.mixer, "effects", "as the save has it")
			T.eq(s.key, "effects")
			T.eq(#s.asked, 0)
			s.press()
			T.eq(s.mixer, "none")
			s.press()
			T.eq(s.key, "all")
			T.eq(table.concat(s.asked, ", "), "RequestSound none, RequestSound all")
			T.truthy(string.find(s.hint, "everything"))
			s.state({ sound = "none" }) -- an answer to the tap before, which comes late
			T.eq(s.mixer, "all", "does not take the last tap back")
		end)

		T.it("speaks up for what the server says, once each time", function()
			local s = start()
			T.eq(s.tell("ActionResult", "build", true, nil, "garage_booth"), "buy")
			T.eq(s.tell("ActionResult", "build", false, "NOT_ENOUGH_CASH"), "")
			local function snap(n, ready)
				return { connections = table.create(n, {}), ready = ready }
			end
			T.eq(s.tell("SignalState", "a", snap(2)), "")
			T.eq(s.tell("SignalState", "b", snap(5)), "", "another studio")
			T.eq(s.tell("SignalState", "a", snap(3, true)), "plug ready")
			T.eq(s.tell("ClientState", { waiting = {}, active = {} }), "")
			T.eq(s.tell("ClientState", { waiting = { { id = 1 } }, active = {} }), "arrive")
			T.eq(s.tell("ClientState", { waiting = { { id = 1 } }, active = {} }), "")
			T.eq(s.tell("TradeState", { invite = { id = 3 } }), "ask")
			T.eq(s.tell("TutorialState", { index = 1 }), "")
			T.eq(s.tell("TutorialState", { index = 2 }), "step")
			T.eq(s.tell("TutorialState", nil), "reward")
			T.eq(s.tell("PlotState", { choosing = true, granted = 0 }), "")
			T.eq(s.tell("PlotState", { choosing = false, granted = 500 }), "reward")
			for _, name in { "SignalState", "ClientState", "TradeState", "PlotState" } do
				T.eq(s.tell(name, nil), "", name)
			end
		end)
	end)

	T.describe("Building", function()
		-- What a client hears while a studio goes up. `has`: whether there is a sheet.
		local function heardWhile(has, owner)
			local heard = {}
			local env = Offline.new({
				Sfx = {
					has = function()
						return has
					end,
					play = function(name, at, own)
						table.insert(heard, { name = name, at = at, own = own })
					end,
				},
			}, { Players = { LocalPlayer = { UserId = 7 } } })
			local later = {}
			env.task.delay = function(_, call)
				table.insert(later, call)
			end
			local world = roblox.Instance.new("Folder")
			env.services.Workspace = world
			local plots = roblox.Instance.new("Folder")
			plots.Parent = world
			local studios = roblox.Instance.new("Folder")
			studios.Name = "Studios"
			local lot = roblox.Instance.new("Folder")
			lot:SetAttribute("OwnerUserId", owner)
			lot.Parent = plots
			studios.Parent = lot
			local studio = roblox.Instance.new("Folder")
			studio:SetAttribute("Born", 1000)
			studio.Parent = studios
			local floor = roblox.Instance.new("Part")
			floor.Name = "StudioFloor"
			floor.CFrame = roblox.CFrame.new(7, 0, 9)
			floor.Parent = studio
			local Assemble = env.require("client/world/Assemble")
			Assemble.adopt(floor, plots)
			for _, call in later do
				call()
			end
			local old = 0
			for _, d in world:GetDescendants() do
				if d:IsA("Sound") then
					old += 1
				end
			end
			return heard, old
		end

		T.it("a studio is heard where it stands, when it goes up and when it is done", function()
			local heard, old = heardWhile(true)
			T.eq(#heard, 2)
			T.eq(heard[1].name, "rise")
			T.eq(heard[2].name, "land")
			T.near(heard[2].at.X, 7)
			T.eq(old, 0)
		end)

		T.it("knows whether the studio is the player's own", function()
			T.eq(heardWhile(true, 7)[1].own, true)
			T.eq(heardWhile(true, 8)[1].own, false)
			T.eq(heardWhile(true)[1].own, false)
		end)

		T.it("keeps the thud of before as long as there is no sheet", function()
			local heard, old = heardWhile(false)
			T.eq(#heard, 0)
			T.eq(old, 2)
		end)
	end)
end
