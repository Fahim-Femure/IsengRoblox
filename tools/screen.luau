-- Draws screens of the game without Roblox Studio, from the game's own code (client/ui, client/controllers):
--
--   lune run tools/screen out          writes out/<name>.html, one for each screen below
--
-- Open them in a browser. Fonts come from the web; text sizes are close to Roblox's, not the same.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Offline = require("../tests/lib/Offline")

local Vector2 = roblox.Vector2
local out = process.args[1] or "."

-- Roughly what Roblox measures: Titillium Web, by the letter.
local function textWidth(text, size)
	local w = 0
	for c in string.gmatch(text, ".") do
		w += if string.match(c, "[%s%.,:;!|iIlj]")
			then 0.24
			elseif string.match(c, "[MWmw]") then 0.72
			elseif string.match(c, "%u") then 0.56
			else 0.47
	end
	return w * size
end

local services = {
	TextService = {
		GetTextSize = function(_, text, size)
			-- A TextSize is a line height: these fonts are smaller in it than in a browser.
			return Vector2.new(textWidth(text, size * 0.68), size)
		end,
	},
	UserInputService = {
		GetStringForKeyCode = function()
			return "E"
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

local function css(c)
	return string.format("rgb(%d,%d,%d)", c.R * 255 + 0.5, c.G * 255 + 0.5, c.B * 255 + 0.5)
end

local function escape(text)
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), "\n", "<br>"))
end

local function has(inst, class)
	return inst:FindFirstChildOfClass(class)
end

