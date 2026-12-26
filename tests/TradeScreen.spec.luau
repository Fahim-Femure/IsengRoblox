-- Trading on the screen (GDD 16.3): what the player sees comes from the server, and every key asks for exactly one thing.
-- The rules are in tests/Trading, the transfer in tests/TradeService.
local roblox = require("@lune/roblox")

local Collection = require("../src/shared/collection/Collection")
local Offline = require("./lib/Offline")
local Worth = require("../src/shared/trade/Worth")
local Swap = require("../src/shared/trade/Swap")
local config = require("../src/shared/config/trade")
local messages = require("../src/shared/config/messages")
local plot = require("../src/shared/config/plot")

local RARE, OTHER_RARE, LEGENDARY = "tin_basilisk", "brine_fins", "copper_howl"

local function piece(band, serial)
	return { key = Collection.keyOf(band, serial), band = band, serial = serial }
end

local function side(items, cash, across)
	local s = { items = items, cash = cash or 0, ready = false, sure = false, fair = 0, most = 0 }
	for _, other in across or {} do
		s.fair += Collection.worth(other.band)
	end
	s.most = s.fair * config.mostTimes
	return s
end

-- The controller on a screen, without a server. `size`: of the screen.
local function screen(size)
	local before = Offline.screen
	Offline.screen = size or roblox.Vector2.new(844, 390)
	local gui = roblox.Instance.new("ScreenGui")
	gui.AbsoluteSize = Offline.screen
	local sent, listening, said = {}, {}, {}
	local own = { collection = {} }
	local stateChanged, openTrade
	local env = Offline.new({
		HudController = setmetatable({
			gui = function()
				return gui
			end,
			showMessage = function(text, kind)
				table.insert(said, { text = text, kind = kind })
			end,
		}, {
			__index = function()
				return function() end
			end,
		}),
		StateController = {
			get = function()
				return own
			end,
			onChanged = function(callback)
				stateChanged = callback
			end,
		},
		BandGearController = {
			onTrade = function(callback)
				openTrade = callback
			end,
		},
		ModelThumb = { new = function() end },
	}, {
		TextService = {
			GetTextSize = function(_, text, textSize)
				return roblox.Vector2.new(#text * textSize * 0.4, textSize)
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
				}
			end,
		},
	}, function(name)
		return {
			FireServer = function(_, ...)
				table.insert(sent, { ... })
			end,
			OnClientEvent = {
				Connect = function(_, callback)
					listening[name] = callback
				end,
			},
		}
	end)
	local controller = env.require("client/controllers/TradeController")
	controller.start()
	local s = { gui = gui, sent = sent, said = said, own = own, controller = controller, env = env }
	function s.tell(name, ...)
		listening[name](...)
	end
	function s.stateChanged()
		stateChanged()
	end
	function s.open()
		openTrade()
	end
	function s.key(name)
		local key = gui:FindFirstChild(name, true)
		assert(key, "no key " .. name)
		return key
	end
	-- Taps a key and returns what the server hears; nil if the key cannot be used right now.
	function s.tap(name)
		local n = #sent
		if s.key(name).Interactable == false then
			return nil
		end
		Offline.tap(s.key(name))
		assert(#sent <= n + 1, name .. " asked more than once")
		return if #sent > n then sent[#sent] else nil
	end
	function s.done()
		Offline.screen = before
	end
	return s
end

local function seat(mine, theirs, phase, wait)
	return {
		tradesLeft = 5,
		minutes = 0,
		seat = {
			id = 2,
			name = "Ben",
			phase = phase or "offer",
			wait = wait or 0,
			mine = mine,
			theirs = theirs,
		},
	}
end

return function(T)
	T.describe("The words and numbers", function()
		T.it("Cash goes up and down in ten steps to the fair price, within the limit", function()
			local s = side({}, 0, { piece(RARE, 1) })
			local steps = 0
			while s.cash < s.fair do
				local to = Worth.step(s, 1)
				T.truthy(to > s.cash)
				s.cash = to
				steps += 1
			end
			T.eq(s.cash, s.fair)
			T.eq(steps, 10)
			for _ = 1, 30 do
				s.cash = Worth.step(s, 1)
			end
			T.eq(s.cash, s.most)
			s.cash = 1234
			T.eq(Worth.step(s, -1), 1200)
			T.eq(Worth.step(s, 1), 1500)
			for _ = 1, 30 do
				s.cash = Worth.step(s, -1)
			end
			T.eq(s.cash, 0)
		end)

		T.it("the Cash that makes it even counts the pieces on both sides", function()
			local rare, legendary = { piece(RARE, 1) }, { piece(LEGENDARY, 1) }
			local mine = side(rare, 0, legendary)
			local theirs = side(legendary, 0, rare)
			local even = Worth.even(mine, theirs)
			T.eq(even, Collection.worth(LEGENDARY) - Collection.worth(RARE))
			T.eq(Worth.even(theirs, mine), 0)
			T.eq(Worth.even(side(rare), side({})), 0)
			mine.cash = even
			T.near(Worth.of(mine, theirs), Worth.of(theirs, mine), 1)
			T.eq(Worth.priceText(mine, theirs), "Makes it even")
			mine.cash = even + 100
			T.eq(Worth.priceText(mine, theirs), "More than even")
			mine.cash = 100
			T.eq(string.sub(Worth.priceText(mine, theirs), 1, 8), "Even at ")
		end)

		T.it("warns who gives much more than they get, and only them", function()
			local good, bad = side({ piece(LEGENDARY, 1) }), side({ piece(RARE, 1) })
			T.truthy(Worth.isUneven(good, bad))
			T.falsy(Worth.isUneven(bad, good))
			local same = side({ piece(OTHER_RARE, 1) })
			T.falsy(Worth.isUneven(same, bad))
		end)

		T.it("there are words for every reason a trade can fail", function()
			local fs = require("@lune/fs")
			for _, path in { "src/shared/trade/Swap.luau", "src/server/services/TradeService.luau" } do
				for code in string.gmatch(fs.readFile(path), '"(TRADE_[A-Z]+)"') do
					T.truthy(messages.trade[code], code)
				end
			end
			for code, text in messages.trade do
				T.truthy(#text < 75, code .. " fits on one or two lines")
			end
			T.eq(type(Swap.problem), "function")
		end)
	end)

	T.describe("The list of players", function()
		T.it("asks for it while it is open, and shows who can trade", function()
			local s = screen()
			s.tell("TradeState", { tradesLeft = 5, minutes = 0 })
			s.open()
			T.eq(s.sent[1][1], "watch")
			T.eq(s.sent[1][2], true)
			s.tell("TradeState", {
				tradesLeft = 5,
				minutes = 0,
				players = { { id = 2, name = "Ben", free = true }, { id = 3, name = "Cleo", free = false } },
			})
			local rows = s.controller.rows({
				tradesLeft = 5,
				players = { { id = 2, name = "Ben", free = true }, { id = 3, name = "Cleo", free = false } },
			})
			T.eq(#rows, 3)
			T.eq(rows[2].enabled, true)
			T.eq(rows[3].enabled, false)
			rows[2].onClick()
			T.eq(s.sent[#s.sent][1], "invite")
			T.eq(s.sent[#s.sent][2], 2)
			Offline.tap(s.key("PanelClose"))
			T.eq(s.sent[#s.sent][1], "watch")
			T.eq(s.sent[#s.sent][2], false)
			s.done()
		end)

		T.it("opens at once, also before the server has said anything", function()
			local s = screen()
			s.open()
			T.truthy(s.key("Panel"))
			s.tell("TradeState", { tradesLeft = 5, minutes = 0, players = {} })
			T.truthy(s.key("Panel"), "still open")
			T.eq(#s.sent, 1)
			T.eq(s.sent[1][2], true)
			s.done()
		end)

		T.it("says how long a new player has to wait, and lets nobody ask before", function()
			local s = screen()
			local rows = s.controller.rows({
				problem = "TRADE_NEW",
				minutes = 42,
				tradesLeft = 10,
				players = { { id = 2, name = "Ben", free = true } },
			})
			T.truthy(string.find(rows[1].sub, "42"))
			T.eq(rows[2].enabled, false)
			T.truthy(string.find(s.controller.rows({ tradesLeft = 1, minutes = 0 })[2].text, "Nobody"))
			s.done()
		end)
	end)

	T.describe("Being asked", function()
		T.it("one card, one answer, and it goes away with the question", function()
			local s = screen()
			local asked = { tradesLeft = 5, minutes = 0, invite = { id = 2, name = "Ben", seconds = 30 } }
			s.tell("TradeState", asked)
			local card = s.key("TradeInvite")
			s.tell("TradeState", asked)
			T.eq(s.key("TradeInvite"), card, "not drawn again under a finger")
			local request = s.tap("Yes")
			T.eq(request[1], "answer")
			T.eq(request[2], true)
			T.eq(s.tap("No")[2], false)
			s.tell("TradeState", { tradesLeft = 5, minutes = 0 })
			T.eq(s.gui:FindFirstChild("TradeInvite"), nil)
			s.done()
		end)
	end)

	T.describe("The table", function()
		T.it("every key asks for one thing", function()
			local s = screen()
			s.own.collection = { piece(RARE, 1), piece(RARE, 2) }
			local theirs = { piece(LEGENDARY, 9) }
			local mine = side({ piece(RARE, 1) }, 0, theirs)
			s.tell("TradeState", seat(mine, side(theirs)))
			local spare = s.key("Spare")
			T.eq(spare:FindFirstChild("Piece_" .. RARE .. "_1"), nil, "it is on the table")
			T.truthy(spare:FindFirstChild("Piece_" .. RARE .. "_2"))
			local put = s.tap("Piece_" .. RARE .. "_2")
			T.eq(table.concat({ put[1], put[2], tostring(put[3]) }, " "), "piece tin_basilisk_2 true")
			local take = s.tap("Piece_" .. RARE .. "_1")
			T.eq(table.concat({ take[1], take[2], tostring(take[3]) }, " "), "piece tin_basilisk_1 false")
			T.eq(s.tap("More")[2], Worth.step(mine, 1))
			T.eq(s.tap("Less"), nil, "there is no Cash to take back")
			T.eq(s.tap("Fair")[2], Worth.even(mine, side(theirs)))
			local ready = s.tap("Ready")
			T.eq(ready[1], "ready")
			T.eq(ready[2], true)
			T.eq(s.tap("Close")[1], "leave")
			s.done()
		end)

		T.it("nobody is ready for nothing", function()
			local s = screen()
			s.own.collection = { piece(RARE, 1) }
			s.tell("TradeState", seat(side({}), side({})))
			T.eq(s.tap("Ready"), nil)
			T.eq(s.gui:FindFirstChild("More", true), nil, "no Cash for nothing")
			s.tell("TradeState", seat(side({ piece(RARE, 1) }), side({})))
			T.eq(s.tap("Ready"), nil)
			s.done()
		end)

		T.it("before the last yes nothing can be changed, only taken back", function()
			local s = screen()
			s.own.collection = { piece(RARE, 1) }
			local mine, theirs = side({ piece(RARE, 1) }), side({ piece(OTHER_RARE, 4) })
			s.tell("TradeState", seat(mine, theirs, "review", 3))
			T.eq(s.gui:FindFirstChild("Spare", true), nil)
			T.eq(s.tap("Piece_" .. RARE .. "_1"), nil)
			T.eq(s.tap("Back")[2], false)
			T.eq(s.tap("Sure")[1], "sure")
			s.tell("TradeState", seat(mine, theirs, "saving"))
			for _, name in { "Close", "Sure", "Back" } do
				T.eq(s.gui:FindFirstChild(name, true), nil, name)
			end
			s.tell("TradeState", { tradesLeft = 4, minutes = 0 })
			T.eq(s.gui:FindFirstChild("TradeTable"), nil)
			s.done()
		end)

		T.it("stays as it is while Cash comes in, and follows the pieces", function()
			local s = screen()
			s.own.collection = { piece(RARE, 1) }
			s.tell("TradeState", seat(side({}), side({})))
			local before = s.key("TradeTable")
			s.own.cash = 5
			s.stateChanged()
			T.eq(s.key("TradeTable"), before, "a tap would miss its key")
			s.own.collection = { piece(RARE, 1), piece(RARE, 2) }
			s.stateChanged()
			T.truthy(s.key("Spare"):FindFirstChild("Piece_" .. RARE .. "_2"))
			s.done()
		end)

		T.it("fits every screen, with every key large enough for a finger", function()
			for _, size in { { 1280, 720 }, { 844, 354 }, { 667, 339 }, { 568, 284 } } do
				local s = screen(roblox.Vector2.new(size[1], size[2]))
				local mine = { piece(RARE, 1), piece(RARE, 2), piece(OTHER_RARE, 3), piece(LEGENDARY, 4) }
				for phase in { offer = true, review = true, saving = true } do
					s.tell("TradeState", seat(side(mine, 0, mine), side(mine, 0, mine), phase, 0))
					local frame = s.key("TradeTable")
					local k = frame:FindFirstChildOfClass("UIScale").Scale
					local w, h = frame.Size.X.Offset * k, frame.Size.Y.Offset * k
					T.truthy(w <= size[1] and h <= size[2], size[1] .. ": " .. w .. " x " .. h)
					for _, inst in frame:GetDescendants() do
						if inst:IsA("TextButton") and k == 1 then
							local bw, bh = inst.Size.X.Offset, inst.Size.Y.Offset
							T.truthy(bw >= 44 and bh >= 44, inst.Name .. " " .. bw .. " x " .. bh)
						end
						if inst:IsA("GuiObject") and inst.Parent == frame and inst.Size.X.Scale == 0 then
							local right = inst.Position.X.Offset + inst.Size.X.Offset
							local below = inst.Position.Y.Offset + inst.Size.Y.Offset
							T.truthy(right <= frame.Size.X.Offset, inst.Name .. " sticks out to the right")
							T.truthy(below <= frame.Size.Y.Offset, inst.Name .. " sticks out below")
						end
					end
				end
				s.done()
			end
		end)

		T.it("says what came out of it", function()
			local s = screen()
			s.tell("ActionResult", "trade", true, nil, { items = { piece(LEGENDARY, 9) }, cash = 3000 })
			T.eq(s.said[1].text, "Traded! You got Copper Howl Guitar #009 and 3K Cash.")
			s.tell("ActionResult", "trade", false, "TRADE_NO", "100% Ben")
			T.eq(s.said[2].text, "100% Ben does not want to trade right now.")
			s.tell("ActionResult", "trade", false, "SOMETHING_NEW")
			T.eq(s.said[3].text, messages.trade.OTHER)
			s.tell("ActionResult", "buy", false, "TRADE_NO")
			T.eq(#s.said, 3)
			s.done()
		end)
	end)

	T.describe("The Trading Post", function()
		local function built()
			local env = Offline.new({})
			local folder = roblox.Instance.new("Folder")
			local post = env.require("server/lib/TradingPost")
			post.build(folder)
			return folder:FindFirstChild(post.NAME), post
		end

		T.it("stands in the park, clear of the lanes and of the Encore Hall", function()
			local folder = built()
			local street = plot.street
			local low, high = math.huge, -math.huge
			for _, p in folder:GetDescendants() do
				if p:IsA("BasePart") then
					local reach = p.Size.Magnitude / 2
					T.truthy(math.abs(p.CFrame.Position.Z) < street.park, p.Name)
					if p.CanCollide and p.Shape == roblox.Enum.PartType.Block then
						low = math.min(low, p.CFrame.Position.X - p.Size.X / 2)
						high = math.max(high, p.CFrame.Position.X + p.Size.X / 2)
					end
					T.truthy(reach < 25)
				end
			end
			T.truthy(low > street.hall + 6, "a way between it and the hall")
			T.truthy(low >= street.post.x - street.post.half - 1)
			T.truthy(high <= street.post.x + street.post.half + 1)
			T.truthy(#folder:GetDescendants() < 170, #folder:GetDescendants() .. " pieces")
		end)

		T.it("has one desk, and its name can be read from both rows of plots", function()
			local folder = built()
			local desks, faces = 0, {}
			for _, inst in folder:GetDescendants() do
				desks += if inst.Name == "TradeDesk" then 1 else 0
				if inst:IsA("SurfaceGui") then
					local board = inst.Parent
					T.eq(inst.Face, roblox.Enum.NormalId.Front)
					T.eq(inst:FindFirstChildOfClass("TextLabel").Text, "TRADING POST")
					local out = board.CFrame.LookVector.Z
					T.truthy(math.abs(out) > 0.99)
					T.truthy(out * board.CFrame.Position.Z > 0, "it looks outwards")
					table.insert(faces, out)
				end
			end
			T.eq(desks, 1)
			T.eq(#faces, 2)
			T.truthy(faces[1] * faces[2] < 0)
		end)

		T.it("visitors arrive on a record, look at the desk and stand in nothing", function()
			local folder, post = built()
			local desk = folder:FindFirstChild("TradeDesk")
			for n = 1, 4 do
				local at = post.arrival(n)
				local way = desk.CFrame.Position - at.Position
				T.truthy(way.Magnitude < 13, "within reach of the desk: " .. way.Magnitude)
				local flat = roblox.Vector3.new(way.X, 0, way.Z).Unit
				T.truthy(at.LookVector:Dot(flat) > 0.99)
				for _, p in folder:GetDescendants() do
					if p:IsA("BasePart") and p.CanCollide then
						local on = p.CFrame:PointToObjectSpace(at.Position)
						local inside = math.abs(on.X) < p.Size.X / 2 + 1
							and math.abs(on.Y) < p.Size.Y / 2 + 1
							and math.abs(on.Z) < p.Size.Z / 2 + 1
						T.falsy(inside, "in " .. p.Name)
					end
				end
			end
		end)

		T.it("only uses the colours of the town", function()
			local palette = {}
			for _, value in require("../src/shared/config/town").colors do
				palette[value] = true
			end
			for _, p in (built()):GetDescendants() do
				if p:IsA("BasePart") then
					local c = p.Color
					local hex = string.format(
						"#%02X%02X%02X",
						math.floor(c.R * 255 + 0.5),
						math.floor(c.G * 255 + 0.5),
						math.floor(c.B * 255 + 0.5)
					)
					T.truthy(palette[hex], hex)
				end
			end
		end)
	end)
end
