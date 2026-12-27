-- What a player reads and can press while a studio of theirs stands empty (audit B3, C13): the list of what it needs, at
-- home and in the Music Store, and the list of clients. The rules are in tests/Needs.
local roblox = require("@lune/roblox")

local Bands = require("../src/shared/clients/Bands")
local Money = require("../src/shared/economy/Money")
local Offline = require("./lib/Offline")
local Quote = require("../src/shared/clients/Quote")
local Store = require("../src/shared/store/Store")
local Style = require("../src/shared/clients/Style")
local economy = require("../src/shared/config/economy")

local SOLO = { "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small", "power_strip_4" }
local DUO = { "mic_dynamic", "guitar_basic", "mixer_2ch", "speaker_small", "power_strip_4" }

local function texts(root)
	local list = {}
	for _, inst in root:GetDescendants() do
		if inst:IsA("TextLabel") or inst:IsA("TextButton") then
			table.insert(list, inst.Text)
		end
	end
	return list
end

-- What the server says about a player with a garage that runs and a Practice Room with `room` in it.
local function player(room, loose, changes)
	local s = {
		cash = 5000,
		reputation = 40,
		studios = { "garage_booth", "practice_room" },
		items = {},
		cables = {},
		shop = {},
		styles = {},
		priceCut = 0,
		tutorialDone = true,
		perks = {},
		boosts = {},
		bandsMet = {},
		city = {
			id = "rock",
			moves = 0,
			equity = 0,
			bonuses = {},
			choices = {},
			needs = {},
			ready = false,
			gain = 0,
		},
	}
	local function add(list, studioId)
		for _, defId in list do
			table.insert(s.items, {
				id = "i" .. (#s.items + 1),
				defId = defId,
				spot = if studioId then { studio = studioId, x = 5, z = 5, r = 0 } else nil,
			})
		end
	end
	add(SOLO, "garage_booth")
	add(room, "practice_room")
	add(loose or {}, nil)
	for key, value in changes or {} do
		s[key] = value
	end
	return s
end

-- The real controllers on a screen; the server, the HUD and the ways through town are stand-ins.
local function screen()
	local gui = roblox.Instance.new("ScreenGui")
	gui.AbsoluteSize = roblox.Vector2.new(1280, 720)
	local sent, listening, said, went, answers = {}, {}, {}, {}, {}
	local hud = { inStore = false }
	local env = Offline.new({
		HudController = setmetatable({
			gui = function()
				return gui
			end,
			isInStore = function()
				return hud.inStore
			end,
			showMessage = function(text)
				table.insert(said, text)
			end,
			currentStudio = function()
				return "garage_booth"
			end,
			setStudios = function(list)
				hud.studios = list
			end,
			signal = function()
				return hud.score or 0, 55
			end,
			setClientBanner = function(banner)
				hud.banner = banner
			end,
			onClients = function(callback)
				hud.openClients = callback
			end,
			onStartSession = function(callback)
				hud.pressStart = callback
			end,
			isTeaching = function()
				return hud.teaching == true
			end,
		}, {
			__index = function()
				return function() end
			end,
		}),
		TravelController = {
			go = function(id)
				table.insert(went, id)
			end,
		},
		WiringController = {
			visit = function(id)
				table.insert(went, id)
			end,
			watch = function()
				hud.watched = #sent -- before anything is asked for
			end,
			signalOf = function(id)
				local signal = hud.signals and hud.signals[id] or { hud.score or 0, 55 }
				return signal[1], signal[2]
			end,
		},
		PlacementController = {
			begin = function(id)
				hud.inHand = id
			end,
		},
		StaffController = {
			isOnDuty = function()
				return false
			end,
		},
		BandGearController = {
			offer = function()
				return nil
			end,
		},
		ModelThumb = { new = function() end },
	}, {
		RunService = { Heartbeat = { Connect = function() end } },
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
				}
			end,
		},
	}, function(name)
		return {
			FireServer = function(_, ...)
				table.insert(sent, { name, ... })
			end,
			OnClientEvent = {
				Connect = function(_, callback)
					listening[name] = callback
					if name == "ActionResult" then
						table.insert(answers, callback)
					end
				end,
			},
		}
	end)
	env.task.spawn = function(run, ...)
		run(...)
	end
	local s = { gui = gui, sent = sent, said = said, went = went, hud = hud, env = env }
	s.state = env.require("client/controllers/StateController")
	s.needs = env.require("client/controllers/NeedsController")
	s.panel = env.require("client/controllers/Panel")
	s.clients = env.require("client/controllers/ClientPanelController")
	s.state.start()
	s.needs.start()
	s.clients.init()
	s.clients.start()
	function s.tell(state)
		listening.PlayerState(state)
	end
	function s.waiting(list, active)
		listening.ClientState({ waiting = list, active = active or {} })
	end
	function s.answer(...)
		for _, callback in answers do
			callback(...)
		end
	end
	-- The key of the row that begins with `text`.
	function s.key(text)
		for _, row in gui:GetDescendants() do
			local first = if string.find(row.Name, "^Row")
				then row:FindFirstChildWhichIsA("TextLabel")
				else nil
			if first and string.sub(first.Text, 1, #text) == text then
				return row:FindFirstChildWhichIsA("TextButton")
			end
		end
		error("no row " .. text)
	end
	return s
end

local function waiting(id, archetypeId, name)
	return {
		id = id,
		archetypeId = archetypeId,
		name = name or "Mika",
		leavesIn = 50,
		walking = false,
		special = false,
		arrivedAt = 0,
	}
end

return function(T)
	T.describe("What an empty studio needs, on the screen", function()
		T.it(
			"the box on the HUD names the room and the price, and its key goes the way to a full one",
			function()
				local s = screen()
				s.tell(player(SOLO, nil, { studios = { "garage_booth" } }))
				T.eq(s.needs.card(s.state.get()), nil, "nothing is empty")
				local state = player({})
				s.tell(state)
				local cost = 0
				for _, defId in DUO do
					cost += Store.price(Store.byRef(defId), state)
				end
				local card = s.needs.card(state)
				T.eq(card.title, "Fill the Practice Room")
				T.eq(card.value, "5 pieces to buy for " .. Money.short(cost) .. " Cash")
				T.eq(card.key, "Show me")
				T.eq(card.good, true)
				-- The list, and from there to the store.
				s.needs.press()
				T.truthy(s.panel.isOpen("Practice Room: what it needs"))
				local said = texts(s.gui)
				for _, text in { "For your first Garage Duo there", "Clients pay x5", "Electric Guitar" } do
					T.contains(said, text)
				end
				T.contains(said, "0 of 5 pieces are in the room")
				Offline.tap(s.key("For your first"))
				T.eq(s.went[1], "store")
				T.falsy(s.panel.isOpen())
				T.eq(#s.sent, 0, "nothing is bought from home")
				-- All of it bought: home, and into the room with it, nothing else.
				s.hud.inStore = true
				s.tell(player({}, DUO))
				T.eq(s.needs.card(s.state.get()).keyInStore, "Go home")
				s.needs.press()
				T.eq(s.went[2], "home")
				s.hud.inStore = false
				T.eq(s.needs.card(s.state.get()).key, "Place it")
				s.needs.press()
				T.eq(s.went[3], "practice_room")
				T.eq(s.hud.watched, 0, "the player looks into the room first")
				T.eq(#s.sent, 1)
				T.eq(table.concat(s.sent[1], " "), "RequestPlaceAll practice_room needed")
				s.needs.press()
				T.eq(#s.sent, 1, "asked once")
				s.tell(player(DUO))
				T.eq(s.needs.card(s.state.get()), nil)
			end
		)

		T.it("in the store it buys all of it, or one by one, and follows what is bought", function()
			local s = screen()
			s.hud.inStore = true
			s.tell(player({ "mic_dynamic" }, { "mixer_2ch" }))
			s.needs.press()
			local title = "Practice Room: what it needs"
			T.truthy(s.panel.isOpen(title))
			Offline.tap(s.key("Electric Guitar"))
			T.eq(table.concat(s.sent[1], " "), "RequestBuy buy_guitar_basic 1")
			Offline.tap(s.key("For your first"))
			T.eq(#s.sent, 4, "the three that are missing")
			local asked = {}
			for i = 2, 4 do
				asked[s.sent[i][2]] = s.sent[i][3]
			end
			T.eq(asked.buy_guitar_basic, 1)
			T.eq(asked.buy_speaker_small, 1)
			T.eq(asked.buy_power_strip_4, 1)
			T.contains(texts(s.gui), "In your Inventory")
			s.tell(player({ "mic_dynamic" }, { "mixer_2ch", "guitar_basic", "speaker_small" }))
			T.truthy(s.panel.isOpen(title), "the list stays")
			T.contains(texts(s.gui), "1 of 5 pieces are in the room")
			-- With the last one the list has nothing left to buy.
			s.tell(
				player({ "mic_dynamic" }, { "mixer_2ch", "guitar_basic", "speaker_small", "power_strip_4" })
			)
			Offline.tap(s.key("For your first"))
			T.eq(s.went[1], "home")
			T.eq(#s.sent, 4)
		end)

		T.it("what cannot be paid cannot be pressed", function()
			local s = screen()
			s.hud.inStore = true
			local state = player({}, nil, { cash = 60 })
			s.tell(state)
			T.eq(s.needs.card(state).good, false)
			s.needs.press()
			T.eq(s.key("For your first").Interactable, false)
			for _, defId in DUO do
				local item = Store.byRef(defId)
				T.eq(s.key(item.name).Interactable, Store.price(item, state) <= 60, defId)
			end
		end)

		T.it("one piece can be taken from the list into the hand", function()
			local s = screen()
			s.tell(player({}, { "mixer_2ch" }))
			s.needs.press()
			Offline.tap(s.key("2-Channel Mixer"))
			T.eq(s.went[1], "practice_room")
			T.eq(s.hud.inHand, "i6")
			T.falsy(s.panel.isOpen())
		end)

		T.it("the first steps have a list of their own", function()
			local s = screen()
			s.tell(player({}, nil, { tutorialDone = false }))
			T.eq(s.state.needs(), nil)
			s.needs.press()
			T.falsy(s.panel.isOpen())
			T.eq(s.state.get().wanted, nil)
		end)

		T.it("the store marks what the room still needs, and for which one", function()
			local s = screen()
			s.tell(player({ "mic_dynamic" }))
			local state = s.state.get()
			local guitar, keyboard = Store.byRef("guitar_basic"), Store.byRef("keyboard")
			T.eq(Store.stateOf(guitar, state), "needed")
			T.eq(Store.note(guitar, state, "needed"), "For your Practice Room")
			T.eq(Store.stateOf(Store.byRef("mic_dynamic"), state), "buy")
			T.truthy(Store.stateOf(keyboard, state) ~= "needed")
		end)
	end)

	T.describe("The list of clients", function()
		T.it("says which pieces are missing, by name, and takes no tap that leads nowhere", function()
			local s = screen()
			s.tell(player({ "mic_dynamic" }))
			s.waiting({ waiting(1, "garage_duo") })
			s.hud.openClients()
			local key = s.key("Mika, Garage Duo")
			T.eq(key.Interactable, false)
			local said = texts(s.gui)
			T.contains(said, "Not yet")
			local found = false
			for _, text in said do
				found = found or string.find(text, "needs", 1, true) ~= nil
			end
			T.truthy(found)
			T.eq(#s.sent, 0)
		end)

		T.it(
			"names the studio where they would pay most, and a better one only if little is missing",
			function()
				local s = screen()
				local function under(name)
					local row = s.key(name).Parent
					local said = {}
					for _, text in texts(row) do
						if string.find(text, "needs", 1, true) or string.find(text, "To ", 1, true) then
							table.insert(said, text)
						end
					end
					return table.concat(said, "|")
				end
				-- Nobody can play a synth duo yet: not the garage, though that is free as well.
				s.tell(player({}, nil, { reputation = 100 }))
				s.waiting({ waiting(1, "synth_duo", "Yuki"), waiting(2, "solo_acoustic", "Ava") })
				s.hud.openClients()
				T.truthy(string.find(under("Yuki"), "Practice needs", 1, true), under("Yuki"))
				T.truthy(string.find(under("Ava"), "To Garage$"), under("Ava"))
				s.panel.close()
				s.tell(player({ "mic_dynamic", "mixer_2ch", "speaker_small", "power_strip_4" }))
				s.hud.openClients()
				T.truthy(
					string.find(under("Ava"), "To Garage. Practice needs Acoustic Guitar", 1, true),
					under("Ava")
				)
			end
		)

		T.it("shows what somebody pays in the studio they wait for (audit B5)", function()
			local s = screen()
			s.tell(player(DUO))
			s.waiting({ waiting(1, "garage_duo") })
			s.hud.openClients()
			local function cash()
				return s.gui:FindFirstChild("Pill_cash", true):FindFirstChildWhichIsA("TextLabel").Text
			end
			local free = cash()
			T.eq(s.key("Mika, Garage Duo").Interactable, true)
			s.waiting({ waiting(1, "garage_duo") }, {
				{
					id = 9,
					archetypeId = "garage_duo",
					name = "Ana",
					studioId = "practice_room",
					state = "seated",
				},
			})
			T.contains(texts(s.gui), "Busy")
			T.eq(cash(), free, "the same as when it was free")
		end)

		T.it("the banner says how cosy the room is once the signal is fine (audit B4)", function()
			local s = screen()
			local here = {
				id = 9,
				archetypeId = "solo_acoustic",
				name = "Ana",
				studioId = "garage_booth",
				state = "seated",
			}
			s.tell(player(DUO))
			s.waiting({}, { here })
			T.eq(s.hud.banner.hint, "Signal 0, goal 55")
			T.falsy(s.hud.banner.ready)
			s.hud.score = 60
			s.waiting({}, { here })
			T.eq(s.hud.banner.ready, true)
			T.eq(s.hud.banner.hint, "Comfort 0 of 2")
			local cosy = player(DUO)
			table.insert(cosy.items, {
				id = "i50",
				defId = "rug_round",
				spot = { studio = "garage_booth", x = 5, z = 5, r = 0 },
			})
			s.tell(cosy)
			s.waiting({}, { here })
			T.eq(s.hud.banner.hint, "Signal 60, goal 55")
		end)

		T.it("one key does the whole round: in, start, and the next one (D69)", function()
			local s = screen()
			local function active(id, archetypeId, studioId, state, eager)
				return {
					id = id,
					archetypeId = archetypeId,
					name = "Ana",
					studioId = studioId,
					state = state,
					eager = eager,
					remaining = if state == "playing" then 12 else nil,
				}
			end
			s.tell(player(DUO))
			local ava, duo = waiting(1, "solo_acoustic", "Ava"), waiting(2, "garage_duo", "Leo")
			s.waiting({ ava, duo })
			T.eq(s.hud.banner.title, "Garage Duo", "whoever pays most")
			T.truthy(string.find(s.hud.banner.hint, "^Pays [%d%.K]+ %(Practice%)$"), s.hud.banner.hint)
			T.eq(s.hud.banner.offer, true)
			s.hud.pressStart()
			T.eq(table.concat(s.sent[1], " "), "RequestAccept 2 garage_booth")
			T.eq(s.hud.banner.title, "Ava, Solo Acoustic", "not the same one twice")
			s.hud.pressStart()
			T.eq(table.concat(s.sent[2], " "), "RequestAccept 1 garage_booth")
			T.eq(s.hud.banner, nil)
			-- Refused: they can be asked in again.
			s.answer("accept", false, "BUSY")
			T.eq(s.hud.banner.offer, true)
			-- Both are on their way, and the cables are fine in both studios.
			s.hud.score, s.hud.signals = 60, { garage_booth = { 60, 55 }, practice_room = { 60, 50 } }
			local a, b =
				active(1, "solo_acoustic", "garage_booth", "waiting"),
				active(2, "garage_duo", "practice_room", "waiting")
			s.waiting({}, { a, b })
			T.eq(s.hud.banner.title, "Ana is walking in")
			T.eq(s.hud.banner.ready, true)
			s.hud.pressStart()
			T.eq(table.concat(s.sent[3], " "), "RequestStartSession garage_booth")
			s.waiting({}, { active(1, "solo_acoustic", "garage_booth", "waiting", true), b })
			T.eq(s.hud.banner.title, "Garage Duo is walking in")
			T.eq(s.hud.banner.hint, "In the Practice Room")
			s.hud.pressStart()
			T.eq(table.concat(s.sent[4], " "), "RequestStartSession practice_room", "from here")
			-- Somebody elsewhere without cables: the way there.
			s.hud.signals.practice_room = { 10, 50 }
			s.waiting({}, {
				active(1, "solo_acoustic", "garage_booth", "playing"),
				active(2, "garage_duo", "practice_room", "seated"),
			})
			T.eq(s.hud.banner.title, "Garage Duo needs cables")
			T.eq(s.hud.banner.away, true)
			local before = #s.sent
			s.hud.pressStart()
			T.eq(s.went[#s.went], "practice_room")
			T.eq(#s.sent, before)
			-- Nothing to do: how far the song is.
			s.waiting({}, { active(1, "solo_acoustic", "garage_booth", "playing") })
			T.eq(s.hud.banner.title, "Ana is playing")
			T.truthy(s.hud.banner.progress)
			s.hud.pressStart()
			T.eq(#s.sent, before)
		end)

		T.it("in the Music Store nobody is in one of their studios: the key goes there", function()
			local s = screen()
			s.tell(player(DUO))
			local here = {
				id = 1,
				archetypeId = "solo_acoustic",
				name = "Ana",
				studioId = "garage_booth",
				state = "seated",
			}
			s.waiting({}, { here })
			T.eq(s.hud.banner.title, "Ana is here")
			s.hud.inStore = true
			s.waiting({}, { here })
			T.eq(s.hud.banner.title, "Ana needs cables")
			T.eq(s.hud.banner.away, true)
			s.hud.pressStart()
			T.eq(s.went[#s.went], "garage_booth")
			here.state, here.remaining = "playing", 9
			s.waiting({}, { here })
			T.eq(s.hud.banner.title, "Ana is playing", "still shown there")
			-- In the opening it is the tutorial that says how to get home.
			s.hud.teaching = true
			here.state, here.remaining = "seated", nil
			s.waiting({}, { here })
			T.eq(s.hud.banner.title, "Ana is here")
		end)

		T.it("a client nobody can serve yet: the pay is that of the studio the list names", function()
			local s, state = screen(), player(DUO)
			s.tell(state)
			local function pay(regular)
				local there = Style.apply(Bands.directory.string_duo, nil, "practice_room")
				return Money.short(Quote.cash(there, economy, state.city, {}, {}, 0, regular))
			end
			local client = waiting(1, "string_duo", "Celeste")
			s.waiting({ client })
			s.hud.openClients()
			T.contains(texts(s.gui), pay(0))
			T.notContains(texts(s.gui), "Regular")
			client.regular = 1
			s.waiting({ client })
			s.hud.openClients()
			T.contains(texts(s.gui), pay(1))
			T.contains(texts(s.gui), "Regular")
			T.truthy(pay(1) ~= pay(0))
		end)

		T.it("the opening goes through the list, without the quick key", function()
			local s = screen()
			s.hud.teaching = true
			s.tell(player(DUO))
			s.waiting({ waiting(1, "solo_acoustic", "Ava") })
			T.eq(s.hud.banner, nil)
			s.hud.teaching = false
			s.waiting({ waiting(1, "solo_acoustic", "Ava") })
			T.eq(s.hud.banner.offer, true)
		end)

		T.it("the key of a studio without gear says so", function()
			local s = screen()
			s.tell(player({}))
			T.eq(s.hud.studios[1].status, "free")
			T.eq(s.hud.studios[2].status, "empty")
			s.tell(player(DUO))
			T.eq(s.hud.studios[2].status, "free")
			-- Gear for a client who does not come yet is gear all the same.
			s.tell(player(DUO, nil, { reputation = 0 }))
			T.eq(s.hud.studios[2].status, "free")
		end)
	end)
end
