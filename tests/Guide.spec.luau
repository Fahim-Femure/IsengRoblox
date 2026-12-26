-- What the tutorial points at (D52): one thing at a time, and always something that is there to be touched.
local Guide = require("../src/shared/tutorial/Guide")
local Words = require("../src/shared/tutorial/Words")
local economy = require("../src/shared/config/economy")
local steps = require("../src/shared/config/tutorial")
local store = require("../src/shared/config/store")

-- A player who stands on their plot and has nothing open.
local function facts(change)
	local f = {
		inStore = false,
		travel = false,
		closeUp = false,
		holding = nil,
		placing = false,
		canBuild = true,
		panel = "none",
		section = nil,
		covered = false,
		card = nil,
		needed = { { id = "mic", defId = "mic_dynamic", name = "Dynamic Mic", section = "mics" } },
		waiting = false,
		client = "none",
		hint = nil,
	}
	for key, value in change or {} do
		f[key] = value
	end
	return f
end

local function step(id, extra)
	local s = { id = id }
	for key, value in extra or {} do
		s[key] = value
	end
	return s
end

local MIC, MIXER, STRIP =
	{ deviceId = "i1", portId = "out" },
	{ deviceId = "i2", portId = "in1" },
	{ deviceId = "i3", portId = "s1" }
local CONNECT =
	{ kind = "CONNECT", from = MIC, to = MIXER, fromName = "Dynamic Mic", toName = "2-Channel Mixer" }

local function ui(T, id, change, name, extra)
	local g = Guide.next(step(id, extra), facts(change))
	T.truthy(g.target, id .. " points at something")
	T.eq(g.target.kind, "ui", id)
	T.eq(g.target.name, name, id)
	return g
end

