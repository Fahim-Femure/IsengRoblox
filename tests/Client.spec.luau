-- Loads every script of the client and the server on Roblox's own types, without Roblox (tests/lib/Offline), and
-- opens the lists, the train and the admin tools. A wrong property, a missing module or a typo at the top of a
-- file fails here. What needs input, physics or a camera is a stand-in and proves nothing.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Bands = require("../src/shared/clients/Bands")
local Needs = require("../src/shared/studio/Needs")
local Offline = require("./lib/Offline")

local STATE = {
	cash = 500,
	reputation = 20,
	items = {},
	cables = {},
	studios = { "garage_booth", "practice_room" },
	sites = {
		garage_booth = { x = 142, z = 56, r = 0, value = 0 },
		practice_room = { x = 224, z = 56, r = 0, value = 200 },
	},
	kinds = {
		{ id = "garage_booth", price = 250 },
		{ id = "practice_room", price = 900 },
		{ id = "band_room", price = 6000 },
		{ id = "recording_studio", price = 25000 },
		{ id = "pro_studio", price = 90000 },
	},
	moneyScale = 3,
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
	local listening = {}
	local function remote(name)
		return {
			FireServer = function(_, ...)
				table.insert(sent, { name, ... })
			end,
			OnClientEvent = {
				Connect = function(_, callback)
					listening[name] = listening[name] or {}
					table.insert(listening[name], callback)
				end,
			},
		}
	end
	-- What the server says.
	local function tell(name, ...)
		for _, callback in listening[name] or {} do
			callback(...)
		end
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
			TouchPinch = { Connect = function() end },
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
	return env, gui, sent, tell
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
		hint = function(_, text)
			table.insert(said, { text, "info" })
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
					T.truthy(#icon:GetChildren() < 80, name .. ": " .. #icon:GetChildren())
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

		T.it("a sticker is a picture where it is large enough, and a flat drawing where it is not", function()
			local env, gui = client()
			local Icons = env.require("client/ui/Icons")
			local n = 0
			for _, file in fs.readDir("src/shared/ui/stickers") do
				local name = string.gsub(file, "%.luau$", "")
				n += 1
				T.truthy(Icons.isSticker(name), name)
				local view = Icons.draw(gui, name, 0, 0, 40):FindFirstChildOfClass("ViewportFrame")
				T.truthy(view, name)
				local parts = view:FindFirstChildOfClass("Model"):GetChildren()
				T.truthy(#parts > 20 and #parts < 260, name .. ": " .. #parts .. " parts")
				T.truthy(view:FindFirstChildOfClass("Camera"), name)
			end
			T.eq(n, 41)
			for _, name in
				{ "cash", "reputation", "cases", "stage", "passes", "boosts", "city", "admin", "vip" }
			do
				T.eq(Icons.draw(gui, name, 0, 0, 16):FindFirstChildOfClass("ViewportFrame"), nil, name)
			end
			T.falsy(Icons.isSticker("check"))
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
						local key = root:FindFirstChild("LeftKeys"):FindFirstChild(name)
						T.truthy(key, name .. " is there")
						return key.Visible and root:FindFirstChild("LeftKeys").Visible
					end
					T.truthy(shown("Quests") and shown("Shop"))
					T.falsy(shown("Admin"), "nobody else sees it")
					Hud.setAdmin(true)
					T.truthy(shown("Admin"))
					-- The keys on the left stand under each other, clear of the edge and of each other, and look like
					-- those on the right.
					local last = -1
					local _, _, tileW = Offline.place(root:FindFirstChild("Keys"):FindFirstChild("Clients"))
					for _, name in { "Shop", "Quests", "Studios", "Admin" } do
						local x, y, w, h = Offline.place(root:FindFirstChild("LeftKeys"):FindFirstChild(name))
						T.eq(w, tileW, "as wide as Clients")
						T.truthy(x + w < size[1] / 3, name .. " is on the left")
						T.truthy(y > last, name .. " is below the one before")
						T.truthy(w >= 44 and h >= 44, name .. " is large enough for a thumb")
						T.truthy(x > 0 and x + w <= size[1] and y + h <= size[2], name .. " is on the screen")
						last = y + h
					end
					local row = {}
					for i = 1, 9 do
						row[i] = { id = "garage_booth_" .. i, name = "Garage " .. i, status = "free" }
					end
					Hud.setSignal({ studioId = "garage_booth_7", score = 0, goal = 50 })
					T.eq(root:FindFirstChild("ClientCard"), nil, "no card of the client on the HUD")
					Hud.setStudios(row)
					local scroll = root:FindFirstChild("StudioKeys"):FindFirstChild("Row")
					T.truthy(scroll, "nine studios can be pushed to the side")
					T.eq(#scroll:GetChildren(), 9)
					T.truthy(scroll.CanvasPosition.X > 0, "to the one on screen")
					Hud.setStudios({ row[1], row[2] })
					T.falsy(root:FindFirstChild("StudioKeys"):FindFirstChild("Row"))
					-- The key for the roofs stands beside the one for the view, out of the way of every other.
					local toggled = 0
					Hud.onRoof(function()
						toggled += 1
					end)
					local function roof()
						return root:FindFirstChild("Keys"):FindFirstChild("Roof")
					end
					T.falsy(roof().Visible, "not before the server has said how they are")
					Hud.setRoof(true)
					T.truthy(roof().Visible)
					T.contains(texts(roof()), "Roof on")
					Hud.setRoof(false)
					T.contains(texts(roof()), "Roof off")
					Offline.tap(roof())
					T.eq(toggled, 1)
					local rx, ry, rw, rh = Offline.place(roof())
					T.truthy(rw >= 44 and rh >= 44)
					for _, key in
						{ "Keys/Clients", "Keys/Travel", "Keys/Gear", "Keys/View", "LeftKeys", "Banners" }
					do
						local at = root
						for _, name in string.split(key, "/") do
							at = at:FindFirstChild(name)
						end
						local x, y, w, h = Offline.place(at)
						local apart = x >= rx + rw or x + w <= rx or y >= ry + rh or y + h <= ry
						T.truthy(apart, key .. " on " .. size[1] .. " x " .. size[2])
					end
					T.truthy(
						ry + rh <= size[2] - (if size[2] < 500 then 90 else 0),
						"clear of the jump button"
					)
					-- The key for the sound, beside the left column.
					local key = root:FindFirstChild("Sound")
					local pressedSound = 0
					Hud.onSound(function()
						pressedSound += 1
					end)
					Offline.tap(key)
					T.eq(pressedSound, 1)
					local sx, sy, sw, sh = Offline.place(key)
					T.truthy(sw >= 44 and sh >= 44, "large enough for a thumb")
					for _, name in { "LeftKeys", "Keys", "Banners", "StudioKeys", "Wallet" } do
						local x, y, w, h = Offline.place(root:FindFirstChild(name))
						local apart = x >= sx + sw or x + w <= sx or y >= sy + sh or y + h <= sy
						T.truthy(apart, "sound on " .. name .. ", " .. size[1] .. " x " .. size[2])
					end
					Hud.setRackControls(true)
					T.eq(root:FindFirstChild("Sound").Visible, size[2] >= 500, "not over the sockets")
					T.falsy(roof().Visible, "the close-up has none anyway")
					Hud.setRackControls(false)
					T.truthy(roof().Visible)
					Hud.setStudios({})
					T.falsy(roof().Visible, "nothing to put a roof on")
					Hud.setStudios({ row[1], row[2] })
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

	T.describe("While something is in the hand (audit A2)", function()
		local STEP = { id = "build_studio", text = "Put it anywhere.", index = 2, total = 7 }
		-- The HUD of a new player with a studio in the hand.
		local function placing(isMouse, size)
			Offline.screen = roblox.Vector2.new(size[1], size[2])
			local env, gui = client({
				ModelThumb = { new = function() end, show = function() end },
				Pointer = {
					isMouse = function()
						return isMouse
					end,
				},
			})
			env.task.defer = function(run, ...)
				run(...)
			end
			env.task.spawn = env.task.defer
			local Hud = env.require("client/controllers/HudController")
			Hud.init()
			Hud.setTutorial(STEP)
			Hud.setWallet(400, 0)
			Hud.setPlacing({ label = "Garage Booth", ok = true })
			Offline.screen = roblox.Vector2.new(1280, 720)
			return Hud, gui:FindFirstChild("SignalHud"):FindFirstChild("Root")
		end

		T.it("a finger has a key to put it down, a mouse has not: the thing would follow it there", function()
			local touch, touchRoot = placing(false, { 800, 360 })
			T.truthy(touch.find("Place"))
			T.contains(texts(touchRoot), "Garage Booth")
			local mouse, mouseRoot = placing(true, { 1366, 768 })
			T.eq(mouse.find("Place"), nil)
			T.contains(texts(mouseRoot), "Garage Booth\nClick to put it here")
			mouse.setPlacing({ label = "This stays free", ok = false })
			T.contains(texts(mouseRoot), "This stays free")
		end)

		T.it("the tutorial says what to do with it, and the goal waits", function()
			local Hud, root = placing(true, { 1366, 768 })
			T.eq(Hud.isTeaching(), true)
			local box = root:FindFirstChild("Banners"):FindFirstChild("Tutorial")
			T.eq(box.Visible, true)
			T.contains(texts(box), "Put it anywhere.")
			Hud.setTutorial(nil)
			Hud.setGoal({ name = "Practice Room", price = 400, cash = 10, ready = false })
			T.eq(root:FindFirstChild("Banners"):FindFirstChild("Tutorial").Visible, false)
			Hud.setPlacing(nil)
			T.eq(root:FindFirstChild("Banners"):FindFirstChild("Tutorial").Visible, true)
		end)

		T.it(
			"the bar for the cables is there where cables are (audit C5), and no message under a key (C10)",
			function()
				local Hud, root = placing(true, { 1366, 768 })
				Hud.setPlacing(nil)
				local function bar()
					return root:FindFirstChild("WiringBar") ~= nil
				end
				T.eq(bar(), false, "not on the street")
				Hud.setAtStudio(true)
				T.eq(bar(), true)
				Hud.setAtStudio(false)
				T.eq(bar(), false)
				Hud.setRackControls(true)
				T.eq(bar(), true, "the close-up has it wherever the player stands")
				Hud.setRackControls(false)
				T.eq(bar(), false)
				local function under()
					return -root:FindFirstChild("Message").Position.Y.Offset
				end
				local before = under()
				Hud.setInStore(true)
				T.truthy(under() >= before + 46, "over the key to browse")
			end
		)

		T.it(
			"in the close-up on a phone only what helps with the cables is on the screen (audit C1)",
			function()
				for _, isPhone in { true, false } do
					local before = Offline.screen
					local Hud, root = placing(false, if isPhone then { 800, 360 } else { 1366, 768 })
					Offline.screen = if isPhone
						then roblox.Vector2.new(800, 360)
						else roblox.Vector2.new(1366, 768)
					Hud.setPlacing(nil)
					local function shown(name)
						return root:FindFirstChild("Banners"):FindFirstChild(name).Visible
					end
					Hud.setClientBanner({ title = "Ava is here", hint = "Signal 0, goal 55" })
					T.eq(shown("ActiveClient"), true, "while walking")
					Hud.setRackControls(true)
					T.eq(shown("Tutorial"), true)
					T.eq(shown("ActiveClient"), not isPhone, "the tutorial says what to do")
					T.eq(root:FindFirstChild("WiringBar") == nil, isPhone, "and which cable")
					Hud.setClientBanner({ title = "Ava is ready", hint = "Signal 60, goal 55", ready = true })
					T.eq(shown("ActiveClient"), true, "with the key to start")
					Hud.setClientBanner({ title = "Ava is here", hint = "Signal 0, goal 55" })
					Hud.setTutorial(nil)
					T.eq(shown("ActiveClient"), true)
					T.truthy(root:FindFirstChild("WiringBar"))
					Hud.setGoal({ name = "Practice Room", price = 400, cash = 10, ready = false })
					T.eq(shown("Tutorial"), not isPhone, "the goal waits until they walk again")
					Hud.setRackControls(false)
					T.eq(shown("Tutorial"), true)
					Offline.screen = before
				end
			end
		)

		T.it("a room to fill is a goal in the Music Store too, the next building is not", function()
			local Hud, root = placing(true, { 1366, 768 })
			Hud.setPlacing(nil)
			Hud.setTutorial(nil)
			local box = root:FindFirstChild("Banners"):FindFirstChild("Tutorial")
			local pressed = 0
			Hud.onUpgrade(function()
				pressed += 1
			end)
			Hud.setGoal({
				title = "Fill the Practice Room",
				value = "It is all in your Inventory",
				good = true,
				key = "Place it",
				keyInStore = "Go home",
			})
			T.eq(box.Visible, true)
			T.contains(texts(box), "Fill the Practice Room")
			T.contains(texts(box), "Place it")
			Offline.tap(box:FindFirstChild("Upgrade", true))
			T.eq(pressed, 1)
			local told = 0
			Hud.onSignal(function()
				told += 1
			end)
			Hud.setInStore(true)
			T.eq(told, 1, "the banner of the clients looks again")
			box = root.Parent:FindFirstChild("Root"):FindFirstChild("Banners"):FindFirstChild("Tutorial")
			T.eq(box.Visible, true)
			T.contains(texts(box), "Go home")
			T.notContains(texts(box), "Place it")
			Hud.setGoal({ name = "Band Room", price = 16000, cash = 10, ready = false })
			T.eq(box.Visible, false)
		end)
	end)

	T.describe("One window at a time (audit C3)", function()
		T.it("whoever opens one closes the others, but not what it stands in front of", function()
			local env = client({})
			local Windows = env.require("client/ui/Windows")
			local open = {}
			for _, name in { "List", "Map", "Shelf" } do
				Windows.register(name, {
					close = function()
						open[name] = nil
					end,
					isOpen = function()
						return open[name] == true
					end,
				})
			end
			local function show(name, keep)
				Windows.opening(name, keep)
				open[name] = true
				local names = {}
				for one in open do
					table.insert(names, one)
				end
				table.sort(names)
				return table.concat(names, " ")
			end
			T.eq(Windows.isCovered(), false)
			T.eq(show("List"), "List")
			T.eq(show("Map"), "Map")
			T.eq(Windows.isCovered(), true)
			T.eq(Windows.isCovered("Map"), false, "only by itself")
			T.eq(show("Shelf"), "Shelf")
			T.eq(show("List", "Shelf"), "List Shelf")
			T.eq(show("List", "Shelf"), "List Shelf", "drawn again")
			T.eq(show("Map"), "Map")
		end)
	end)

	T.describe("The lists", function()
		T.it("keep their pictures when only the words change (audit C11)", function()
			local made = 0
			local fakes = {
				ModelThumb = {
					new = function(parent)
						made += 1
						local view = roblox.Instance.new("ViewportFrame")
						view.Parent = parent
						return view
					end,
				},
			}
			local env, gui = client(fakes)
			local fake, panels = hud(gui)
			fakes.HudController = fake
			local Panel = env.require("client/controllers/Panel")
			Panel.open(
				"Studios",
				{ { text = "Garage", model = "garage" }, { text = "Hall", model = "hall" } }
			)
			local before = panels:FindFirstChild("ViewportFrame", true)
			T.eq(made, 2)
			Panel.open(
				"Studios",
				{ { text = "Garage, taken", model = "garage" }, { text = "Hall", model = "hall" } }
			)
			T.eq(made, 2, "nothing is drawn twice")
			T.contains(texts(panels), "Garage, taken")
			T.eq(panels:FindFirstChild("ViewportFrame", true), before)
			Panel.open(
				"Studios",
				{ { text = "Garage", model = "garage" }, { text = "Tower", model = "tower" } }
			)
			T.eq(made, 3, "only the new one")
			Panel.open("Others", { { text = "Garage", model = "garage" } })
			T.eq(made, 4, "another list has its own")
			local lists = 0
			for _, child in panels:GetChildren() do
				lists += if child.Name == "Panel" then 1 else 0
			end
			T.eq(lists, 1)
		end)

		T.it("are as high as what is in them, and never higher than the screen", function()
			local fakes = { ModelThumb = { new = function() end } }
			local env, gui = client(fakes)
			local fake, panels = hud(gui)
			fakes.HudController = fake
			local Panel = env.require("client/controllers/Panel")
			local function high(count)
				local rows = {}
				for i = 1, count do
					rows[i] = { text = "Row " .. i, sub = "x" }
				end
				Panel.open("List of " .. count, rows)
				return panels:FindFirstChild("Panel").Size.Y.Offset
			end
			local two, four, many = high(2), high(4), high(40)
			T.truthy(two < four and four < many)
			T.truthy(two >= 72 + 2 * 66, "both rows can be seen")
			T.truthy(four >= 72 + 4 * 66)
			T.truthy(many <= 0.87 * Offline.screen.Y)
		end)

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
			T.contains(texts(panels), "1.25K")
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

		T.it("the shop shows a picture and the price of everything, by tab", function()
			local fakes = {}
			local env, gui, sent = client(fakes)
			local fake, panels = hud(gui)
			local openShop, onState
			fake.onShop = function(callback)
				openShop = callback
			end
			fakes.HudController = fake
			local state = table.clone(STATE)
			state.admin, state.perks, state.boosts, state.moneyScale = {}, { vip = true }, { boost = 60 }, 35
			state.cases = { owned = { forgefire = true }, stage = { left = "forgefire" }, allowed = "no" }
			fakes.StateController = {
				get = function()
					return state
				end,
				onChanged = function(callback)
					onState = callback
				end,
			}
			local ShopView = env.require("client/ui/ShopView")
			local shown
			local open = ShopView.open
			ShopView.open = function(...)
				shown = select(2, ...)
				return open(...)
			end
			env.require("client/controllers/RobuxController").start()
			onState(state)
			openShop()
			local config = env.require("shared/config/robux")
			local seen = {}
			for _, tab in table.clone(shown.tabs) do
				if shown.tab ~= tab.id then
					shown.onTab(tab.id)
				end
				T.eq(shown.tab, tab.id)
				for _, card in shown.cards do
					seen[card.key] = card
					local frame = panels:FindFirstChild("Card_" .. card.key, true)
					T.truthy(frame:FindFirstChild("Icon_" .. card.art), "a picture of " .. card.key)
					T.eq(
						frame:FindFirstChild("Robux", true) ~= nil,
						card.price ~= nil and card.price.robux ~= nil
					)
				end
			end
			for _, list in { config.passes, config.products } do
				for _, entry in list do
					local card = seen[entry.key]
					if entry.case then
						T.eq(card, nil, entry.key .. " has a place of its own in town")
					else
						T.truthy(card, entry.key .. " is nowhere")
						T.eq(card.price.robux, if entry.key == "vip" then nil else entry.price)
					end
				end
			end
			T.truthy(string.find(seen.boost.news, "1:00"), seen.boost.news)
			T.eq(seen.cash_small.gain, "+175K Cash", "as much as it is for this player")
			T.eq(#sent, 0)
			seen.cash_small.price.onClick()
			T.eq(#sent, 1)
			shown.onClose()
			T.falsy(ShopView.isOpen(panels))
		end)

		T.it(
			"the window of the cases: one case, all of them, and the own stage; not with the shop",
			function()
				local fakes = {}
				local env, gui = client(fakes)
				local fake, panels = hud(gui)
				fakes.HudController = fake
				fakes.CaseAura = { start = function() end }
				local used
				fakes.CaseHall = {
					start = function(callback)
						used = callback
					end,
				}
				fakes.OwnPlot = { watch = function() end }
				local onState = {}
				local state = table.clone(STATE)
				state.admin, state.perks, state.boosts, state.moneyScale = {}, {}, {}, 1
				state.cases = { owned = {}, stage = {}, allowed = "yes" }
				fakes.StateController = {
					get = function()
						return state
					end,
					onChanged = function(callback)
						table.insert(onState, callback)
					end,
				}
				local ShopView = env.require("client/ui/ShopView")
				env.require("client/controllers/RobuxController").start()
				env.task.spawn = function(f, ...)
					f(...)
				end
				env.require("client/controllers/CaseController").start()
				local function push()
					for _, callback in onState do
						callback(state)
					end
				end
				push()
				T.falsy(ShopView.isOpen(panels, "Encore"))
				used("violin")
				local frame = panels:FindFirstChild("Encore")
				T.truthy(frame, "the podium of the violin case")
				T.truthy(frame:FindFirstChild("Card_thornrose", true))
				T.contains(texts(frame), "80%")
				T.contains(texts(frame), "20%")
				T.eq(frame:FindFirstChild("Tab_stage"), nil, "nothing to put on a stage yet")
				env.require("client/controllers/CaseController").open("cases")
				T.truthy(panels:FindFirstChild("Encore"):FindFirstChild("Card_guitar", true))
				state.cases = { owned = { thornrose = true }, stage = {}, allowed = "yes" }
				push()
				T.truthy(panels:FindFirstChild("Encore"):FindFirstChild("Tab_stage"), "now there is")
				env.require("client/controllers/CaseController").open("stage")
				T.contains(texts(panels:FindFirstChild("Encore")), "Put on stage")
				env.require("client/controllers/RobuxController").open(nil)
				T.truthy(ShopView.isOpen(panels))
				T.falsy(ShopView.isOpen(panels, "Encore"), "one window at a time")
			end
		)

		T.it("the Teleport key shows where one can go, and which place this is", function()
			local env, gui = client({})
			local _, panels = hud(gui)
			local TravelView = env.require("client/ui/TravelView")
			local went, closed = nil, false
			TravelView.open(panels, {
				{ id = "home", name = "Home", about = "Your studios.", here = true },
				{ id = "cases", name = "Encore cases", about = "Six cases.", here = false },
				{ id = "store", name = "Music Store", about = "Gear.", here = false },
			}, function(id)
				went = id
			end, function()
				closed = true
			end)
			T.truthy(TravelView.isOpen(panels))
			local words = texts(panels:FindFirstChild("Teleport"))
			T.contains(words, "You are here")
			T.contains(words, "Encore cases")
			for _, id in { "home", "cases", "store" } do
				local card = panels:FindFirstChild("Card_" .. id, true)
				T.truthy(card:FindFirstChildWhichIsA("ViewportFrame", true), "a picture of " .. id)
				T.truthy(TravelView.find(panels, id), id)
			end
			T.truthy(TravelView.find(panels, "close"))
			TravelView.close(panels)
			T.falsy(TravelView.isOpen(panels))
			T.eq(TravelView.find(panels, "store"), nil)
			T.eq(went, nil)
			T.falsy(closed)
		end)

		T.it("a row says what it brings in letters larger than all others", function()
			local fakes = {}
			local env, gui = client(fakes)
			local fake, panels = hud(gui)
			fakes.HudController = fake
			fakes.ModelThumb = { new = function() end }
			local Panel = env.require("client/controllers/Panel")
			for _, gain in { "+20% Cash", "4 cables per second", "Clients pay x10K", "+3 Reputation" } do
				Panel.open("Upgrades", {
					{
						text = "Train Omar",
						gain = gain,
						sub = "Now slower.",
						model = "x",
						button = "Train",
						cost = 5e6,
						enabled = true,
					},
				})
				local plate = panels:FindFirstChild("Gain", true)
				T.truthy(plate, gain)
				T.contains(texts(plate), gain)
				local size = plate:FindFirstChildWhichIsA("TextLabel").TextSize
				for _, label in plate.Parent:GetDescendants() do
					if label:IsA("TextLabel") and label.Text ~= gain then
						local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
						T.truthy((if limit then limit.MaxTextSize else label.TextSize) < size, label.Text)
					end
				end
			end
			Panel.close()
		end)

		T.it(
			"the store: every section on every screen, with what each thing brings in large letters",
			function()
				local env, gui = client({})
				local _, panels = hud(gui)
				local StoreView = env.require("client/ui/StoreView")
				local Store = env.require("shared/store/Store")
				local store = env.require("shared/config/store")
				local Theme = env.require("client/ui/Theme")
				local player =
					{ cash = 1e6, reputation = 500, items = {}, cables = {}, shop = {}, priceCut = 0 }
				local function lookOf(item)
					return { state = Store.stateOf(item, player), player = player }
				end
				local none = function() end
				local calls = { open = none, buy = none, close = none, count = 1, setCount = none }
				for _, size in { roblox.Vector2.new(1280, 720), roblox.Vector2.new(844, 390) } do
					Offline.screen = size
					local short = size.Y < 500
					for _, section in store.sections do
						local frame = StoreView.panel(
							panels,
							section,
							Store.tabs(false),
							lookOf,
							player,
							short,
							size / Theme.scale(),
							calls,
							60,
							100
						)
						local cards = frame:FindFirstChild("Cards")
						for _, item in section.items do
							local card = cards:FindFirstChild(item.id)
							T.truthy(card, item.id)
							T.contains(texts(card), Store.gain(item), item.id)
							local label = card:FindFirstChild("Gain"):FindFirstChildWhichIsA("TextLabel")
							for _, other in card:GetChildren() do
								if other:IsA("TextLabel") and other.Text ~= (item.brief or item.name) then
									T.truthy(
										other.TextSize <= label.TextSize + 3,
										item.id .. ": nothing is louder than what it brings: " .. other.Text
									)
								end
							end
							T.eq(card:FindFirstChild("Level") ~= nil, item.level ~= nil, item.id)
						end
						frame:Destroy()
					end
					-- The cashier: a card for everything, but only the pictures that can be seen.
					local all = Store.tabs(true)[1]
					local counter = StoreView.panel(
						panels,
						all,
						Store.tabs(true),
						lookOf,
						player,
						short,
						size / Theme.scale(),
						calls,
						60,
						100
					)
					T.truthy(counter:FindFirstChild(Store.ALL), "a tab with everything")
					local drawn, cards = 0, counter:FindFirstChild("Cards")
					for _, item in all.items do
						local card = cards:FindFirstChild(item.id)
						T.truthy(card and card:FindFirstChild("Gain"), item.id)
						drawn += if card:FindFirstChild("PictureBox") then 1 else 0
					end
					T.truthy(drawn >= 3 and drawn <= 30, drawn .. " pictures of " .. #all.items)
					counter:Destroy()
					for _, id in { "drums_headliner", "mixer_2ch" } do
						local section = Store.sectionOf(id)
						for _, item in section.items do
							if item.id == id then
								local frame =
									StoreView.card(panels, item, lookOf(item), short, 460, none, none, none)
								T.contains(texts(frame), Store.gain(item))
								frame:Destroy()
							end
						end
					end
				end
				Offline.screen = roblox.Vector2.new(1280, 720)
			end
		)

		T.it("an open section of the store leaves the wallet and the banners alone (audit C2)", function()
			local env, gui = client({})
			local _, panels = hud(gui)
			local StoreView = env.require("client/ui/StoreView")
			local Store = env.require("shared/store/Store")
			local none = function() end
			local player = { cash = 100, reputation = 0, items = {}, cables = {}, shop = {}, priceCut = 0 }
			for _, top in { 60, 132 } do
				for _, size in { { 1067, 600 }, { 1200, 675 } } do
					for _, section in Store.tabs(true) do
						local panel = StoreView.panel(
							panels,
							section,
							Store.tabs(true),
							function(item)
								return { state = Store.stateOf(item, player), player = player, count = 1 }
							end,
							player,
							false,
							roblox.Vector2.new(size[1], size[2]),
							{ open = none, buy = none, close = none, count = 1, setCount = none },
							60,
							104,
							top
						)
						local _, y, _, h = Offline.place(panel)
						T.truthy(y >= top, section.name .. " begins below them")
						T.truthy(y + h <= size[2], section.name .. " ends on the screen")
						T.truthy(h > 330, "a whole card can be seen")
						panel:Destroy()
					end
				end
			end
		end)

		T.it("the store sells several at once: the number goes up and down, and the price with it", function()
			local env, gui = client({})
			local _, panels = hud(gui)
			local StoreView = env.require("client/ui/StoreView")
			local Store = env.require("shared/store/Store")
			local Money = env.require("shared/economy/Money")
			local most = env.require("shared/config/economy").buyMost
			local player = { cash = 1e9, reputation = 500, items = {}, cables = {}, shop = {}, priceCut = 0 }
			local function find(id)
				for _, item in Store.sectionOf(id).items do
					if item.id == id then
						return item
					end
				end
				return nil
			end
			local mic = find("mic_dynamic")
			local function look(item, count)
				return { state = Store.stateOf(item, player, nil, count), player = player, count = count }
			end
			local none = function() end
			for _, short in { true, false } do
				for _, room in { 330, 470 } do
					for _, count in { 1, 7, most } do
						local set
						local frame = StoreView.card(
							panels,
							mic,
							look(mic, count),
							short,
							room,
							none,
							none,
							function(to)
								set = to
							end
						)
						local amount = frame:FindFirstChild("Amount")
						T.eq(amount:FindFirstChild("Count").Text, tostring(count))
						T.contains(
							texts(frame:FindFirstChild("Buy")),
							Money.short(Store.price(mic, player, count))
						)
						T.eq(amount:FindFirstChild("Less").Interactable, count > 1, "never none")
						T.eq(amount:FindFirstChild("More").Interactable, count < most)
						if count == 7 then
							Offline.tap(amount:FindFirstChild("Less"))
							T.eq(set, 6)
							Offline.tap(amount:FindFirstChild("More"))
							T.eq(set, 8)
						end
						-- Side by side, inside the card.
						local ax, _, aw = Offline.place(amount)
						local bx, _, bw = Offline.place(frame:FindFirstChild("Buy"))
						local fx, _, fw = Offline.place(frame)
						T.truthy(
							ax + aw < bx and bx + bw < fx + fw and bw > 100,
							short and "phone" or "desktop"
						)
						frame:Destroy()
					end
				end
			end
			-- Nobody needs seven of the same cable, nor of what is still locked.
			local cable = find("xlr_premium")
			for _, item in { cable } do
				local frame = StoreView.card(panels, item, look(item, 7), true, 470, none, none, none)
				T.eq(frame:FindFirstChild("Amount"), nil)
				T.contains(texts(frame:FindFirstChild("Buy")), Money.short(Store.price(item, player)))
				frame:Destroy()
			end
			player.reputation = 0
			local locked = find("mixer_8ch")
			local frame = StoreView.card(panels, locked, look(locked, 7), true, 470, none, none, none)
			T.eq(frame:FindFirstChild("Amount"), nil)
			frame:Destroy()

			-- In a list one number counts for every card, and each says it.
			player.reputation = 500
			for _, size in { roblox.Vector2.new(1280, 720), roblox.Vector2.new(844, 390) } do
				Offline.screen = size
				local bought, set
				local section = Store.sectionOf("mic_dynamic")
				local panel = StoreView.panel(
					panels,
					section,
					Store.tabs(false),
					function(item)
						return look(item, 3)
					end,
					player,
					size.Y < 500,
					size,
					{
						open = none,
						buy = function(item)
							bought = item
						end,
						close = none,
						count = 3,
						setCount = function(to)
							set = to
						end,
					},
					60,
					100
				)
				local card = panel:FindFirstChild("Cards"):FindFirstChild("mic_dynamic")
				T.contains(texts(card), "Buy 3")
				Offline.tap(card:FindFirstChild("Buy"))
				T.eq(bought, mic)
				Offline.tap(panel:FindFirstChild("Amount"):FindFirstChild("More"))
				T.eq(set, 4)
				-- The cards end above the line with the number.
				local _, cy, _, ch = Offline.place(panel:FindFirstChild("Cards"))
				local _, ay, _, ah = Offline.place(panel:FindFirstChild("Amount"))
				local _, py, _, ph = Offline.place(panel)
				T.truthy(cy + ch <= ay and ay + ah <= py + ph)
				panel:Destroy()
			end
			Offline.screen = roblox.Vector2.new(1280, 720)
		end)

		T.it("a case shows every chance before it is bought, and opens on the whole screen", function()
			local fakes = {}
			local env, gui, sent = client(fakes)
			local fake, panels = hud(gui)
			fakes.HudController = fake
			local state = table.clone(STATE)
			state.cases = { owned = { forgefire = true }, stage = {}, allowed = "yes" }
			fakes.StateController = {
				get = function()
					return state
				end,
			}
			local CaseController = env.require("client/controllers/CaseController")
			local ShopView = env.require("client/ui/ShopView")
			local config = env.require("shared/config/cases")
			local product = { id = 0 }
			local function ofCase(key)
				product.key = key
				return product
			end
			local function price()
				return { robux = 199, enabled = true, onClick = function() end }
			end
			local function show(page)
				page.tabs, page.tab, page.onTab, page.onClose = {}, "cases", function() end, function() end
				page.tabs = { { id = "cases", name = "Cases", icon = "shop" } }
				return ShopView.open(panels, page)
			end
			local frame = show(CaseController.casesPage(ofCase, price, function() end))
			for _, case in config.cases do
				local words = texts(frame:FindFirstChild("Card_" .. case.id, true))
				local first = case.id == "guitar"
				T.contains(words, if first then "Yours" else "80%", case.id)
				T.contains(words, if first then "100%" else "20%", case.id)
				T.contains(words, "Legend")
				T.contains(words, "Mythic")
				T.contains(words, "+5% Reputation")
				T.contains(words, "+15% Reputation")
			end
			-- For sale for real, but not to this player.
			product.id = 5
			state.cases.allowed = "no"
			local page = CaseController.casesPage(ofCase, price, function() end)
			for _, card in page.cards do
				T.eq(card.price.enabled, false)
				T.eq(card.price.robux, nil)
			end
			T.truthy(string.find(page.note, "does not allow"), page.note)
			state.cases.allowed = "yes"
			CaseController.casesPage(ofCase, price, function() end).cards[2].price.onClick()
			T.eq(sent[1][1] .. " " .. sent[1][2], "RequestCase keyboard", "the server opens the window")
			show(CaseController.lookPage("guitar", ofCase, price, function() end))
			show(CaseController.stagePage()).Name = "Stage"

			local Cases = env.require("shared/cases/Cases")
			local done = false
			env.require("client/ui/CaseView").open(panels, {
				case = Cases.get("guitar"),
				item = Cases.item("stormsplit"),
				onStage = function()
					return true
				end,
				onDone = function()
					done = true
				end,
			}, function() end)
			local words = texts(panels:FindFirstChild("Opening"))
			T.contains(words, "Stormsplit")
			T.contains(words, "Mythic")
			T.contains(words, "Guitar, played by the Storm Caller")
			T.contains(words, "It is on your stage")
			T.eq(done, false)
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

	T.describe("The inventory", function()
		-- The shelf and the piece in the hand are real; the HUD, the close-up and the world are stand-ins.
		local function setup(things, size)
			Offline.screen = size or roblox.Vector2.new(1280, 720)
			local fakes = {}
			local env, gui, sent, tell = client(fakes)
			local state = table.clone(STATE)
			state.items = {}
			for i, thing in things do
				local entry = if type(thing) == "table" then thing else { defId = thing }
				state.items[i] = { id = "i" .. i, defId = entry.defId, spot = entry.spot }
			end
			local changed, placers, views = {}, {}, {}
			local seen = { closeUp = false, shelf = nil, studio = "garage_booth" }
			fakes.StateController = {
				get = function()
					return state
				end,
				onChanged = function(callback)
					table.insert(changed, callback)
				end,
			}
			local screen = hud(gui)
			screen.setShelf = function(height)
				seen.shelf = height
			end
			screen.setPlacing = function(what)
				seen.placing = what
			end
			screen.shelfRoom = function()
				return 12, Offline.screen.X - 104
			end
			screen.margin = function()
				return 12
			end
			screen.onPlacer = function(callback)
				table.insert(placers, callback)
			end
			fakes.HudController = screen
			fakes.ModelThumb = { new = function() end, show = function() end }
			fakes.GearPreview = {
				new = function()
					local none = function() end
					return { setSpot = none, update = none, alive = none, remove = none }
				end,
			}
			local floor = roblox.Instance.new("Part")
			floor.Size = roblox.Vector3.new(36, 0.25, 32)
			local function look(on)
				local before = seen.closeUp
				seen.closeUp = on
				if before ~= on then
					for _, callback in views do
						callback(on)
					end
				end
				return before
			end
			fakes.WiringController = {
				studio = function()
					return seen.studio
				end,
				openCloseUp = function()
					return look(true)
				end,
				leaveCloseUp = function()
					look(false)
				end,
				onCloseUp = function(callback)
					table.insert(views, callback)
				end,
			}
			fakes.TravelController = {
				go = function(where)
					seen.went = where
				end,
			}
			local Placement = env.require("client/controllers/PlacementController")
			local Inventory = env.require("client/controllers/InventoryController")
			Inventory.init()
			Placement.setHost({
				studio = function()
					return seen.studio
				end,
				floor = function()
					return floor
				end,
				itemModel = function() end,
				setCloseUp = look,
				moved = function() end,
			})
			Placement.start()
			Inventory.start()
			local here = {
				Inventory = Inventory,
				Placement = Placement,
				state = state,
				sent = sent,
				seen = seen,
				said = screen.said,
				tell = tell,
				look = look,
				env = env,
				gui = gui:FindFirstChild("Inventory"),
				panels = screen.gui(),
			}
			function here.shelf()
				return here.gui:FindFirstChild("Shelf")
			end
			function here.tiles()
				local names = {}
				local list = here.shelf():FindFirstChild("Tiles")
				for _, tile in if list then list:GetChildren() else {} do
					if tile:IsA("TextButton") then
						table.insert(names, tile.Name)
					end
				end
				return table.concat(names, " ")
			end
			function here.tap(...)
				local at = here.shelf()
				for _, name in { ... } do
					at = at:FindFirstChild(name)
					assert(at, name)
				end
				Offline.tap(at)
			end
			function here.changed()
				for _, callback in changed do
					callback(state)
				end
			end
			function here.press(action)
				for _, callback in placers do
					callback(action)
				end
			end
			-- The server put down what the client asked for last.
			function here.putDown()
				local ask = sent[#sent]
				T.eq(ask[1], "RequestPlace")
				for _, item in state.items do
					if item.id == ask[2] then
						item.spot = { studio = ask[3], x = ask[4], z = ask[5], r = ask[6] }
					end
				end
				here.changed()
				tell("ActionResult", "place", true)
				return ask
			end
			return here
		end

		T.it(
			"makes way for another window, but not for the question about one of its pieces (audit C3)",
			function()
				local h = setup({ "speaker_small", "mic_dynamic" })
				local item = h.state.items[1]
				h.Inventory.toggle()
				h.Placement.onItemTapped(item.id)
				T.truthy(h.panels:FindFirstChild("Panel"))
				T.truthy(h.shelf(), "the question stands in front of it")
				local Panel = h.env.require("client/controllers/Panel")
				Panel.open("Clients waiting", {})
				T.eq(h.shelf(), nil)
				T.falsy(h.seen.closeUp)
				h.Inventory.toggle()
				T.eq(h.panels:FindFirstChild("Panel"), nil)
				T.truthy(h.shelf())
			end
		)

		T.it("the key opens the close-up with everything that stands nowhere, by section", function()
			local h = setup({ "speaker_small", "mic_dynamic", "guitar_hall", "mic_dynamic", "rug_round" })
			h.Inventory.toggle()
			T.truthy(h.seen.closeUp and h.Inventory.isOpen())
			T.truthy(h.seen.shelf > 100, "the HUD knows how high it is")
			T.eq(h.tiles(), "guitar_hall mic_dynamic speaker_small rug_round")
			local tiles = h.shelf():FindFirstChild("Tiles")
			T.contains(texts(tiles:FindFirstChild("mic_dynamic")), "x2")
			T.contains(texts(tiles:FindFirstChild("guitar_hall")), "+20% Cash")
			T.eq(
				tiles:FindFirstChild("speaker_small"):FindFirstChild("Count", true),
				nil,
				"only one of those"
			)
			h.tap("Tabs", "microphones")
			T.eq(h.tiles(), "mic_dynamic")
			h.tap("Tabs", "power")
			T.eq(h.tiles(), "")
			T.truthy(h.shelf():FindFirstChild("Empty"))
			T.eq(h.shelf():FindFirstChild("PlaceAll").Interactable, false)
			h.tap("Close")
			T.falsy(h.Inventory.isOpen())
			T.falsy(h.seen.closeUp, "back to walking")
			T.eq(h.seen.shelf, nil)
		end)

		T.it(
			"one tap takes a piece in the hand, and the next of its kind follows until none is left",
			function()
				local h = setup({ "mic_dynamic", "speaker_small", "mic_dynamic", "mic_dynamic" })
				h.Inventory.toggle()
				h.tap("Tiles", "mic_dynamic")
				T.truthy(h.Placement.isPlacing())
				T.falsy(h.Inventory.isOpen(), "the shelf makes way")
				T.eq(h.seen.shelf, nil)
				T.eq(h.seen.placing.label, "Dynamic Mic, 2 more")
				h.press("Place")
				local first = h.putDown()
				T.eq(first[2], "i1", "the oldest")
				T.truthy(h.Placement.isPlacing(), "the second one")
				T.eq(h.seen.placing.label, "Dynamic Mic, 1 more")
				h.press("Place")
				local second = h.putDown()
				T.eq(second[2], "i3")
				local away = math.sqrt((second[4] - first[4]) ^ 2 + (second[5] - first[5]) ^ 2)
				T.truthy(away > 0.5 and away < 6, "beside the first: " .. away)
				h.press("Place")
				T.eq(h.putDown()[2], "i4")
				T.falsy(h.Placement.isPlacing())
				T.truthy(h.Inventory.isOpen(), "the shelf is back")
				T.eq(h.tiles(), "speaker_small")
				T.truthy(h.seen.closeUp)
			end
		)

		T.it("Cancel goes back to the shelf; walking off or something else on the screen ends it", function()
			local h = setup({ "mic_dynamic", "speaker_small" })
			h.Inventory.toggle()
			h.tap("Tiles", "speaker_small")
			h.press("Cancel")
			T.falsy(h.Placement.isPlacing())
			T.truthy(h.Inventory.isOpen())
			h.look(false) -- walked off
			T.falsy(h.Inventory.isOpen())
			h.Inventory.toggle()
			h.tap("Tiles", "speaker_small")
			h.Placement.cancel() -- the player goes into the store
			T.falsy(h.Placement.isPlacing())
			T.falsy(h.Inventory.isOpen())
			h.look(false)
			h.look(true) -- the player looked at the cables before
			h.Inventory.toggle()
			h.tap("Close")
			T.truthy(h.seen.closeUp, "and does so again")
		end)

		T.it("a state that arrives late never puts the same piece in the hand twice", function()
			local h = setup({ "mic_dynamic", "mic_dynamic" })
			h.Inventory.toggle()
			h.tap("Tiles", "mic_dynamic")
			h.press("Place")
			h.tell("ActionResult", "place", true) -- the answer is here before the new state
			h.press("Place")
			T.eq(h.sent[1][2], "i1")
			T.eq(h.sent[2][2], "i2")
		end)

		T.it("Place all asks for the open section, once, and says how it went", function()
			local h = setup({ "mic_dynamic", "speaker_small" })
			h.Inventory.toggle()
			h.tap("PlaceAll")
			h.tap("PlaceAll")
			T.eq(#h.sent, 1, "not twice before the answer")
			T.eq(h.sent[1][1], "RequestPlaceAll")
			T.eq(h.sent[1][2], "garage_booth")
			T.eq(h.sent[1][3], nil)
			h.tell("ActionResult", "placeAll", true, nil, { placed = 2, left = 0 })
			T.truthy(string.find(h.said[#h.said][1], "2 placed in the Garage Booth", 1, true))
			h.tap("Tabs", "speakers")
			h.tap("PlaceAll")
			T.eq(h.sent[2][3], "speakers")
			h.tell("ActionResult", "placeAll", true, nil, { placed = 1, left = 3 })
			T.truthy(string.find(h.said[#h.said][1], "no room for 3 more", 1, true))
			h.tap("PlaceAll")
			h.tell("ActionResult", "placeAll", false, "NO_ROOM")
			T.truthy(string.find(h.said[#h.said][1], "no room left", 1, true))
		end)

		T.it("Sell asks first, and with nothing left there is a way to the store (audit C4, C14)", function()
			local h = setup({ "speaker_small", "mic_dynamic", "mic_dynamic" })
			h.Inventory.toggle()
			h.tap("Sell")
			T.contains(texts(h.shelf()), "Done")
			T.eq(h.shelf():FindFirstChild("PlaceAll"), nil)
			h.tap("Tiles", "mic_dynamic")
			T.eq(h.seen.placing, nil, "nothing is taken in the hand")
			local panel = h.panels:FindFirstChild("Panel")
			T.contains(texts(panel), "Sell all 2")
			T.truthy(h.shelf(), "the shelf stays behind it")
			Offline.tap(panel:FindFirstChild("Row2", true):FindFirstChildWhichIsA("TextButton"))
			T.eq(table.concat(h.sent[#h.sent], " "), "RequestSellGear mic_dynamic 2")
			h.tell("ActionResult", "sellGear", true, nil, 62)
			T.eq(h.said[#h.said][1], "Sold for 62 Cash.")
			h.tap("Sell")
			h.tap("Tiles", "speaker_small")
			T.truthy(h.seen.placing, "and now it is in the hand again")
			local empty = setup({})
			empty.Inventory.toggle()
			T.eq(empty.shelf():FindFirstChild("Sell"), nil)
			empty.tap("GoStore")
			T.eq(empty.seen.went, "store")
			T.falsy(empty.Inventory.isOpen())
		end)

		T.it("the last tab has what stands in this room, to move it or put it away", function()
			local at = { studio = "garage_booth", x = 10, z = 20, r = 0 }
			local away = { studio = "practice_room", x = 10, z = 20, r = 0 }
			local h = setup({
				{ defId = "speaker_small", spot = at },
				{ defId = "bass", spot = away },
				"mic_dynamic",
			})
			h.Inventory.toggle()
			h.tap("Tabs", "here")
			T.eq(h.tiles(), "i1")
			T.eq(h.shelf():FindFirstChild("PlaceAll"), nil)
			h.tap("Tiles", "i1")
			local panel = h.panels:FindFirstChild("Panel")
			T.contains(texts(panel), "Move or turn")
			T.contains(texts(panel), "Put away")
			Offline.tap(panel:FindFirstChild("Button", true))
			T.truthy(h.Placement.isPlacing())
			h.press("Place")
			h.putDown()
			T.falsy(h.Placement.isPlacing(), "a moved piece brings no other with it")
			T.truthy(h.Inventory.isOpen())
			T.eq(h.tiles(), "i1", "still on the same tab")
		end)

		T.it("without a studio it only says what to do", function()
			local h = setup({ "mic_dynamic" })
			h.state.studios = {}
			h.Inventory.toggle()
			T.falsy(h.Inventory.isOpen() or h.seen.closeUp)
			T.eq(#h.said, 1)
		end)

		T.it("fits every screen, with keys large enough for a thumb", function()
			local all = {}
			local env = client()
			for defId in env.require("shared/signal/Catalog").default().devices do
				table.insert(all, defId)
				table.insert(all, defId)
			end
			table.sort(all)
			for _, size in { { 1280, 720 }, { 844, 390 }, { 667, 375 }, { 568, 320 } } do
				for _, things in { all, { "mic_dynamic" }, {} } do
					local h = setup(things, roblox.Vector2.new(size[1], size[2]))
					h.Inventory.toggle()
					local shelf = h.shelf()
					local sx, sy, sw, sh = Offline.place(shelf)
					local words = size[1] .. " x " .. size[2]
					T.truthy(sx >= 11 and sx + sw <= size[1] - 104 + 1, words)
					T.truthy(sy > size[2] * 0.4 and sy + sh <= size[2], words .. ": the room stays in view")
					local tx, _, tw = Offline.place(shelf:FindFirstChild("Tabs"))
					local px, _, pw, ph = Offline.place(shelf:FindFirstChild("PlaceAll"))
					local cx, _, cw, ch = Offline.place(shelf:FindFirstChild("Close"))
					T.truthy(
						tx + tw <= px and px + pw <= cx and cx + cw <= sx + sw,
						words .. ": side by side"
					)
					T.truthy(tw >= 150, words .. ": room for the tabs")
					T.truthy(math.min(pw, ph, cw, ch) >= 44, words)
					for _, tab in shelf:FindFirstChild("Tabs"):GetChildren() do
						T.truthy(
							tab.Size.X.Offset >= 44 and tab.Size.Y.Offset >= 44,
							words .. " " .. tab.Name
						)
					end
				end
			end
			Offline.screen = roblox.Vector2.new(1280, 720)
		end)
	end)

	T.describe("Building", function()
		-- BuildController on a real plot; what it asks the server for ends up in `sent`.
		local function builder(state)
			local fakes = {}
			local env, gui, sent = client(fakes)
			local fake, panels = hud(gui)
			local placers, changed, watched = {}, {}, {}
			fakes.HudController = fake
			fake.setPlacing = function(value)
				fake.placing = value
			end
			fake.setGoal = function(value)
				fake.goal = value
			end
			fake.onPlacer = function(callback)
				table.insert(placers, callback)
			end
			fake.onUpgrade = function(callback)
				fake.next = callback
			end
			fakes.ModelThumb = { new = function() end }
			fakes.PlacementController = { cancel = function() end }
			fakes.WiringController = { leaveCloseUp = function() end }
			fakes.Prompts = { new = function() end }
			fakes.CameraAim = { behind = function() end }
			fakes.StudioGhost = {
				new = function()
					return { setSpot = function() end, update = function() end, remove = function() end }
				end,
			}
			fakes.WireCamera = { open = function() end, close = function() end }
			fakes.StateController = {
				get = function()
					return state
				end,
				needs = function()
					return if state.tutorialDone then Needs.goal(state) else nil
				end,
				onChanged = function(callback)
					table.insert(changed, callback)
				end,
			}
			fakes.OwnPlot = {
				watch = function(name, callback)
					watched[name] = callback
				end,
			}
			env.task.delay = function(_, run)
				run()
			end
			local PlotBuilder = env.require("server/lib/PlotBuilder")
			local ground = roblox.Instance.new("Folder")
			env.require("server/lib/Yard").ground(PlotBuilder.plotFrame(4), ground)
			local Build = env.require("client/controllers/BuildController")
			Build.start()
			watched.Lawn(ground:FindFirstChild("Lawn"))
			for _, callback in changed do
				callback(state)
			end
			return Build,
				{
					hud = fake,
					panels = panels,
					sent = sent,
					pressNext = function()
						fake.next()
					end,
					press = function(action)
						for _, callback in placers do
							callback(action)
						end
					end,
				}
		end
		local function stateWith(changes)
			local state = table.clone(STATE)
			for key, value in changes do
				state[key] = value
			end
			return state
		end

		T.it("the list has every kind with its price, and what stands already", function()
			local Build, on = builder(stateWith({ cash = 7000 }))
			Build.openList()
			T.truthy(Build.isListOpen())
			local said = texts(on.panels)
			for _, text in
				{ "Pro Studio", "Garage Booth", "Your Practice Room", "Move", "Sell", "Build", "90K" }
			do
				T.contains(said, text)
			end
			T.eq(#on.sent, 0)
		end)

		T.it("what is next: fill the room, hire somebody, then the next room (audit B3, B6)", function()
			local function person(id, price, hired)
				return { id = id, price = price, hired = hired, on = hired, level = if hired then 1 else 0 }
			end
			local items = {}
			for i, defId in Needs.recipe(Bands.directory.garage_duo) do
				items[i] = {
					id = "i" .. i,
					defId = defId,
					spot = { studio = "practice_room", x = 5, z = 5, r = 0 },
				}
			end
			local function goalOf(changes)
				local _, on = builder(stateWith(changes))
				return on.hud.goal, on
			end
			T.eq(goalOf({}).title, "Fill the Practice Room")
			local crew = { person("technician", 2500, false), person("receptionist", 4000, false) }
			local goal = goalOf({ items = items, staff = crew, cash = 900 })
			T.eq(goal.title, "Hire a Technician")
			T.eq(goal.value, "900 / 2.5K")
			T.eq(goal.key, nil, "not before the Cash is there")
			local on
			goal, on = goalOf({ items = items, staff = crew, cash = 2600 })
			T.eq(goal.good, true)
			T.eq(goal.key, "Hire")
			on.pressNext()
			T.contains(texts(on.panels), "Your staff")
			crew[1] = person("technician", 2500, true)
			T.eq(goalOf({ items = items, staff = crew, cash = 100 }).title, "Hire a Receptionist")
			-- With enough for the next room that comes first, and so it does if somebody costs more than the room.
			T.eq(goalOf({ items = items, staff = crew, cash = 7000 }).name, "Band Room")
			crew[2].price = 7000
			T.eq(goalOf({ items = items, staff = crew, cash = 100 }).name, "Band Room")
			T.eq(goalOf({ items = items, staff = {}, cash = 100 }).name, "Band Room")
			-- There is no reception desk with one studio.
			crew[2].price = 4000
			local alone = {}
			for i, item in items do
				alone[i] = table.clone(item)
				alone[i].spot = { studio = "garage_booth", x = 5, z = 5, r = 0 }
			end
			T.eq(
				goalOf({ items = alone, studios = { "garage_booth" }, staff = crew, cash = 100 }).name,
				"Practice Room"
			)
		end)

		T.it("a new studio is put down where it was offered, turned, or put back", function()
			local Build, on = builder(stateWith({ cash = 7000 }))
			Build.begin("garage_booth")
			T.truthy(Build.isBuilding())
			T.eq(on.hud.placing.ok, true)
			T.eq(on.hud.placing.label, "Garage Booth 2")
			on.press("Cancel")
			T.falsy(Build.isBuilding())
			T.eq(rawget(on.hud, "placing"), nil)
			T.eq(#on.sent, 0)
			Build.begin("garage_booth")
			-- Not every side is free there: turned until it fits, and nothing is asked before.
			local turns = 0
			repeat
				on.press("TurnStart")
				turns += 1
				if not on.hud.placing.ok then
					on.press("Place")
					T.eq(#on.sent, 0, "a spot that is not allowed is not asked for")
				end
			until on.hud.placing.ok
			on.press("Place")
			T.eq(#on.sent, 1)
			local asked = on.sent[1]
			T.eq(asked[1], "RequestBuild")
			T.eq(asked[2], "garage_booth")
			T.eq(asked[5], turns * 90 % 360, "turned a quarter each time")
			on.press("Place")
			T.eq(#on.sent, 1, "not asked twice")
		end)

		T.it("the studio in the hand stands where it would be built", function()
			local env = client()
			local world = roblox.Instance.new("Folder")
			env.services.Workspace = world
			local PlotBuilder = env.require("server/lib/PlotBuilder")
			local Site = env.require("shared/plot/Site")
			local ground = roblox.Instance.new("Folder")
			local frame = PlotBuilder.plotFrame(4)
			env.require("server/lib/Yard").ground(frame, ground)
			local lawn = ground:FindFirstChild("Lawn")
			local Ghost = env.require("client/world/StudioGhost")
			for r = 0, 270, 90 do
				local spot = { x = 60, z = 100, r = r }
				local site = Site.of("band_room", spot)
				local shown = Ghost.frame(lawn, spot)
				local built = PlotBuilder.studioFrame(frame, site)
					* roblox.CFrame.new(site.w / 2, 0, site.d / 2)
				T.near((shown.Position - built.Position).Magnitude, PlotBuilder.GROUND, 1e-3, "on the lawn")
				T.truthy(shown.LookVector:Dot(built.LookVector) > 0.999, "turned the same way")
			end
			local ghost = Ghost.new(lawn, "band_room_2", { x = 60, z = 100, r = 90 })
			ghost.setSpot({ x = 80, z = 100, r = 0 }, false)
			ghost.update(0.1)
			T.eq(#world:GetChildren(), 1)
			for _, part in world:GetDescendants() do
				T.falsy(part:IsA("BasePart") and (part.CanCollide or part.CanQuery), "nobody bumps into it")
			end
			ghost.remove()
			T.eq(#world:GetChildren(), 0)
		end)

		T.it("a new player finds the first studio in their hand; somebody else does not", function()
			local kinds = table.clone(STATE.kinds)
			kinds[1] = { id = "garage_booth", price = 0 }
			local fresh =
				stateWith({ studios = {}, sites = {}, kinds = kinds, tutorialDone = false, cash = 400 })
			local Build, on = builder(fresh)
			T.truthy(Build.isBuilding())
			T.eq(on.hud.placing.label, "Garage Booth")
			T.eq(on.hud.goal.price, 0)
			Build = builder(stateWith({ studios = {}, sites = {} }))
			T.falsy(Build.isBuilding(), "after moving to another city they press the key")
			Build = builder(STATE)
			T.falsy(Build.isBuilding())
		end)
	end)

	T.describe("Sockets and plugs", function()
		T.it("every socket of every device can be tapped, and its plug goes in from the front", function()
			local env = client()
			local Sockets = env.require("server/lib/Sockets")
			local CableMesh = env.require("client/world/CableMesh")
			local PortText = env.require("shared/signal/PortText")
			local at = roblox.CFrame.new(5, 3, -7) * roblox.CFrame.Angles(0, 1.1, 0)
			local seen = {}
			for _, def in env.require("shared/config/devices") do
				for _, port in def.ports do
					local folder = roblox.Instance.new("Folder")
					local part = Sockets.build(port, at, folder)
					T.eq(part.Name, "Port_" .. port.id)
					T.eq(part.Transparency, 1)
					local pieces = folder:GetChildren()
					T.truthy(#pieces >= 4 and #pieces <= 9, port.connector .. ": " .. #pieces)
					for _, piece in pieces do
						T.truthy(piece == part or not piece.CanQuery, "a tap goes to the block")
						local on = at:PointToObjectSpace(piece.CFrame.Position)
						T.truthy(math.abs(on.X) < 0.5 and math.abs(on.Y) < 0.5, "within its own room")
					end
					local plug = CableMesh.plug(port.connector, port.direction, folder)
					local cable = CableMesh.plugInto(plug, at.Position, at.LookVector)
					T.truthy((cable - at.Position):Dot(at.LookVector) > 0.7, "the cable comes out in front")
					local text = PortText.of(def, port)
					T.truthy(#text.kind > 3 and #text.about > 10, def.id .. " " .. port.id)
					T.falsy(string.find(text.about, "%%"), text.about)
					seen[port.connector .. port.direction] = text.kind
				end
			end
			T.truthy(seen.XLRin ~= seen.XLRout and seen.POWERin ~= seen.POWERout)
		end)

		T.it("a right click lets go of the cable, a drag with that button does not", function()
			local RightClick = client().require("client/world/RightClick")
			local right = RightClick.new()
			T.falsy(right.release(1), "it was never down")
			right.press(1)
			right.move(3)
			T.truthy(right.release(1.1))
			right.press(2)
			right.move(60)
			T.falsy(right.release(2.1), "the view turned")
			right.press(3)
			T.falsy(right.release(4), "held for long")
			T.falsy(right.release(4.1), "once only")
		end)

		T.it("the words float up over a socket, change, and go away", function()
			local env, gui = client()
			local SocketTip = env.require("client/world/SocketTip")
			local part = roblox.Instance.new("Part")
			part.Parent = gui
			local tip = {
				title = "Dynamic Mic: Out",
				kind = "XLR plug, three pins",
				about = "The sound of the Mic comes out here.",
				tint = roblox.Color3.new(1, 0.8, 0.2),
			}
			SocketTip.show("pointer", part, tip)
			local first = gui:FindFirstChild("SocketTip")
			T.contains(texts(first), "Dynamic Mic: Out")
			T.truthy(first.StudsOffsetWorldSpace.Y > 1)
			SocketTip.show("pointer", part, tip)
			T.eq(gui:FindFirstChild("SocketTip"), first, "the same words stay up")
			tip.note, tip.good = "It fits. Let go to plug it in.", true
			SocketTip.show("pointer", part, tip)
			T.contains(texts(gui:FindFirstChild("SocketTip")), tip.note)
			SocketTip.show("pointer", nil, nil)
			T.eq(gui:FindFirstChild("SocketTip"), nil)
		end)
	end)

	T.describe("What a client paid", function()
		T.it("stands over their head, with the reputation if it changed", function()
			local env, gui = client()
			local PayText = env.require("client/world/PayText")
			local head = roblox.Instance.new("Part")
			local shown = PayText.show(head, 1250, 3)
			T.eq(shown.Adornee, head)
			T.eq(shown.Parent, gui)
			T.contains(texts(shown), "+1.25K")
			T.contains(texts(shown), "+3")
			T.truthy(shown.StudsOffsetWorldSpace.Y > 3, "it rises")
			T.contains(texts(PayText.show(head, 90, -2)), "-2")
			T.eq(#texts(PayText.show(head, 90, 0)), 1, "nothing about reputation that stays")
		end)

		T.it("and under it how they liked it (audit B4)", function()
			local env = client()
			local PayText = env.require("client/world/PayText")
			local head = roblox.Instance.new("Part")
			local plain = PayText.show(head, 90, 1)
			local great, bare = PayText.show(head, 90, 3, "great"), PayText.show(head, 90, 1, "room")
			T.contains(texts(great), "Loved it!")
			T.contains(texts(bare), "Bare room")
			T.eq(#texts(PayText.show(head, 90, 1, "nonsense")), #texts(plain))
			T.truthy(great.Size.Y.Offset > plain.Size.Y.Offset)
			-- Everything lies on the plate.
			for _, shown in { plain, great, bare } do
				local px, py, pw, ph = Offline.place(shown:FindFirstChild("Plate"))
				for _, inst in shown:GetDescendants() do
					if inst:IsA("TextLabel") then
						local x, y, w, h = Offline.place(inst)
						T.truthy(x >= px and x + w <= px + pw + 8, inst.Text)
						T.truthy(y >= py and y + h <= py + ph, inst.Text)
					end
				end
			end
		end)
	end)

	T.describe("A session (audit B2)", function()
		T.it("sends up more notes the better it sounds, in the colour of the plug", function()
			local env = client()
			local Show = env.require("client/world/Show")
			T.truthy(Show.rate(10, 55) < Show.rate(40, 55))
			T.truthy(Show.rate(40, 55) < Show.rate(55, 55))
			T.eq(Show.rate(90, 55), Show.rate(55, 55))
			local mic, guitar, synth =
				Show.colorOf("mic_dynamic"), Show.colorOf("guitar_basic"), Show.colorOf("synth")
			T.truthy(mic.R > 0.9 and mic.B < 0.6, "yellow like XLR")
			T.truthy(guitar.G > guitar.R and guitar.G > guitar.B, "green like TS")
			T.truthy(synth.B > synth.R, "blue like TRS")
			T.truthy(Show.colorOf("nothing"))
		end)

		T.it("a note comes and goes, rises all the time, and is in nobody's way", function()
			local env = client()
			local Show = env.require("client/world/Show")
			local last = -1
			for share = 0, 1, 0.05 do
				local at, seen = Show.path(share, 1)
				T.truthy(at.Y > last)
				last = at.Y
				T.truthy(seen >= 0 and seen <= 1)
			end
			T.eq(select(2, Show.path(0, 1)), 0)
			T.near(select(2, Show.path(1, 1)), 0)
			T.eq(select(2, Show.path(0.5, -1)), 1)
			local parts = 0
			for _, part in Show.note(Show.colorOf("bass")):GetChildren() do
				parts += 1
				T.falsy(part.CanCollide or part.CanQuery or part.CanTouch or part.CastShadow)
				T.truthy(part.Anchored)
				T.eq(part.Material.Name, "SmoothPlastic", "no light")
			end
			T.eq(parts, 3)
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
