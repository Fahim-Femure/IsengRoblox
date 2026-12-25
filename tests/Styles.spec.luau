-- What studios are known for (M2 K6, D43), and gear that stands in for other gear.
local Actions = require("../src/shared/game/Actions")
local Assign = require("../src/shared/clients/Assign")
local AutoPatch = require("../src/shared/signal/AutoPatch")
local Catalog = require("../src/shared/signal/Catalog")
local Fit = require("../src/shared/clients/Fit")
local Graph = require("../src/shared/signal/Graph")
local Hints = require("../src/shared/signal/Hints")
local Queue = require("../src/shared/clients/Queue")
local Satisfaction = require("../src/shared/clients/Satisfaction")
local Schema = require("../src/shared/save/Schema")
local Score = require("../src/shared/signal/Score")
local Stage = require("../src/shared/clients/Stage")
local Starter = require("./lib/Starter")
local Style = require("../src/shared/clients/Style")
local Wiring = require("../src/shared/signal/Wiring")
local archetypes = require("../src/shared/config/archetypes")
local economy = require("../src/shared/config/economy")
local studios = require("../src/shared/config/studios")
local styles = require("../src/shared/config/styles")

local ctx = Actions.context()
local byId = {}
for _, a in archetypes do
	byId[a.id] = a
end

local DUO = { "synth", "controller", "mic_dynamic", "mixer_4ch", "speaker_small", "power_strip_4" }
local JAZZ = { "piano", "mic_condenser", "drum_kit", "bass", "mixer_8ch", "speaker_small", "power_strip_4" }

local function port(deviceId, portId)
	return { deviceId = deviceId, portId = portId }
end

local function graphOf(defIds)
	local graph = Graph.new(Catalog.default())
	for i, defId in defIds do
		assert(Graph.addDevice(graph, "d" .. i, defId), defId)
	end
	return graph
end

local function plug(graph, from, to, cableId)
	assert(Wiring.connect(graph, from, to, cableId).ok, "refused: " .. from.portId .. " to " .. to.portId)
end

local function owner()
	local data = Starter.furnished(ctx)
	data.cash, data.reputation, data.city.sessions = 1e6, 1000, 1
	assert(Starter.build(data, ctx, "practice_room"), "practice")
	assert(Starter.build(data, ctx, "band_room"), "band")
	return data
end