return function(T)
	T.describe("What the tutorial points at", function()
		T.it("a plot: Build here, or the next plot when this one is taken", function()
			ui(T, "claim_plot", {}, "Build")
			ui(T, "claim_plot", { canBuild = false }, "Next")
		end)

		T.it("with a mouse nothing points at Place: a click puts it down", function()
			local studio = Guide.next(step("build_studio"), facts({ building = true, mouse = true }))
			T.eq(studio.target.kind, "ghost")
			local gear = Guide.next(step("place_gear"), facts({ placing = true, mouse = true }))
			T.eq(gear.target, nil)
			for _, g in { studio, gear } do
				T.truthy(string.find(g.text, "a click", 1, true), g.text)
			end
		end)

		T.it("with a mouse the words are for a mouse", function()
			local g = Guide.next(step("claim_plot"), facts({ mouse = true }))
			T.truthy(string.find(g.text, "click Build here", 1, true), g.text)
			T.falsy(string.find(string.lower(g.text), "%f[%a]tap%f[%A]"), g.text)
			T.eq(
				Words.forMouse("Tap Clients. Then tap it twice to untap, tape and Tapestry stay."),
				"Click Clients. Then click it twice to untap, tape and Tapestry stay."
			)
		end)

		T.it("shopping: the store key, the way to the item, its Buy key, then on to the next", function()
			local out = ui(T, "buy_gear", {}, "Travel", { done = 0, of = 5 })
			T.truthy(string.find(out.text, "(0/5)", 1, true))
			local walk = Guide.next(step("buy_gear", { done = 1, of = 5 }), facts({ inStore = true }))
			T.eq(walk.target.kind, "item")
			T.eq(walk.target.id, "mic")
			T.truthy(string.find(walk.text, "Dynamic Mic", 1, true))
			T.truthy(string.find(walk.text, "(1/5)", 1, true))
			ui(T, "buy_gear", { inStore = true, card = "mic" }, "Buy")
			local other = Guide.next(step("buy_gear"), facts({ inStore = true, card = "guitar_basic" }))
			T.eq(other.target.kind, "item", "the card of something else does not count")
			local open = ui(T, "buy_gear", { inStore = true, section = "mics" }, "SectionBuy")
			T.eq(open.target.of, "mic")
			local wrong = ui(T, "buy_gear", { inStore = true, section = "guitars" }, "SectionTab")
			T.eq(wrong.target.of, "mics")
		end)

		T.it("the Teleport list is open: the place to go to, or how to close it", function()
			ui(T, "buy_gear", { travel = true }, "GoStore")
			ui(T, "place_gear", { travel = true, inStore = true }, "GoHome")
			ui(T, "wire_up", { travel = true, inStore = true, hint = CONNECT }, "GoHome")
			ui(T, "build_studio", { travel = true, inStore = true }, "GoHome")
			ui(T, "buy_gear", { travel = true, inStore = true }, "TravelClose")
			ui(T, "wire_up", { travel = true, hint = CONNECT }, "TravelClose")
			ui(T, "accept_client", { travel = true, waiting = true }, "TravelClose")
		end)

		T.it("whatever the player looks at counts, if it is needed too", function()
			local two = {
				{ id = "mic", defId = "mic_dynamic", name = "Dynamic Mic", section = "mics" },
				{ id = "box", defId = "speaker_small", name = "Small Speaker", section = "speakers" },
			}
			local g = ui(T, "buy_gear", { inStore = true, needed = two, section = "speakers" }, "SectionBuy")
			T.eq(g.target.of, "box", "not the nearest, but it is on the screen")
			g = ui(T, "buy_gear", { inStore = true, needed = two, card = "box" }, "Buy")
			T.truthy(string.find(g.text, "Small Speaker", 1, true))
			g = ui(T, "buy_gear", { inStore = true, needed = two, section = "decor" }, "SectionTab")
			T.eq(g.target.of, "mics")
		end)

		T.it("a section that covers the keys of a phone is closed first", function()
			local open = { inStore = true, needed = {}, section = "mics", covered = true }
			ui(T, "place_gear", open, "SectionClose")
			ui(
				T,
				"accept_client",
				{ inStore = true, waiting = true, section = "mics", covered = true },
				"SectionClose"
			)
			open.covered = false
			ui(T, "place_gear", open, "Travel")
			ui(T, "buy_gear", { inStore = true, section = "mics", covered = true }, "SectionBuy")
		end)

		T.it("no count of placed gear while it is still in the store", function()
			local g = Guide.next(step("place_gear", { done = 0, of = 5 }), facts({ inStore = true }))
			T.falsy(string.find(g.text, "/5", 1, true))
		end)

		T.it("each piece of the first gear says what it is for", function()
			for _, defId in economy.firstGear do
				local item = { id = defId, defId = defId, name = "Thing", section = "x" }
				local g = Guide.next(step("buy_gear"), facts({ inStore = true, needed = { item } }))
				T.truthy(#g.text > #"Follow the marker to the Thing." + 8, defId .. ": " .. g.text)
			end
		end)

		T.it("placing: back from the store, Set up, or the piece in hand", function()
			ui(T, "place_gear", { inStore = true }, "Travel")
			ui(T, "place_gear", {}, "SetUp")
			ui(T, "place_gear", { panel = "gear" }, "PlaceAll")
			ui(T, "place_gear", { placing = true }, "Place")
			ui(T, "build_studio", { building = true }, "Place")
		end)

		T.it("the first client: nothing while they walk, the list, Accept", function()
			local g = Guide.next(step("accept_client"), facts())
			T.eq(g.target, nil)
			ui(T, "accept_client", { waiting = true }, "Clients")
			ui(T, "accept_client", { waiting = true, panel = "clients" }, "PanelAccept")
			T.eq(Guide.next(step("accept_client"), facts({ panel = "clients" })).target, nil)
		end)

		T.it("wiring: the view, then one cable after the other, from port to port", function()
			ui(T, "wire_up", { hint = CONNECT }, "View")
			ui(T, "wire_up", { inStore = true, hint = CONNECT }, "Travel")
			local g = Guide.next(step("wire_up"), facts({ closeUp = true, hint = CONNECT }))
			T.eq(g.target.kind, "cable")
			T.eq(g.target.from, MIC)
			T.eq(g.target.to, MIXER)
			T.truthy(string.find(g.text, "Dynamic Mic", 1, true))
			T.truthy(string.find(g.text, "2-Channel Mixer", 1, true))
			local power = {
				kind = "POWER",
				from = STRIP,
				to = MIXER,
				fromName = "Power Strip",
				toName = "2-Channel Mixer",
			}
			g = Guide.next(step("wire_up"), facts({ closeUp = true, hint = power }))
			T.eq(g.target.kind, "cable")
			T.truthy(string.find(g.text, "power", 1, true))
		end)

		T.it("with the cable in hand: the other end, whichever end was picked up", function()
			for _, pair in { { MIC, MIXER }, { MIXER, MIC } } do
				local g =
					Guide.next(step("wire_up"), facts({ closeUp = true, hint = CONNECT, holding = pair[1] }))
				T.eq(g.target.kind, "port")
				T.eq(g.target.at, pair[2])
			end
			local g = Guide.next(step("wire_up"), facts({ closeUp = true, hint = CONNECT, holding = STRIP }))
			T.eq(g.target, nil, "some other cable: the green ports show where it fits")
			T.truthy(string.find(g.text, "green", 1, true))
		end)

		T.it("gear that was taken away again is asked for", function()
			for _, hint in
				{ { kind = "MISSING_DEVICE" }, { kind = "NO_POWER_SOCKET" }, { kind = "NO_TARGET" } }
			do
				ui(T, "wire_up", { closeUp = true, hint = hint }, "Gear")
			end
		end)

		T.it("the first session: wait for them, Start session, listen", function()
			T.eq(Guide.next(step("first_session"), facts({ client = "coming" })).target, nil)
			ui(T, "first_session", { client = "here" }, "Start")
			local g = Guide.next(step("first_session"), facts({ client = "playing" }))
			T.eq(g.target, nil)
			T.truthy(string.find(g.text, "paid", 1, true))
		end)

		T.it("a list that is in the way: how to close it", function()
			ui(T, "buy_gear", { panel = "other" }, "PanelClose")
			ui(T, "wire_up", { panel = "clients", hint = CONNECT }, "PanelClose")
			-- The shelf of the inventory: what is missing lies on it, and the sockets can be reached beside it.
			local shelf = { panel = "gear", closeUp = true, hint = { kind = "ADD_DEVICE" } }
			ui(T, "wire_up", shelf, "PlaceAll")
			shelf.hint = CONNECT
			T.eq(Guide.next(step("wire_up"), facts(shelf)).target.kind, "cable")
			ui(T, "accept_client", { panel = "gear", waiting = true }, "PanelClose")
			ui(T, "first_session", { panel = "gear", client = "here" }, "PanelClose")
			ui(T, "accept_client", { panel = "gear", waiting = true }, "PanelClose")
			T.eq(
				Guide.next(step("first_session"), facts({ panel = "other", client = "playing" })).target,
				nil
			)
		end)

		T.it("every step, in every state, has words that fit the box", function()
			for _, s in steps do
				for _, inStore in { true, false } do
					for _, panel in { "none", "gear", "clients", "other" } do
						for _, closeUp in { true, false } do
							for _, client in { "none", "coming", "here", "playing" } do
								local f = facts({
									inStore = inStore,
									panel = panel,
									closeUp = closeUp,
									client = client,
									waiting = client == "none",
									hint = CONNECT,
								})
								local g = Guide.next(step(s.id, { done = 2, of = 5 }), f)
								T.truthy(#g.text >= 15 and #g.text <= 110, s.id .. ": " .. g.text)
							end
						end
					end
				end
			end
			T.truthy(
				#Guide.next(step("buy_gear"), facts({ needed = {}, inStore = true })).text > 0,
				"nothing left"
			)
			T.truthy(
				#Guide.next(step("something_new"), facts()).text > 0,
				"a step this version does not know"
			)
		end)

		T.it("the store has every piece of the first gear, in a section", function()
			local found = 0
			for _, section in store.sections do
				for _, item in section.items do
					found += if table.find(economy.firstGear, item.ref) then 1 else 0
				end
			end
			T.eq(found, #economy.firstGear)
		end)
	end)
end
