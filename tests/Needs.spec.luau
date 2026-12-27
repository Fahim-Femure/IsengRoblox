-- What an empty studio still needs (audit B3, C13). Bought and placed as it says, the client it names can really play.
local Actions = require("../src/shared/game/Actions")
local Fit = require("../src/shared/clients/Fit")
local Needs = require("../src/shared/studio/Needs")
local Starter = require("./lib/Starter")
local archetypes = require("../src/shared/config/archetypes")
local shop = require("../src/shared/config/shop")
local studios = require("../src/shared/config/studios")

local byId = {}
for _, archetype in archetypes do
	byId[archetype.id] = archetype
end

-- What the server tells a player who has these studios: `rooms`: gear by studio, `loose`: gear in the inventory.
local function state(rooms, loose, reputation)
	local s = { studios = {}, items = {}, reputation = reputation or 5000 }
	local n = 0
	local function add(defId, studioId)
		n += 1
		table.insert(s.items, {
			id = "i" .. n,
			defId = defId,
			spot = if studioId then { studio = studioId, x = 1, z = 1, r = 0 } else nil,
		})
	end
	for _, room in rooms do
		table.insert(s.studios, room[1])
		for _, defId in room[2] do
			add(defId, room[1])
		end
	end
	for _, defId in loose or {} do
		add(defId, nil)
	end
	return s
end

local SOLO = { "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small", "power_strip_4" }