-- What a gradient makes of a background: Roblox turns clockwise from the right, CSS from the top.
local function gradient(box, shade)
	local stops = {}
	local function at(keys, time)
		for i, key in keys do
			local after = keys[i + 1]
			if not after or time < after.Time then
				if not after or after.Time == key.Time then
					return key.Value, key.Value, 0
				end
				return key.Value, after.Value, (time - key.Time) / (after.Time - key.Time)
			end
		end
		return keys[#keys].Value, keys[#keys].Value, 0
	end
	local times = {}
	for _, list in { shade.Color.Keypoints, shade.Transparency.Keypoints } do
		for _, key in list do
			times[key.Time] = true
		end
	end
	local sorted = {}
	for time in times do
		table.insert(sorted, time)
	end
	table.sort(sorted)
	for _, time in sorted do
		local a, b, u = at(shade.Color.Keypoints, time)
		local c, d, v = at(shade.Transparency.Keypoints, time)
		local tint, base = a:Lerp(b, u), box.BackgroundColor3
		table.insert(
			stops,
			string.format(
				"rgba(%d,%d,%d,%.3f) %.1f%%",
				base.R * tint.R * 255,
				base.G * tint.G * 255,
				base.B * tint.B * 255,
				(1 - (c + (d - c) * v)) * (1 - box.BackgroundTransparency),
				time * 100
			)
		)
	end
	return string.format(
		"background:linear-gradient(%.1fdeg,%s)",
		shade.Rotation + 90,
		table.concat(stops, ",")
	)
end

local function draw(inst, html, scale)
	local children = inst:GetChildren()
	local order = {}
	for i, child in children do
		order[child] = i
	end
	table.sort(children, function(a, b)
		local za = if a:IsA("GuiObject") or a.ClassName == "Path2D" then a.ZIndex else 0
		local zb = if b:IsA("GuiObject") or b.ClassName == "Path2D" then b.ZIndex else 0
		return if za ~= zb then za < zb else order[a] < order[b]
	end)
	-- A list puts its children under each other.
	local list = has(inst, "UIListLayout")
	local y = 0
	for _, child in children do
		if child.ClassName == "Path2D" then
			local _, _, w, h = Offline.place(inst)
			local points = {}
			for px, py in string.gmatch(child:GetAttribute("Points") or "", "([%-%d%.]+),([%-%d%.]+)") do
				table.insert(points, string.format("%.2f,%.2f", tonumber(px) * w, tonumber(py) * h))
			end
			table.insert(
				html,
				string.format(
					'<svg style="position:absolute;left:0;top:0;overflow:visible" width="%f" height="%f"><%s points="%s" fill="none" stroke="%s" stroke-width="%f"/></svg>',
					w,
					h,
					if child.Closed then "polygon" else "polyline",
					table.concat(points, " "),
					css(child.Color3),
					child.Thickness
				)
			)
		elseif child:IsA("GuiObject") and child.Visible then
			local px, py = Offline.place(inst)
			local x0, y0, w, h = Offline.place(child)
			local x, top = x0 - px, y0 - py
			if list then
				top = y
				y += h + list.Padding.Offset
			end
			local style = {
				string.format("left:%.2fpx;top:%.2fpx;width:%.2fpx;height:%.2fpx", x, top, w, h),
			}
			if child.BackgroundTransparency < 1 and has(child, "UIGradient") then
				table.insert(style, gradient(child, has(child, "UIGradient")))
			elseif child.BackgroundTransparency < 1 then
				local c = child.BackgroundColor3
				table.insert(
					style,
					string.format(
						"background:rgba(%d,%d,%d,%.2f)",
						c.R * 255,
						c.G * 255,
						c.B * 255,
						1 - child.BackgroundTransparency
					)
				)
			end
			local corner, stroke, zoom = has(child, "UICorner"), has(child, "UIStroke"), has(child, "UIScale")
			if corner then
				local r = corner.CornerRadius
				table.insert(
					style,
					string.format("border-radius:%.2fpx", r.Offset + r.Scale * math.min(w, h))
				)
			end
			if stroke then
				table.insert(
					style,
					string.format("box-shadow:0 0 0 %.2fpx %s", stroke.Thickness, css(stroke.Color))
				)
			end
			if child.ClipsDescendants or child:IsA("ScrollingFrame") then
				table.insert(style, "overflow:hidden")
			end
			local turn = child.Rotation
			if turn ~= 0 or (zoom and zoom.Scale ~= 1) then
				table.insert(
					style,
					string.format(
						"transform:rotate(%.2fdeg) scale(%.3f)",
						turn,
						if zoom then zoom.Scale else 1
					)
				)
			end
			table.insert(html, '<div style="' .. table.concat(style, ";") .. '">')
			if child:IsA("ImageLabel") then -- only Roblox's own picture of a Robux so far
				table.insert(
					html,
					string.format(
						'<svg width="100%%" height="100%%" viewBox="0 0 24 24" fill="none" stroke="%s"><path d="M12 2 21 7v10l-9 5-9-5V7z" stroke-width="2.6"/><path d="M9 9h6v6H9z" stroke-width="2.4"/></svg>',
						css(child.ImageColor3)
					)
				)
			elseif child:IsA("ViewportFrame") and child:GetAttribute("Shows") then
				-- A picture of the model, if there is one beside the page (tools/look).
				table.insert(
					html,
					'<img style="width:100%;height:100%;object-fit:contain" src="model_'
						.. child:GetAttribute("Shows")
						.. '.png">'
				)
			end
			if (child:IsA("TextLabel") or child:IsA("TextButton")) and child.Text ~= "" then
				local size = child.TextSize * 0.68
				local limit = has(child, "UITextSizeConstraint")
				if child.TextScaled then
					size = math.min(if limit then limit.MaxTextSize * 0.68 else 99, h * 0.7)
					while size > 6 do
						local widest, count = 0, 0
						for line in string.gmatch(child.Text .. "\n", "(.-)\n") do
							widest = math.max(widest, textWidth(line, size))
							count += if child.TextWrapped
								then math.max(1, math.ceil(textWidth(line, size) / w))
								else 1
						end
						if
							(child.TextWrapped or widest <= w)
							and count * size * 1.25 <= math.max(h, size * 1.25)
						then
							break
						end
						size -= 0.5
					end
				end
				local across = ({ Left = "flex-start", Center = "center", Right = "flex-end" })[child.TextXAlignment.Name]
				local down = ({ Top = "flex-start", Center = "center", Bottom = "flex-end" })[child.TextYAlignment.Name]
				table.insert(
					html,
					string.format(
						'<div style="inset:0;display:flex;justify-content:%s;align-items:%s;text-align:%s;color:%s;font:%d %.2fpx/1.2 %s;white-space:%s">%s</div>',
						across,
						down,
						string.lower(child.TextXAlignment.Name),
						css(child.TextColor3),
						if string.find(child.FontFace.Weight.Name, "Semi") then 600 else 700,
						size,
						"'Titillium Web'",
						if child.TextWrapped then "normal" else "nowrap",
						"<span>" .. escape(child.Text) .. "</span>"
					)
				)
			end
			draw(child, html, scale)
			table.insert(html, "</div>")
		end
	end
end

local PAGE =
	[[<!doctype html><meta charset="utf-8"><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Titillium+Web:wght@600;700&display=block"><style>
body{margin:0;width:%dpx;height:%dpx;overflow:hidden;position:relative;background:linear-gradient(#A9C3DE 45%%,#7FB06F 45%%)}
div{position:absolute;box-sizing:border-box}</style>%s]]

-- A screen of `w` x `h` pixels: `make` gets a folder of modules to build it with.
local function screen(name, w, h, scale, make)
	Offline.screen = Vector2.new(w, h)
	local playerGui = roblox.Instance.new("Folder")
	local all = table.clone(services)
	all.Players = {
		LocalPlayer = {
			WaitForChild = function()
				return playerGui
			end,
		},
	}
	local fakes = {
		ModelThumb = {
			new = function() end,
			show = function(parent)
				local view = roblox.Instance.new("ViewportFrame")
				view.BackgroundTransparency = 1
				view.Size = roblox.UDim2.fromScale(1, 1)
				view.Parent = parent
				return view
			end,
		},
		HudController = {
			gui = function()
				local gui = playerGui:FindFirstChild("Panels")
				if not gui then
					gui = roblox.Instance.new("ScreenGui")
					gui.Name = "Panels"
					gui.AbsoluteSize = Offline.screen
					gui.Parent = playerGui
				end
				return gui
			end,
		},
	}
	local env = Offline.new(fakes, all)
	env.fakes = fakes
	-- What is made of parts has a picture beside the page (tools/cases); the rest comes from the Assets folder.
	fakes.ModelThumb.source = function(model)
		return if env.require("shared/ui/UiModels").propOf(model) then roblox.Instance.new("Model") else nil
	end
	env.require("client/ui/Theme").setScale(scale)
	make(env, playerGui)
	local html = {}
	for _, gui in playerGui:GetChildren() do
		draw(gui, html, scale)
	end
	fs.writeFile(out .. "/" .. name .. ".html", string.format(PAGE, w, h, table.concat(html)))
	print(name)
end

local function rows(env)
	local Panel = env.require("client/controllers/Panel")
	local bands = env.require("shared/config/bands")
	local rare = Panel.gradeTag(bands.grades[1])
	local function noop() end
	return Panel,
		{
			{
				tag = rare,
				text = "Tin Basilisk",
				cash = 1250000,
				reputation = 5,
				aside = "1:48",
				sub = "Drum kit, 2x Mic, Bass, Electric Guitar\nWaits for Pro Studio",
				model = "x",
				button = "Busy",
				enabled = false,
				onClick = noop,
				secondButton = "Offer",
				secondCalm = true,
				onSecond = noop,
			},
			{
				text = "Mika, Solo Acoustic",
				cash = 54,
				aside = "leaves in 0:12",
				hurry = true,
				sub = "Dynamic Mic, Acoustic Guitar\nTo Garage. Practice: missing gear",
				model = "x",
				button = "Accept",
				enabled = true,
				onClick = noop,
				secondButton = "Decline",
				onSecond = noop,
			},
			{
				text = "Owen, Podcast Duo",
				cash = 61,
				aside = "on the way",
				sub = "2x Dynamic Mic",
				model = "x",
				button = "Busy",
				enabled = false,
				secondButton = "Decline",
				onSecond = noop,
			},
			{
				text = "Special bands",
				sub = "Rare visitors who pay more",
				button = "Info",
				enabled = true,
				onClick = noop,
			},
		}
end

for _, size in { { "desktop", 1280, 720, 1.2 }, { "phone", 844, 390, 1 } } do
	local tag, w, h, scale = size[1], size[2], size[3], size[4]
	screen("clients_" .. tag, w, h, scale, function(env)
		local Panel, list = rows(env)
		Panel.open("Clients waiting", list)
	end)
	screen("quests_" .. tag, w, h, scale, function(env)
		local Panel = env.require("client/controllers/Panel")
		Panel.open("Quests", {
			{
				text = "Finish 5 sessions",
				icon = "session",
				cash = 150,
				reputation = 5,
				sub = "Today, new in 5 h",
				progress = 0.6,
				button = "3 / 5",
			},
			{
				text = "Earn 1,000 Cash",
				icon = "cash",
				cash = 400,
				reputation = 8,
				sub = "This week, new in 3 days",
				progress = 1,
				button = "Claim",
				enabled = true,
			},
			{
				text = "Pixel, Technician",
				sub = "Plugs in the cables for you",
				model = "x",
				button = "Hire",
				cost = 1500,
				enabled = true,
			},
			{
				icon = "fly",
				text = "Fly",
				sub = "Through walls too. F does the same.",
				button = "Fly",
				enabled = true,
			},
			{
				icon = "brand",
				text = "Brand Equity",
				sub = "Pays for bonuses that stay",
				button = "+25",
				enabled = true,
			},
		})
	end)
	screen("upgrades_" .. tag, w, h, scale, function(env)
		local Panel = env.require("client/controllers/Panel")
		local CityText = env.require("shared/city/CityText")
		local function row(text, gain, sub, button, cost)
			return {
				text = text,
				gain = gain,
				sub = sub,
				model = "x",
				button = button,
				cost = cost,
				enabled = true,
				onClick = function() end,
			}
		end
		Panel.open("Upgrades", {
			row(
				"Train Omar to level 2",
				"4 cables per second",
				"Now 2 cables per second.\nYou need 120K more Cash.",
				"Train",
				300000
			),
			row(
				"Rock",
				"+30% Cash",
				"From garage, punk, cover and metal.\nTheir signal goal is 8 lower.",
				"Choose"
			),
			row(
				"Better pay 1/5",
				CityText.gain("pay", 2, 1),
				"Now: " .. CityText.effect("pay", 1, 1),
				"3 Equity"
			),
			row("Head start 0/5", CityText.gain("start", 1, 1), CityText.effect("start", 1, 1), "2 Equity"),
			row("Nightliner", "+20% Cash", "Not placed yet", "Place"),
		})
	end)
	screen("build_" .. tag, w, h, scale, function(env)
		local Panel = env.require("client/controllers/Panel")
		local Studios = env.require("shared/studio/Studios")
		local list = {}
		for i, kind in Studios.types do
			local price = Studios.price(kind.id, if i < 3 then 1 else 0)
			table.insert(list, {
				text = kind.displayName,
				gain = "Clients pay x" .. env.require("shared/economy/Money").short(kind.pay or 1),
				sub = kind.size[1] .. " x " .. kind.size[2] .. " studs",
				model = "x",
				button = "Build",
				cost = price,
				enabled = i < 4,
			})
		end
		table.insert(list, 1, {
			text = "Your Garage Booth 2",
			sub = "Everything in it moves along",
			model = "x",
			button = "Move",
			buttonIcon = "move",
			enabled = true,
			secondButton = "Sell",
			secondIcon = "sell",
		})
		Panel.open("Build a studio", list)
	end)
	screen("hud_" .. tag, w, h, scale, function(env, playerGui)
		local HudView = env.require("client/ui/HudView")
		local gui = roblox.Instance.new("ScreenGui")
		gui.AbsoluteSize = Offline.screen
		gui.Parent = playerGui
		local function at(frame, x, y)
			frame.Position = roblox.UDim2.fromOffset(x, y)
			return frame
		end
		local function box(x, y)
			local f = roblox.Instance.new("Frame")
			f.BackgroundTransparency = 1
			f.Parent = gui
			return at(f, x * scale, y * scale)
		end
		local function noop() end
		local right = w / scale
		local wallet = box(0, 8)
		wallet.BackgroundTransparency = 0
		wallet.BackgroundColor3 = env.require("client/ui/Theme").color.panel
		HudView.wallet(wallet, 99999999, 1530)
		at(wallet, w - wallet.Size.X.Offset - 10, 8)
		local keys = HudView.keys(gui, {
			view = "Wire",
			waiting = 2,
			gear = 0,
			inStore = false,
			hot = false,
			roof = tag == "desktop",
		}, h / scale - 170, noop)
		at(keys, (right - 94) * scale, 62 * scale)
		local leftKeys, left =
			HudView.leftKeys(gui, 4, h / scale - 122 - (if tag == "phone" then 118 else 12), noop)
		left.show({ Shop = true, Quests = true, Studios = true, Admin = true })
		left.setQuests(2)
		at(leftKeys, 12 * scale, 122 * scale)
		local studios = {}
		for i, name in { "Garage", "Garage 2", "Practice", "Band", "Band 2", "Pro" } do
			table.insert(studios, {
				id = name,
				name = name,
				status = ({ "playing", "free", "setup", "ready", "walking", "free" })[i],
				timeLeft = if i == 1 then "0:14" else nil,
				progress = if i == 1 then 0.6 else nil,
			})
		end
		local row = box(12, 66)
		row.Size = roblox.UDim2.fromOffset(HudView.studiosWidth(#studios) * scale, 48 * scale)
		HudView.studios(row, studios, "Garage 2", noop)
		at(HudView.wiringBar(gui, false, noop, noop), w / 2 - 178 * scale, h - 70 * scale)
		local goal = {
			name = "Practice Room",
			cash = 260,
			price = 400,
			ready = false,
		}
		HudView.goal(box(right / 2 - 150, 8), goal, 300, noop)
		local next_ = {
			name = "Band Room",
			cash = 6200,
			price = 6000,
			ready = true,
		}
		HudView.goal(box(right / 2 - 150, 72), next_, 300, noop)
	end)
	screen("tip_" .. tag, 260, 92, 1, function(env)
		local PortText = env.require("shared/signal/PortText")
		local devices = env.require("shared/config/devices")
		local text = PortText.of(devices[1], devices[1].ports[1])
		env.require("client/world/SocketTip").show("pointer", roblox.Instance.new("Part"), {
			title = text.title,
			kind = text.kind,
			about = text.about,
			tint = roblox.Color3.fromHex("#FFC83D"),
			note = if tag == "phone"
				then "These plugs don't fit. Match the colours and shapes."
				else "It fits. Let go to plug it in.",
			good = tag ~= "phone",
		})
	end)
	for _, id in { "passes", "cash" } do
		screen("shop" .. id .. "_" .. tag, w, h, scale, function(env, playerGui)
			local config = env.require("shared/config/robux")
			local gui = roblox.Instance.new("ScreenGui")
			gui.AbsoluteSize = Offline.screen
			gui.Parent = playerGui
			local cards = {}
			for _, entry in if id == "passes" then config.passes else config.products do
				table.insert(cards, {
					key = entry.key,
					name = entry.name,
					about = entry.about,
					face = roblox.Color3.fromHex(entry.face),
					art = entry.art,
					badge = entry.badge,
					gain = if entry.cash then "+1.2M Cash" else entry.gain,
					price = {
						robux = if entry.key == "vip" then nil else entry.price,
						text = "Yours",
						enabled = entry.key ~= "vip",
					},
				})
			end
			env.require("client/ui/ShopView").open(gui, {
				tabs = {
					{ id = "passes", name = "Passes", icon = "passes" },
					{ id = "cash", name = "Cash", icon = "cash" },
					{ id = "boosts", name = "Boosts", icon = "boosts" },
				},
				tab = id,
				note = "You are an admin: this is a free try. The prices are the ones planned for Roblox.",
				cards = cards,
				onTab = function() end,
				onClose = function() end,
			})
		end)
	end
	-- The Encore cases, for somebody who has one of the guitars.
	do
		local function cases(name, make)
			screen(name .. "_" .. tag, w, h, scale, function(env, playerGui)
				local gui = roblox.Instance.new("ScreenGui")
				gui.AbsoluteSize = Offline.screen
				gui.Parent = playerGui
				make(env, gui)
			end)
		end
		local owned = { forgefire = true, ringfall = true, goldenhour = true, eclipse = true }
		local tabs = {
			{ id = "cases", name = "Cases", icon = "cases" },
			{ id = "stage", name = "My stage", icon = "stage" },
		}
		local function noop() end
		local function pages(env, id)
			local mine =
				{ owned = owned, stage = { left = "forgefire", middle = "ringfall" }, allowed = "yes" }
			env.fakes.StateController = {
				get = function()
					return { cases = mine }
				end,
			}
			local controller = env.require("client/controllers/CaseController")
			local products = env.require("shared/config/robux").products
			local function ofCase(key)
				for _, product in products do
					if product.key == key then
						return product
					end
				end
				return nil
			end
			local function price(product)
				return { robux = product.price, enabled = true, onClick = noop }
			end
			local page = if id == "cases"
				then controller.casesPage(ofCase, price, noop)
				elseif id == "stage" then controller.stagePage()
				else controller.lookPage("violin", ofCase, price, noop)
			page.tabs, page.tab = tabs, if id == "look" then "cases" else id
			page.onTab, page.onClose = noop, noop
			page.name, page.title = "Encore", "Encore"
			return env.require("client/ui/ShopView"), page
		end
		for _, id in { "cases", "look", "stage" } do
			cases("encore" .. id, function(env, gui)
				local ShopView, page = pages(env, id)
				ShopView.open(gui, page)
			end)
		end
		-- A scene while it runs, and its end with the words over it. The picture is model_scene_<name>.png beside the
		-- page, if there is one (from tools/openings).
		for _, moment in { "run", "end" } do
			cases("encorescene" .. moment, function(env, gui)
				local black = roblox.Instance.new("Frame")
				black.BackgroundColor3 = roblox.Color3.new()
				black.Size = roblox.UDim2.fromScale(1, 1)
				black.Parent = gui
				local picture = roblox.Instance.new("ViewportFrame")
				picture.BackgroundTransparency = 1
				picture.Size = roblox.UDim2.fromScale(1, 1)
				picture:SetAttribute("Shows", "scene_" .. moment)
				picture.Parent = black
				local Cases = env.require("shared/cases/Cases")
				local CaseView = env.require("client/ui/CaseView") -- loading yields, so not in the coroutine
				local function start()
					CaseView.open(gui, {
						case = Cases.get("keyboard"),
						item = Cases.item("prismatica"),
						onStage = function()
							return true
						end,
						onDone = noop,
						scene = function(show)
							show.onStart()
							if moment == "run" then
								coroutine.yield()
							end
							show.onName()
							return "ended"
						end,
					}, noop)
				end
				if moment == "run" then
					coroutine.wrap(start)()
				else
					start()
				end
			end)
		end
		cases("encoreopen", function(env, gui)
			local Cases = env.require("shared/cases/Cases")
			env.require("client/ui/CaseView").open(gui, {
				case = Cases.get("guitar"),
				item = Cases.item("stormsplit"),
				onStage = function()
					return true
				end,
				onDone = noop,
			}, noop)
		end)
	end
	screen("travel_" .. tag, w, h, scale, function(env, playerGui)
		local gui = roblox.Instance.new("ScreenGui")
		gui.AbsoluteSize = Offline.screen
		gui.Parent = playerGui
		env.require("client/ui/TravelView").open(gui, {
			{ id = "home", name = "Home", about = "Your studios and your clients.", here = true },
			{ id = "cases", name = "Encore cases", about = "Six cases in the middle of town.", here = false },
			{ id = "trade", name = "Trading Post", about = "Swap band gear with others.", here = false },
			{ id = "store", name = "Music Store", about = "Instruments, gear and cables.", here = false },
		}, function() end, function() end)
	end)
	-- A trade with another player, from the first look to the last.
	for _, moment in { "empty", "offer", "review", "uneven", "saving", "invite" } do
		screen("trade" .. moment .. "_" .. tag, w, h, scale, function(env, playerGui)
			local TradeView = env.require("client/ui/TradeView")
			local Collection = env.require("shared/collection/Collection")
			local bands = env.require("shared/config/bands").list
			local gui = roblox.Instance.new("ScreenGui")
			gui.AbsoluteSize = Offline.screen
			gui.Parent = playerGui
			local function noop() end
			if moment == "invite" then
				TradeView.invite(gui, "GuitarHero_Ben2015", 20, 30, noop)
				return
			end
			local function pieces(list)
				local made = {}
				for i, bandId in list do
					table.insert(made, {
						key = Collection.keyOf(bandId, i * 37),
						band = bandId,
						serial = i * 37,
					})
				end
				return made
			end
			local ids = {}
			for i = 1, #bands do
				ids[i] = bands[i].id
			end
			local mythic, rare = ids[#ids], ids[1]
			local mine = { items = pieces({ rare, ids[4] }), cash = 4500, ready = false, sure = false }
			local theirs = { items = pieces({ "copper_howl" }), cash = 0, ready = true, sure = false }
			if moment == "empty" then
				mine.items, mine.cash, theirs.items, theirs.ready = {}, 0, {}, false
			elseif moment == "uneven" then
				mine.items, mine.cash, theirs.items =
					pieces({ mythic, ids[3], ids[9], ids[10] }), 0, pieces({ rare })
			end
			if moment == "review" or moment == "uneven" or moment == "saving" then
				mine.ready, theirs.ready, theirs.sure = true, true, true
				mine.sure = moment == "saving"
			end
			for i, side in { mine, theirs } do
				local across = if i == 1 then theirs else mine
				side.fair, side.most = 0, 0
				for _, piece in across.items do
					side.fair += Collection.worth(piece.band)
				end
				side.most = side.fair * 2
			end
			local phase = if moment == "uneven" then "review" elseif moment == "empty" then "offer" else moment
			local _, wait = TradeView.open(gui, {
				name = "GuitarHero_Ben2015",
				phase = phase,
				mine = mine,
				theirs = theirs,
				spare = pieces(if moment == "empty" then { ids[2], ids[5], ids[12] } else ids),
			}, { piece = noop, cash = noop, ready = noop, sure = noop, leave = noop })
			wait(if moment == "review" then 2.4 else 0)
		end)
	end
	screen("tradelist_" .. tag, w, h, scale, function(env)
		env.fakes.BandGearController = {}
		local controller = env.require("client/controllers/TradeController")
		local list = controller.rows({
			tradesLeft = 7,
			asked = { id = 2 },
			players = {
				{ id = 1, name = "Ana", free = true },
				{ id = 2, name = "GuitarHero_Ben2015", free = true },
				{ id = 3, name = "Cleo", free = false },
			},
		})
		env.require("client/controllers/Panel").open("Trade band gear", list)
	end)
	screen("pay_" .. tag, 260, 92, 1, function(env)
		local reputation = if tag == "phone" then -2 else 4
		env.require("client/world/PayText").show(roblox.Instance.new("Part"), 1250000, reputation)
	end)
	screen("prompt_" .. tag, 200, 54, 1, function(env, playerGui)
		local Prompts = env.require("client/world/Prompts")
		local kinds = roblox.Enum.ProximityPromptInputType
		local part = roblox.Instance.new("Part")
		local options = { object = "Reception", action = "Staff", reach = 9 }
		if tag == "phone" then
			options = { object = "Practice Room", action = "What do I need?", reach = 9 }
		end
		local prompt = Prompts.new(part, options, function() end)
		Prompts.draw(prompt, if tag == "phone" then kinds.Touch else kinds.Keyboard, playerGui)
	end)
	screen("store_" .. tag, w, h, scale, function(env, playerGui)
		local StoreView = env.require("client/ui/StoreView")
		local store = env.require("shared/config/store")
		local gui = roblox.Instance.new("ScreenGui")
		gui.AbsoluteSize = Offline.screen
		gui.Parent = playerGui
		local player = { cash = 900, reputation = 20, items = {}, cables = {}, shop = {}, priceCut = 0 }
		local states = { "buy", "short", "locked", "owned", "needed", "soon" }
		local function lookOf(item)
			local n = 0
			for i, other in store.sections[1].items do
				n = if other == item then i else n
			end
			return { state = states[(n - 1) % #states + 1], player = player }
		end
		local none = function() end
		local calls = {
			open = none,
			buy = none,
			close = none,
			count = if tag == "phone" then 3 else 1,
			setCount = none,
		}
		local room = Vector2.new(w / scale, h / scale)
		local tabs = env.require("shared/store/Store").tabs(false)
		StoreView.panel(gui, store.sections[1], tabs, lookOf, player, h < 500, room, calls, 60, 100)
	end)
	screen("cashier_" .. tag, w, h, scale, function(env, playerGui)
		local StoreView = env.require("client/ui/StoreView")
		local Store = env.require("shared/store/Store")
		local gui = roblox.Instance.new("ScreenGui")
		gui.AbsoluteSize = Offline.screen
		gui.Parent = playerGui
		local player = { cash = 900, reputation = 20, items = {}, cables = {}, shop = {}, priceCut = 0 }
		local function lookOf(item)
			return { state = Store.stateOf(item, player, nil, 3), player = player, count = 3 }
		end
		local none = function() end
		local calls = {
			open = none,
			buy = none,
			close = none,
			count = if tag == "phone" then 3 else 1,
			setCount = none,
		}
		local tabs = Store.tabs(true)
		StoreView.panel(
			gui,
			tabs[1],
			tabs,
			lookOf,
			player,
			h < 500,
			Vector2.new(w / scale, h / scale),
			calls,
			60,
			100
		)
	end)
	for _, tab in { "all", "speakers" } do
		screen("inventory" .. tab .. "_" .. tag, w, h, scale, function(env, playerGui)
			local gui = roblox.Instance.new("ScreenGui")
			gui.AbsoluteSize = Offline.screen
			gui.Parent = playerGui
			local Stock = env.require("shared/studio/Stock")
			local Rent = env.require("shared/clients/Rent")
			local list, items =
				{ "drum_kit", "guitar_hall", "mixer_8ch", "speaker_small", "power_strip_4" }, {}
			for _, defId in
				{ "mic_dynamic", "mic_dynamic", "mic_dynamic", "keys_stage", "rug_round", "bass_trap" }
			do
				table.insert(list, defId)
			end
			for i, defId in list do
				items[i] = { id = "i" .. i, defId = defId }
			end
			local tabs = { { id = "all", name = "All", icon = "gear", accent = "#F2A33A", count = #items } }
			local tiles, count = {}, {}
			for _, pile in Stock.loose(items) do
				count[pile.section] = (count[pile.section] or 0) + #pile.ids
				if tab == "all" or tab == pile.section then
					table.insert(tiles, {
						key = pile.defId,
						name = pile.name,
						count = #pile.ids,
						gain = Rent.text(pile.defId),
						section = pile.section,
					})
				end
			end
			for _, section in env.require("shared/config/gearSections") do
				local entry = table.clone(section)
				entry.count = count[section.id] or 0
				table.insert(tabs, entry)
			end
			table.insert(
				tabs,
				{ id = "here", name = "In room", icon = "home", accent = "#7FCB8B", count = 6 }
			)
			local none = function() end
			local room = (w - 12 * scale - 104 * scale) / scale
			local shelf =
				{ tabs = tabs, tab = tab, tiles = tiles, grouped = tab == "all", empty = "", placeAll = true }
			local calls = { open = none, pick = none, placeAll = none, close = none }
			local frame = env.require("client/ui/InventoryView").draw(gui, shelf, math.min(1000, room), calls)
			frame.AnchorPoint = Vector2.new(0, 1)
			frame.Position = roblox.UDim2.new(0, 12 * scale, 1, -12 * scale)
		end)
	end
	screen("storecard_" .. tag, w, h, scale, function(env, playerGui)
		local StoreView = env.require("client/ui/StoreView")
		local gui = roblox.Instance.new("ScreenGui")
		gui.AbsoluteSize = Offline.screen
		gui.Parent = playerGui
		local player = { cash = 1e6, reputation = 2000, items = {}, cables = {}, shop = {}, priceCut = 0 }
		for i, id in { "guitar_hall", "mixer_8ch" } do
			local item
			for _, section in env.require("shared/config/store").sections do
				for _, one in section.items do
					item = if one.id == id then one else item
				end
			end
			local look = { state = if i == 1 then "buy" else "short", player = player, count = i }
			local none = function() end
			local frame =
				StoreView.card(gui, item, look, h < 500, if i == 1 then 460 else 330, none, none, none)
			frame.Position = roblox.UDim2.fromOffset(
				(if h < 500 then 60 else 30 + 300 * (i - 1)) * scale,
				(if h < 500 then 20 + 170 * (i - 1) else 60) * scale
			)
		end
	end)
	screen("ride_" .. tag, w, h, scale, function(env)
		env.require("client/ui/Curtain").close("Your studio", "Music Store")
	end)
end