return function(T)
	T.describe("Styles config", function()
		T.it("every client likes exactly one style, and every style is worth something", function()
			local liked = {}
			for _, style in styles.list do
				T.truthy(style.pay > 1, style.id)
				T.eq(#style.text, 2, style.id .. " has two lines")
				T.truthy(#style.likes > 0, style.id)
				local extra = style.targetSignal or style.environmentTarget
				T.truthy(
					extra or style.sessionSeconds or style.overshoot,
					style.id .. " changes one more thing"
				)
				for _, id in style.likes do
					T.truthy(byId[id], style.id .. " likes unknown " .. id)
					T.falsy(liked[id], id .. " likes two styles")
					liked[id] = true
				end
			end
			for id in byId do
				T.truthy(liked[id], id .. " likes no style")
			end
		end)
	end)

	T.describe("Style.apply", function()
		T.it("changes only clients who like it, and never the original", function()
			local before = byId.punk_trio.basePay
			T.eq(Style.apply(byId.punk_trio, nil), byId.punk_trio)
			T.eq(Style.apply(byId.punk_trio, "podcast"), byId.punk_trio)
			T.eq(Style.apply(byId.punk_trio, "no such style"), byId.punk_trio)
			local there = Style.apply(byId.punk_trio, "rock")
			T.eq(there.basePay, math.floor(before * 1.3 + 0.5))
			T.eq(there.targetSignal, byId.punk_trio.targetSignal - 8)
			T.eq(there.id, "punk_trio", "still the same kind of client for quests")
			T.eq(byId.punk_trio.basePay, before)
			T.eq(Style.apply(byId.punk_trio, "rock"), there, "made once")
		end)

		T.it("each style brings its own change", function()
			T.eq(
				Style.apply(byId.podcast_duo, "podcast").sessionSeconds,
				byId.podcast_duo.sessionSeconds * 0.7
			)
			local solo = Style.apply(byId.solo_acoustic, "acoustic")
			T.eq(solo.environmentTarget, math.max(0, byId.solo_acoustic.environmentTarget - 2))
			local duo = Style.apply(byId.synth_duo, "electronic")
			T.eq(Style.overshoot(duo, duo.targetSignal - 5), 0)
			T.near(Style.overshoot(duo, duo.targetSignal + 3), 0.06)
			T.eq(Style.overshoot(duo, 100), 0.2, "up to a limit")
			T.eq(Style.overshoot(byId.synth_duo, 100), 0, "nowhere else")
		end)
	end)

	T.describe("Pay by studio", function()
		T.it("the big studios pay more, on top of the style", function()
			local pop, pay = byId.pop_group, ctx.studios.pro_studio.pay
			T.eq(Style.apply(pop, nil, "garage_booth"), pop)
			T.eq(Style.apply(pop, nil, "pro_studio_4").basePay, pop.basePay * pay, "in every one of them")
			T.eq(Style.apply(pop, nil, "pro_studio").basePay, math.floor(pop.basePay * pay + 0.5))
			T.eq(
				Style.apply(pop, "electronic", "pro_studio").basePay,
				math.floor(pop.basePay * pay * 1.4 + 0.5)
			)
			T.eq(
				Style.apply(pop, "rock", "pro_studio").targetSignal,
				pop.targetSignal,
				"not a style they like"
			)
			T.eq(Style.apply(pop, nil, "nowhere"), pop)
		end)
	end)

	T.describe("Choosing a style", function()
		T.it("opens with the Band Room, the first one is free, another one costs", function()
			local data = Starter.furnished(ctx)
			data.cash, data.reputation, data.city.sessions = 1e6, 1000, 1
			local function set(studioId, styleId, busy)
				local before = data.cash
				local cost, err = Actions.setStyle(data, ctx, studioId, styleId, busy == true)
				T.eq(data.cash, before - (cost or 0), "pays what it says")
				return cost or err
			end
			T.eq(set("garage_booth", "acoustic"), "NEEDS_BAND_ROOM")
			T.eq(set("band_room", "rock"), "STUDIO_LOCKED")
			assert(Starter.build(data, ctx, "practice_room"), "practice")
			T.eq(set("garage_booth", "acoustic"), "NEEDS_BAND_ROOM")
			assert(Starter.build(data, ctx, "band_room"), "band")
			T.eq(set("garage_booth", "acoustic"), 0)
			T.eq(set("garage_booth", "acoustic"), "SAME_STYLE")
			T.eq(set("garage_booth", "podcast"), 80 * economy.scale[3], "the least a change costs")
			T.eq(set("band_room", "rock"), 0)
			T.eq(set("band_room", "acoustic", true), "BUSY")
			local share = ctx.studios.band_room.price / 5
			T.eq(set("band_room", "acoustic"), share, "a share of its price")
			T.eq(set("band_room", "disco"), "UNKNOWN_ITEM")
			T.eq(set("nowhere", "rock"), "STUDIO_LOCKED")
			data.cash = share - 1
			T.eq(set("band_room", "rock"), "NOT_ENOUGH_CASH")
			T.eq(Actions.styleOf(data, "band_room"), "acoustic", "a refused change changes nothing")
		end)

		T.it("is saved, and only a style that exists is loaded", function()
			local data = owner()
			assert(Actions.setStyle(data, ctx, "band_room", "rock", false), "set")
			T.eq(Schema.migrate(data).studios.band_room.style, "rock")
			for _, bad in { "disco", 5, {}, true, "" } do
				data.studios.band_room.style = bad
				T.eq(Schema.migrate(data).studios.band_room.style, nil, tostring(bad))
			end
		end)

		T.it("the session is paid by the client as they are in that studio", function()
			local good = { signalScore = byId.synth_duo.targetSignal + 5, items = {} }
			local plain = Actions.settle(owner(), ctx, byId.synth_duo, good, 10)
			local there = Actions.settle(owner(), ctx, Style.apply(byId.synth_duo, "electronic"), good, 10)
			T.near(there.pay / plain.pay, 1.4 * 1.1, 0.02)
		end)
	end)

	T.describe("Where clients go and who comes", function()
		local GEAR = { "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small", "power_strip_4" }
		local function room(id, style, busy)
			return { id = id, defIds = GEAR, busy = busy == true, style = style }
		end

		T.it("the studio where they pay most goes first, then the one on screen", function()
			local rooms = { room("a"), room("b", "acoustic"), room("c") }
			T.eq(Assign.choose(rooms, byId.solo_acoustic, "c"), "b")
			T.eq(Assign.choose({ room("a"), room("b", "rock") }, byId.solo_acoustic, "b"), "b")
			local full = { room("a"), room("b", "acoustic", true), room("c") }
			T.eq(Assign.choose(full, byId.solo_acoustic, "c"), "c", "not one that is taken")
		end)

		T.it("clients who like a studio come more often", function()
			local config = { maxSize = 1, firstArrivalSeconds = 0, arrivalSeconds = 1, patienceSeconds = 0.5 }
			local function share(drawn)
				local q, n = Queue.new(config, 0, 11), 0
				for now = 1, 4000 do
					for _, w in Queue.tick(q, now, 0, archetypes, { drawn = drawn, draw = 2 }).arrived do
						n += if w.archetypeId == "solo_acoustic" then 1 else 0
					end
					Queue.tick(q, now, 5, { byId.podcast_duo }, {})
				end
				return n
			end
			T.truthy(share({ solo_acoustic = true }) > 0)
			local q, solo, all = Queue.new(config, 0, 5), 0, 0
			local pool = { byId.solo_acoustic, byId.podcast_duo }
			for now = 1, 6000 do
				local r = Queue.tick(q, now, 100, pool, { drawn = { podcast_duo = true }, draw = 2 })
				for _, w in r.arrived do
					all += 1
					solo += if w.archetypeId == "solo_acoustic" then 1 else 0
				end
			end
			T.near(solo / all, 1 / 3, 0.03, "two podcasts for one solo")
		end)

		T.it("drawn: only by studios the player owns", function()
			local data = owner()
			data.city.id = "nowhere" -- the city draws clients too (tests/City)
			T.eq(next(Actions.drawn(data, archetypes)), nil)
			assert(Actions.setStyle(data, ctx, "garage_booth", "podcast", false), "set")
			local set = Actions.drawn(data, archetypes)
			T.truthy(set.podcast_duo)
			T.falsy(set.solo_acoustic)
		end)
	end)

	T.describe("Better gear stands in", function()
		T.it("any mic does for a dynamic one, but not the other way round", function()
			local solo = byId.solo_acoustic.items
			T.truthy(Satisfaction.canServe({ "mic_condenser", "guitar_acoustic" }, solo))
			T.truthy(Satisfaction.canServe({ "mic_broadcast", "guitar_acoustic" }, solo))
			T.falsy(Satisfaction.canServe({ "mic_dynamic" }, { { defId = "mic_condenser", weight = 1 } }))
			T.truthy(Satisfaction.canServe({ "mic_broadcast", "mic_dynamic" }, byId.podcast_duo.items))
			T.falsy(Satisfaction.canServe({ "mic_broadcast" }, byId.podcast_duo.items), "once each")
		end)

		T.it("whoever asks for exactly that one gets it", function()
			local both = { { defId = "mic_dynamic", weight = 1 }, { defId = "mic_condenser", weight = 1 } }
			for _, defIds in { { "mic_condenser", "mic_dynamic" }, { "mic_dynamic", "mic_condenser" } } do
				T.truthy(Satisfaction.canServe(defIds, both))
				local graph = graphOf(defIds)
				local e = Score.evaluate(graph, { id = "x", displayName = "x", items = both })
				T.eq(graph.devices[e.items[1].deviceId].defId, "mic_dynamic")
				T.eq(graph.devices[e.items[2].deviceId].defId, "mic_condenser")
			end
		end)

		T.it("a client plays the mic that is plugged in, else the best one", function()
			local graph =
				graphOf({ "mic_dynamic", "mic_condenser", "mixer_4ch", "speaker_small", "power_strip_4" })
			local need = { id = "x", displayName = "x", items = { { defId = "mic_dynamic", weight = 1 } } }
			T.eq(Hints.next(graph, need, economy.starterCables).from.deviceId, "d2", "the condenser")
			plug(graph, port("d1", "out"), port("d3", "in1"), "xlr_basic")
			T.eq(Score.evaluate(graph, need).items[1].deviceId, "d1", "the one with a cable")
			AutoPatch.finish(graph, need, economy.starterCables)
			local dynamic = Score.evaluate(graph, need).signalScore
			plug(graph, port("d2", "out"), port("d3", "in2"), "xlr_basic")
			T.truthy(Score.evaluate(graph, need).signalScore > dynamic, "the better one once it plays")
		end)

		T.it("a singer stands at whatever mic there is", function()
			local mic = { defId = "mic_condenser", spot = { x = 8, z = 12, r = 0 } }
			local spot = Stage.spots(studios[2], { mic }, { "mic_dynamic" })[1]
			T.near(spot.x, 8)
			T.truthy(spot.z > 12.5 and spot.z < 16)
		end)
	end)

	T.describe("Synth Duo and Jazz Quartet", function()
		T.it("play in the Practice Room and the Band Room", function()
			T.eq(Fit.check(DUO, byId.synth_duo), "OK")
			T.eq(Fit.check(JAZZ, byId.jazz_quartet), "OK")
			local dynamic = table.clone(JAZZ)
			dynamic[2] = "mic_dynamic"
			T.eq(Fit.check(dynamic, byId.jazz_quartet), "GEAR", "jazz asks for a condenser")
		end)

		T.it("the Band Room holds the gear of every band at once", function()
			local all = table.clone(JAZZ)
			for _, defId in
				{ "mic_dynamic", "keyboard", "guitar_basic", "guitar_basic", "amp_basic", "amp_basic" }
			do
				table.insert(all, defId)
			end
			all[table.find(all, "power_strip_4")] = "power_strip_6"
			for _, id in { "jazz_quartet", "punk_trio", "cover_band", "metal_four" } do
				T.eq(Fit.check(all, byId[id]), "OK", id)
			end
		end)

		T.it("come close to their goal with premium cables", function()
			local cables = table.clone(economy.starterCables)
			table.insert(cables, "xlr_premium")
			table.insert(cables, "ts_premium")
			for id, defIds in { synth_duo = DUO, jazz_quartet = JAZZ } do
				local graph = graphOf(defIds)
				T.eq(AutoPatch.finish(graph, byId[id], cables).kind, "DONE", id)
				local share = Score.evaluate(graph, byId[id]).signalScore / byId[id].targetSignal
				T.truthy(share > 1 and share < 1.2, string.format("%s: %.2f of its goal", id, share))
			end
		end)
	end)
end