return function(T)
	T.describe("Needs", function()
		T.it("the first big steps ask for the cheapest gear that does it", function()
			local prices = {}
			for _, entry in shop do
				prices[entry.refId] = entry.baseCost
			end
			local function sum(id)
				local total = 0
				for _, defId in Needs.recipe(byId[id]) do
					total += prices[defId]
				end
				return total
			end
			T.eq(
				table.concat(Needs.recipe(byId.solo_acoustic), " "),
				table.concat(
					{ "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small", "power_strip_4" },
					" "
				)
			)
			T.truthy(sum("garage_duo") < 500, "less than another room")
			T.truthy(sum("punk_trio") < 16000, "less than the Band Room itself")
		end)

		T.it("every client has a list, all of it is for sale, and nothing on it can be left out", function()
			for _, archetype in archetypes do
				local recipe = Needs.recipe(archetype)
				T.truthy(recipe, archetype.id)
				T.eq(Fit.check(recipe, archetype), "OK", archetype.id)
				for i, defId in recipe do
					local sold = false
					for _, entry in shop do
						sold = sold or entry.refId == defId
					end
					T.truthy(sold, defId .. " is sold")
					local without = table.clone(recipe)
					table.remove(without, i)
					T.truthy(Fit.check(without, archetype) ~= "OK", archetype.id .. " needs " .. defId)
				end
			end
		end)

		T.it("a new Practice Room comes next, before the Band Room, piece by piece", function()
			local rooms = { { "garage_booth", SOLO }, { "practice_room", {} } }
			local goal = Needs.goal(state(rooms))
			T.eq(goal.studioId, "practice_room")
			T.eq(goal.name, "Practice Room")
			T.eq(goal.client, "Garage Duo")
			T.eq(goal.pay, 5)
			T.eq(goal.done, 0)
			T.eq(goal.total, 5)
			T.eq(#goal.missing, 5)
			T.eq(#goal.buy, 5)
			-- Two of them stand there, two lie in the inventory.
			rooms[2][2] = { "mic_dynamic", "guitar_basic" }
			goal = Needs.goal(state(rooms, { "mixer_2ch", "speaker_small" }))
			T.eq(goal.done, 2)
			T.eq(#goal.missing, 3)
			T.eq(table.concat(goal.buy, " "), "power_strip_4")
			-- Everything there: nothing to say any more.
			rooms[2][2] = { "mic_dynamic", "guitar_basic", "mixer_2ch", "speaker_small", "power_strip_4" }
			T.eq(Needs.goal(state(rooms)), nil)
			-- Also while no such client comes yet.
			T.eq(Needs.goal(state(rooms, nil, 9)), nil)
		end)

		T.it("something better counts for what it replaces", function()
			local duo = byId.garage_duo
			local missing = Needs.missing({ "mic_broadcast", "guitar_basic", "amp_basic", "mixer_16ch" }, duo)
			T.eq(table.concat(missing, " "), "speaker_small power_strip_4")
			T.eq(#Needs.missing(Needs.recipe(duo), duo), 0)
		end)

		T.it("nobody is sent back to fill a small room when a better one runs", function()
			local practice = Needs.recipe(byId.garage_duo)
			T.eq(Needs.goal(state({ { "garage_booth", {} }, { "practice_room", practice } })), nil)
			local second = Needs.goal(state({ { "practice_room", practice }, { "practice_room_2", {} } }))
			T.eq(second.studioId, "practice_room_2")
			local band =
				Needs.goal(state({ { "garage_booth", {} }, { "band_room", {} }, { "practice_room", {} } }))
			T.eq(band.studioId, "band_room", "the best one first")
			T.eq(Needs.goal(state({})), nil)
		end)

		T.it("from the inventory it takes what the room lacks and leaves the rest", function()
			local duo = byId.garage_duo
			local function chosen(placed, loose)
				local list = {}
				for _, i in Needs.choose(placed, loose, duo) do
					table.insert(list, loose[i])
				end
				table.sort(list)
				return table.concat(list, " ")
			end
			-- Another mixer than the one on the list does it too. This one takes the guitar without an amp.
			local loose = { "keyboard", "amp_basic", "mixer_16ch", "mic_dynamic", "speaker_small" }
			for _, defId in { "mic_dynamic", "power_strip_4", "guitar_basic" } do
				table.insert(loose, defId)
			end
			local all = "guitar_basic mic_dynamic mixer_16ch power_strip_4 speaker_small"
			T.eq(chosen({}, loose), all)
			T.eq(chosen({ "mic_dynamic", "speaker_small" }, loose), "guitar_basic mixer_16ch power_strip_4")
			T.eq(chosen(Needs.recipe(duo), loose), "", "a full room takes nothing")
			-- Not enough for a client yet: only what is on the list.
			T.eq(chosen({}, { "keyboard", "speaker_small", "speaker_small" }), "speaker_small")
			local goal =
				Needs.goal(state({ { "practice_room", {} } }, { "keyboard", "mixer_2ch", "mic_dynamic" }))
			T.eq(table.concat(goal.loose, " "), "mixer_2ch mic_dynamic")
			T.eq(table.concat(goal.buy, " "), "guitar_basic speaker_small power_strip_4")
		end)

		T.it("what it says to buy is enough, in every kind of studio", function()
			local ctx = Actions.context()
			for _, def in studios do
				local data = Starter.furnished(ctx)
				if def.id ~= "garage_booth" then
					Starter.open(data, def.id)
				else
					data.inventory.items = {}
				end
				data.cash, data.reputation = 1e15, 1e6
				local function told()
					local items, ids = {}, {}
					for id, item in data.inventory.items do
						table.insert(items, { id = id, defId = item.defId, spot = item.spot })
					end
					for id in data.studios do
						table.insert(ids, id)
					end
					return { studios = ids, items = items, reputation = data.reputation }
				end
				local goal = Needs.goal(told())
				T.eq(goal.studioId, def.id)
				for _, defId in goal.buy do
					T.truthy(Actions.buy(data, ctx, "buy_" .. defId), defId)
				end
				T.eq(#Needs.goal(told()).buy, 0, "all bought")
				-- Something for another room stays where it is.
				local other = assert(Actions.buy(data, ctx, "buy_rug_round")).itemId
				local result = assert(Actions.fill(data, ctx, def.id))
				T.eq(result.left, 0)
				T.eq(data.inventory.items[other].spot, nil)
				T.eq(Needs.goal(told()), nil, def.id .. " is ready")
				T.eq(select(2, Actions.fill(data, ctx, def.id)), "NOTHING_LOOSE")
				T.eq(Fit.check(Actions.placedDefs(data, def.id), byId[def.guide]), "OK", def.id)
			end
		end)

		T.it("fills no room that is not there", function()
			local ctx = Actions.context()
			local data = Starter.furnished(ctx)
			T.eq(select(2, Actions.fill(data, ctx, "band_room")), "STUDIO_LOCKED")
			T.eq(select(2, Actions.fill(data, ctx, "nowhere")), "STUDIO_LOCKED")
		end)

		T.it("says it in words", function()
			T.eq(Needs.words({ "mic_dynamic" }, { "mic_dynamic" }), "1 more Dynamic Mic")
			T.eq(Needs.words({ "mic_dynamic", "mic_dynamic" }, { "mic_dynamic" }), "2 more Dynamic Mics")
			T.eq(Needs.words({ "drum_kit" }, {}), "Drum Kit")
			T.eq(Needs.words({ "drum_kit", "bass" }, {}), "Drum Kit and Bass Guitar")
			T.eq(
				Needs.words(
					{ "guitar_basic", "guitar_basic", "drum_kit", "bass", "amp_basic", "mixer_8ch" },
					{}
				),
				"2 Electric Guitars, Drum Kit, Bass Guitar and 2 more"
			)
			T.eq(Needs.words({}, {}), "")
		end)
	end)
end
