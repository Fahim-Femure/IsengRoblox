-- Loads every script of the client and the server on Roblox's own types, without Roblox (tests/lib/Offline), and
-- opens the lists, the train and the admin tools. A wrong property, a missing module or a typo at the top of a
-- file fails here. What needs input, physics or a camera is a stand-in and proves nothing.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Offline = require("./lib/Offline")

local STATE = {
	cash = 500,
	reputation = 20,
	items = {},
	cables = {},
	studios = { "garage_booth", "practice_room" },
	styles = {},
	stage = 2,
	shop = {},
	staff = {},
	quests = {},
	perks = {},
	boosts = {},
	bandsMet = {},
	collection = {},
	collectionValue = 0,
	priceCut = 0,
	tutorialDone = true,
	city = {
		id = "rock",
		moves = 0,
		equity = 3,
		bonuses = {},
		choices = { "jazz" },
		needs = {},
		ready = false,
		gain = 0,
	},
	admin = { unlimited = false, passes = {} },
}

-- A client whose PlayerGui is real and whose tweens end at once.
local function client(fakes)
	local gui = roblox.Instance.new("Folder")
	local sent = {}
	local function remote(name)
		return {
			FireServer = function(_, ...)
				table.insert(sent, { name, ... })
			end,
			OnClientEvent = { Connect = function() end },
		}
	end
	local services = {
		Players = {
			LocalPlayer = {
				WaitForChild = function()
					return gui
				end,
			},
			PlayerAdded = { Connect = function() end },
			PlayerRemoving = { Connect = function() end },
		},
		GuiService = {
			TopbarInset = { Height = 36, Min = roblox.Vector2.new(104, 0) },
			ReducedMotionEnabled = false,
			GetPropertyChangedSignal = function()
				return { Connect = function() end }
			end,
		},
		UserInputService = {
			GetStringForKeyCode = function()
				return "E"
			end,
			KeyboardEnabled = true,
			InputBegan = { Connect = function() end },
			InputEnded = { Connect = function() end },
			InputChanged = { Connect = function() end },
		},
		TextService = {
			GetTextSize = function(_, text, size)
				return roblox.Vector2.new(#text * size * 0.4, size)
			end,
		},
		TweenService = {
			Create = function(_, target, _, goal)
				return {
					Play = function()
						for key, value in goal do
							target[key] = value
						end
					end,
					Completed = { Wait = function() end, Connect = function() end },
				}
			end,
		},
	}
	local env = Offline.new(fakes, services, remote)
	return env, gui, sent
end

-- HudController without a HUD: what the lists need from it.
local function hud(gui)
	local panels = roblox.Instance.new("ScreenGui")
	panels.AbsoluteSize = Offline.screen
	panels.Parent = gui
	local said = {}
	return setmetatable({
		said = said,
		gui = function()
			return panels
		end,
		showMessage = function(text, kind)
			table.insert(said, { text, kind })
		end,
		isInStore = function()
			return false
		end,
	}, {
		__index = function()
			return function() end
		end,
	}),
		panels
end

local function modulesIn(folder)
	local list = {}
	for _, name in fs.readDir("src/" .. folder) do
		local module = string.match(name, "^(.*)%.luau$")
		if module and not string.find(module, "^init") then
			table.insert(list, folder .. "/" .. module)
		end
	end
	return list
end

-- Every text below `root`.
local function texts(root)
	local list = {}
	for _, inst in root:GetDescendants() do
		if inst:IsA("TextLabel") or inst:IsA("TextButton") then
			table.insert(list, inst.Text)
		end
	end
	return list
end

return function(T)
	T.describe("Every script", function()
		for _, folder in
			{ "client/ui", "client/world", "client/controllers", "server/lib", "server/services" }
		do
			T.it("in " .. folder .. " loads", function()
				local env = client()
				for _, path in modulesIn(folder) do
					local ok, err = pcall(env.require, path)
					T.truthy(ok, path .. ": " .. tostring(err))
				end
			end)
		end
	end)

	T.describe("Icons", function()
		T.it("can all be drawn, in every size", function()
			local env, gui = client()
			local Icons = env.require("client/ui/Icons")
			local art = env.require("shared/ui/IconArt")
			for name in art do
				for _, size in { 12, 24, 60 } do
					local icon = Icons.draw(gui, name, 0, 0, size)
					T.truthy(#icon:GetChildren() > 0, name)
					T.truthy(#icon:GetChildren() < 60, name .. ": " .. #icon:GetChildren())
				end
				local frame = roblox.Instance.new("Frame")
				Icons.fill(frame, name, roblox.Color3.new(1, 1, 1), 90)
				T.truthy(#frame:GetChildren() > 0)
			end
			local styles = env.require("shared/config/portStyles").styles
			for _, style in styles do
				Icons.port(gui, style, 0, 0, 15)
			end
		end)
	end)

	T.describe("The HUD", function()
		T.it(
			"is built on a phone and a computer, with the key of the admin tools only for an admin",
			function()
				for _, size in { { 1280, 720 }, { 844, 390 }, { 667, 375 } } do
					Offline.screen = roblox.Vector2.new(size[1], size[2])
					local env, gui = client({ ModelThumb = { new = function() end, show = function() end } })
					env.task.defer = function(run, ...)
						run(...)
					end
					local Hud = env.require("client/controllers/HudController")
					Hud.init()
					local pressed = 0
					Hud.onAdmin(function()
						pressed += 1
					end)
					Hud.setWallet(99999999, 1530)
					Hud.setQuests(2)
					Hud.setShop(true)
					local root = gui:FindFirstChild("SignalHud"):FindFirstChild("Root")
					local function shown(name)
						local key = root:FindFirstChild(name)
						T.truthy(key, name .. " is there")
						return key.Visible
					end
					T.truthy(shown("Quests") and shown("Shop"))
					T.falsy(shown("Admin"), "nobody else sees it")
					Hud.setAdmin(true)
					T.truthy(shown("Admin"))
					-- The three square keys stand under each other, clear of the edge and of each other.
					local last = -1
					for _, name in { "Quests", "Shop", "Admin" } do
						local x, y, w, h = Offline.place(root:FindFirstChild(name))
						T.truthy(y > last, name .. " is below the one before")
						T.truthy(w >= 44 and h >= 44, name .. " is large enough for a thumb")
						T.truthy(x > 0 and x + w <= size[1] and y + h <= size[2], name .. " is on the screen")
						last = y + h
					end
					Hud.setPlacing({ label = "Mic", ok = true })
					T.falsy(shown("Admin"), "not in the way while placing")
					Hud.setPlacing(nil)
					Hud.showMessage("Hello", "info")
					T.contains(texts(root), "Hello")
					T.eq(pressed, 0)
				end
				Offline.screen = roblox.Vector2.new(1280, 720)
			end
		)
	end)

	T.describe("The lists", function()
		T.it("show the Cash of a client, and keep their place when they are refreshed", function()
			local fakes = {}
			local env, gui = client(fakes)
			local fake, panels = hud(gui)
			fakes.HudController = fake
			fakes.ModelThumb = { new = function() end }
			local Panel = env.require("client/controllers/Panel")
			local row = {
				text = "Mika",
				sub = "Mic",
				cash = 1250,
				aside = "leaves in 0:20",
				model = "x",
				button = "Accept",
				enabled = true,
				mark = "PanelAccept",
			}
			Panel.open("Clients waiting", { row, { text = "More" } })
			T.truthy(Panel.isOpen("Clients waiting"))
			T.contains(texts(panels), "1,250")
			T.truthy(Panel.find("PanelAccept"), "the tutorial finds the key")
			T.truthy(Panel.find("PanelClose"))
			Panel.open("Clients waiting", {})
			T.eq(Panel.find("PanelAccept"), nil)
			local open = 0
			for _, child in panels:GetChildren() do
				open += if child.Name == "Panel" then 1 else 0
			end
			T.eq(open, 1)
			Panel.close()
			T.falsy(Panel.isOpen())
		end)

		T.it("every page of the admin tools opens, and asks only when it is told to", function()
			local fakes = {}
			local env, gui, sent = client(fakes)
			local fake, panels = hud(gui)
			local onAdmin
			fakes.HudController = fake
			fake.onAdmin = function(callback)
				onAdmin = callback
			end
			fakes.ModelThumb = { new = function() end }
			fakes.MoveController = { setBoost = function() end }
			fakes.Flight = {
				isOn = function()
					return false
				end,
			}
			fakes.CityController = { moveBy = function() end }
			fakes.StateController = {
				get = function()
					return STATE
				end,
				onChanged = function() end,
			}
			-- Presses are kept, to press them here.
			local presses = {}
			local Panel = env.require("client/controllers/Panel")
			local open = Panel.open
			Panel.open = function(title, rows)
				presses = rows
				open(title, rows)
			end
			env.require("client/controllers/AdminController").start()
			onAdmin()
			local main = presses
			T.truthy(#main > 6)
			local pages = 0
			for _, entry in main do
				if entry.button == "Open" then
					entry.onClick()
					T.truthy(#presses > 1, entry.text)
					T.eq(presses[1].text, "Back")
					T.truthy(#texts(panels) > 3)
					pages += 1
				end
			end
			T.truthy(pages >= 6, pages .. " pages")
			T.eq(#sent, 0, "looking changes nothing")
		end)
	end)

	T.describe("Running", function()
		-- create.roblox.com, Player.DevEnableMouseLock: "It can not be set client-side."
		local function player()
			local values = { DevEnableMouseLock = true }
			return values,
				setmetatable({ WaitForChild = function() end }, {
					__index = values,
					__newindex = function(_, key)
						error("the client may not set " .. key)
					end,
				})
		end

		T.it("starts without setting anything only the server may set", function()
			local fakes = { HudController = {}, PlacementController = {}, WiringController = {} }
			local env = client(fakes)
			local _, me = player()
			local bound = 0
			env.services.Players.LocalPlayer = me
			env.services.RunService = {
				BindToRenderStep = function()
					bound += 1
				end,
			}
			env.require("client/controllers/MoveController").start()
			T.eq(bound, 1)
		end)

		T.it("the server turns Shift Lock off, for players who are there and for those who come", function()
			local here, coming = {}, {}
			local join
			local env = client()
			env.services.Players = {
				GetPlayers = function()
					return { here }
				end,
				PlayerAdded = {
					Connect = function(_, callback)
						join = callback
					end,
				},
			}
			env.require("server/services/MovementService").start()
			join(coming)
			T.eq(here.DevEnableMouseLock, false)
			T.eq(coming.DevEnableMouseLock, false)
		end)
	end)

	T.describe("Prompts in the world", function()
		T.it(
			"say what can be done, wide enough for the words, and are gone when they are taken away",
			function()
				local env, gui = client()
				local Prompts = env.require("client/world/Prompts")
				local desk = roblox.Instance.new("Part")
				local kinds = roblox.Enum.ProximityPromptInputType
				for _, input in { kinds.Keyboard, kinds.Touch } do
					local prompt = Prompts.new(
						desk,
						{ object = "Reception", action = "Staff", reach = 9 },
						function() end
					)
					T.eq(prompt.MaxActivationDistance, 9)
					local remove = Prompts.draw(prompt, input, gui)
					local drawn = gui:FindFirstChild("Prompt")
					T.contains(texts(drawn), "Reception")
					T.contains(texts(drawn), "Staff")
					T.eq(
						table.find(texts(drawn), "E") ~= nil,
						input == kinds.Keyboard,
						"a key only where there are keys"
					)
					T.truthy(drawn.Size.Y.Offset >= 44, "a thumb hits it")
					local key = drawn:FindFirstChild("Plate"):FindFirstChild("Key")
					T.truthy(drawn.Size.X.Offset > key.Size.X.Offset + 30)
					remove()
					T.eq(gui:FindFirstChild("Prompt"), nil)
				end
			end
		)
	end)

	T.describe("The train", function()
		T.it("covers the whole screen, and is gone after it opened", function()
			for _, size in { { 1280, 720 }, { 844, 390 }, { 600, 1100 } } do
				Offline.screen = roblox.Vector2.new(size[1], size[2])
				local env, gui = client()
				local Curtain = env.require("client/ui/Curtain")
				Curtain.close("Your studio", "Music Store")
				local screen = gui:FindFirstChild("Curtain")
				T.truthy(screen, "there")
				local lx, _, lw = Offline.place(screen:FindFirstChild("LeftDoor"))
				local rx, ry, rw, rh = Offline.place(screen:FindFirstChild("RightDoor"))
				T.truthy(lx <= 0 and lx + lw >= rx, "no gap between the doors")
				T.truthy(rx + rw >= size[1] and ry <= 0 and ry + rh >= size[2], "nor at the side")
				Curtain.open()
				T.eq(gui:FindFirstChild("Curtain"), nil)
				Curtain.close("Rock City", "Jazz Quarter")
				Curtain.remove()
				T.eq(gui:FindFirstChild("Curtain"), nil)
			end
			Offline.screen = roblox.Vector2.new(1280, 720)
		end)
	end)
end
