-- Bands in the Band Room (D42): the gear is enough, every cable finds its input, and everyone has a place.
local Actions = require("../src/shared/game/Actions")
local AutoPatch = require("../src/shared/signal/AutoPatch")
local Catalog = require("../src/shared/signal/Catalog")
local Fit = require("../src/shared/clients/Fit")
local Graph = require("../src/shared/signal/Graph")
local Hints = require("../src/shared/signal/Hints")
local Layout = require("../src/shared/studio/Layout")
local Queue = require("../src/shared/clients/Queue")
local Score = require("../src/shared/signal/Score")
local Stage = require("../src/shared/clients/Stage")
local Starter = require("./lib/Starter")
local Wiring = require("../src/shared/signal/Wiring")
local archetypes = require("../src/shared/config/archetypes")
local economy = require("../src/shared/config/economy")
local npcs = require("../src/shared/config/npcs")
local studios = require("../src/shared/config/studios")

local byId, room = {}, nil
for _, a in archetypes do
	byId[a.id] = a
end
for _, s in studios do
	room = if s.id == "band_room" then s else room
end

local HEART = { "drum_kit", "mic_dynamic", "bass", "mixer_8ch", "speaker_small", "power_strip_6" }
local GEAR = {
	punk_trio = { "guitar_basic", "guitar_basic", "amp_basic", "amp_basic" },
	cover_band = { "mic_dynamic", "keyboard", "guitar_basic", "amp_basic" },
	metal_four = { "guitar_basic", "guitar_basic", "amp_basic", "amp_basic" },
}
-- The gear of all of them together: what a player ends up with.
local EVERYTHING = { "mic_dynamic", "keyboard", "guitar_basic", "guitar_basic", "amp_basic", "amp_basic" }

local function gear(...): { string }
	local list = {}
	for _, part in { ... } do
		table.move(part, 1, #part, #list + 1, list)
	end
	return list
end

local function graphOf(defIds)
	local graph = Graph.new(Catalog.default())
	for i, defId in defIds do
		assert(Graph.addDevice(graph, "d" .. i, defId))
	end
	return graph
end

local function port(deviceId, portId)
	return { deviceId = deviceId, portId = portId }
end

local function plug(graph, from, to, cableId)
	assert(Wiring.connect(graph, from, to, cableId).ok, "refused: " .. from.portId .. " to " .. to.portId)
end

-- Every order of a few things would be too many; turning the list round and reversing it finds most.
local function orders(list)
	local all = {}
	for shift = 0, #list - 1 do
		local one, back = {}, {}
		for i = 1, #list do
			one[i] = list[(i + shift - 1) % #list + 1]
			back[#list + 1 - i] = one[i]
		end
		table.insert(all, one)
		table.insert(all, back)
	end
	return all
end

-- Puts the gear down one after the other, as a player would: from the middle of the room outwards.
local function placed(defIds)
	local list = {}
	for _, defId in defIds do
		local spot = Layout.nearest(room, defId, { x = room.size[1] / 2, z = room.size[2] / 2, r = 0 }, list)
		assert(spot, "no room for " .. defId)
		table.insert(list, { defId = defId, spot = spot })
	end
	return list
end

return function(T)
	T.describe("Bands", function()
		T.it("play with their gear, whatever order it was bought in", function()
			for id, own in GEAR do
				local band = byId[id]
				for _, defIds in orders(gear(HEART, own)) do
					local graph = graphOf(defIds)
					local steps = {}
					local last = AutoPatch.finish(graph, band, economy.starterCables, steps)
					T.eq(last.kind, "DONE", id .. ": " .. table.concat(defIds, ","))
					T.truthy(#steps <= 14, id .. " takes " .. #steps .. " cables")
				end
			end
		end)

		T.it("all play in a room that has everything", function()
			for id in GEAR do
				for _, defIds in orders(gear(HEART, EVERYTHING)) do
					T.eq(
						AutoPatch.finish(graphOf(defIds), byId[id], economy.starterCables).kind,
						"DONE",
						id .. ": " .. table.concat(defIds, ",")
					)
				end
			end
		end)

		T.it("Fit says what is missing", function()
			local own = GEAR.punk_trio
			T.eq(Fit.check(gear(HEART, own), byId.punk_trio), "OK")
			T.eq(Fit.check(gear(HEART, own), byId.cover_band), "GEAR")
			local small = gear(HEART, own)
			small[table.find(small, "mixer_8ch")] = "mixer_4ch"
			T.eq(Fit.check(small, byId.punk_trio), "INPUT", "two mic inputs are not enough")
			local weak = gear(HEART, own)
			weak[table.find(weak, "power_strip_6")] = "power_strip_4"
			T.eq(Fit.check(weak, byId.punk_trio), "POWER", "two amps overload the small strip")
			local quiet = gear(HEART, { "guitar_basic", "guitar_basic" })
			T.eq(Fit.check(quiet, byId.punk_trio), "INPUT", "guitars need amps")
		end)

		T.it("reach a good score with the cables the player has by then", function()
			local cables = table.clone(economy.starterCables)
			table.insert(cables, "xlr_premium")
			table.insert(cables, "ts_premium")
			for id, own in GEAR do
				local graph = graphOf(gear(HEART, own))
				AutoPatch.finish(graph, byId[id], cables)
				local share = Score.evaluate(graph, byId[id]).signalScore / byId[id].targetSignal
				T.truthy(share > 0.95, string.format("%s: %.2f of its goal", id, share))
				local plain = graphOf(gear(HEART, own))
				AutoPatch.finish(plain, byId[id], economy.starterCables)
				local basic = Score.evaluate(plain, byId[id]).signalScore / byId[id].targetSignal
				T.truthy(basic < share, id .. ": better cables are worth it")
			end
		end)
	end)

	T.describe("Drum kit", function()
		local function kit()
			local graph = graphOf({ "drum_kit", "mixer_8ch", "speaker_small", "power_strip_6" })
			plug(graph, port("d4", "s1"), port("d2", "power"), "power_cord")
			plug(graph, port("d4", "s2"), port("d3", "power"), "power_cord")
			plug(graph, port("d2", "main_out"), port("d3", "in"), "trs_basic")
			return graph
		end

		T.it("is ready when all three mics arrive, and each one counts", function()
			local graph = kit()
			local before = 0
			for i, out in { "kick", "snare", "overhead" } do
				local path = Score.traceDevice(graph, "d1")
				T.falsy(path.complete)
				T.eq(path.live, i - 1)
				T.eq(path.outputs, 3)
				T.eq(path.breakAt.portId, out, "the first open output")
				plug(graph, port("d1", out), port("d2", "in" .. i), "xlr_basic")
				local score = Score.traceDevice(graph, "d1").score
				T.truthy(score > before, "the meter goes up")
				before = score
			end
			local whole = Score.traceDevice(graph, "d1")
			T.truthy(whole.complete)
			T.eq(whole.live, 3)
			T.near(whole.score, Score.traceFrom(graph, port("d1", "kick")).score, 1e-9)
		end)

		T.it("the hints go through its outputs one by one", function()
			local graph = kit()
			local need = { id = "x", displayName = "x", items = { { defId = "drum_kit", weight = 1 } } }
			for _, out in { "kick", "snare", "overhead" } do
				local hint = Hints.next(graph, need, economy.starterCables)
				T.eq(hint.kind, "CONNECT")
				T.eq(hint.from.portId, out)
				plug(graph, hint.from, hint.to, hint.cableId)
			end
			T.eq(Hints.next(graph, need, economy.starterCables).kind, "DONE")
		end)
	end)

	T.describe("Hints", function()
		T.it("do not lead into an amp whose sound has nowhere to go", function()
			-- Both line inputs are taken, so the second amp is a dead end. The mixer still has one input.
			local graph =
				graphOf({ "amp_basic", "guitar_basic", "mixer_8ch", "speaker_small", "power_strip_6" })
			plug(graph, port("d3", "main_out"), port("d4", "in"), "trs_basic")
			for i = 7, 8 do
				Graph.addDevice(graph, "k" .. i, "keyboard")
				plug(graph, port("k" .. i, "out"), port("d3", "in" .. i), "trs_basic")
			end
			local need = { id = "x", displayName = "x", items = { { defId = "guitar_basic", weight = 1 } } }
			local hint = Hints.next(graph, need, economy.starterCables)
			T.eq(hint.to.deviceId, "d3")
			T.eq(hint.to.portId, "in6")
		end)
	end)

	T.describe("Queue", function()
		T.it("does not send a band that is here already, unless there is nobody else", function()
			local pool = { byId.punk_trio, byId.cover_band, byId.solo_acoustic }
			local line = { { id = 1, archetypeId = "punk_trio", arrivedAt = 0 } }
			local function names(list)
				local ids = {}
				for _, a in list do
					table.insert(ids, a.id)
				end
				return table.concat(ids, ",")
			end
			T.eq(names(Queue.others(line, pool, {})), "cover_band,solo_acoustic")
			T.eq(
				names(Queue.others(line, pool, { cover_band = true, solo_acoustic = true })),
				"solo_acoustic"
			)
			T.eq(names(Queue.others(line, { byId.punk_trio }, {})), "punk_trio")
			-- There are enough people for more than one of these.
			local duos = { { id = 1, archetypeId = "garage_duo", arrivedAt = 0 } }
			T.eq(
				names(Queue.others(duos, { byId.garage_duo, byId.podcast_duo }, { podcast_duo = true })),
				"garage_duo,podcast_duo"
			)
			T.eq(names(Queue.others(line, pool, {})), "cover_band,solo_acoustic", "nothing is remembered")
		end)
	end)

	T.describe("An empty studio", function()
		T.it("shows what it is meant for, then the best it can take", function()
			local ctx = Actions.context()
			local data = Starter.furnished(ctx)
			T.eq(Actions.guideFor(data, ctx, "garage_booth", archetypes).id, "solo_acoustic")
			data.cash, data.reputation, data.city.sessions = 1e6, 150, 1
			assert(Starter.build(data, ctx, "practice_room"), "practice")
			assert(Starter.build(data, ctx, "band_room"), "band")
			T.eq(Actions.guideFor(data, ctx, "practice_room", archetypes).id, "garage_duo")
			T.eq(Actions.guideFor(data, ctx, "band_room", archetypes).id, "punk_trio")
			for _, item in placed(gear(HEART, EVERYTHING)) do
				local bought = assert(Actions.buy(data, ctx, "buy_" .. item.defId), item.defId)
				assert(
					Actions.place(data, ctx, bought.itemId, "band_room", item.spot.x, item.spot.z, 0),
					item.defId
				)
			end
			T.eq(Actions.guideFor(data, ctx, "band_room", archetypes).id, "punk_trio", "the only band yet")
			data.reputation = 1000
			T.eq(Actions.guideFor(data, ctx, "band_room", archetypes).id, "metal_four")
		end)
	end)

	T.describe("Band members", function()
		T.it("are known, two to four, and stand at gear their band asks for", function()
			local known = {}
			for _, npc in npcs do
				known[npc.id] = npc
			end
			for _, a in archetypes do
				if not a.members then
					local own = 0
					for _, npc in npcs do
						own += if npc.archetypeId == a.id then 1 else 0
					end
					T.truthy(own > 0, "somebody comes as " .. a.id)
				else
					T.truthy(#a.members >= 2 and #a.members <= 4, a.id)
					T.eq(known[a.members[1].npcs[1]].archetypeId, a.id, "the first one speaks for the band")
					for _, id in a.members[1].npcs do
						T.eq(known[id].archetypeId, a.id, "its picture is found by this")
					end
					local wants = {}
					for _, item in a.items do
						wants[item.defId] = (wants[item.defId] or 0) + 1
					end
					for _, member in a.members do
						wants[member.at] = (wants[member.at] or 0) - 1
						T.truthy(wants[member.at] >= 0, a.id .. " at " .. member.at)
						for _, id in member.npcs do
							T.truthy(known[id], a.id .. " knows " .. id)
						end
					end
				end
			end
		end)

		T.it("a duo is two people (audit D5)", function()
			for _, a in archetypes do
				if string.find(a.displayName, "Duo") then
					T.eq(#(a.members or {}), 2, a.id)
					if a.several then -- two of them can be here at once, and nobody twice
						for _, member in a.members do
							T.truthy(#member.npcs >= 2, a.id .. " at " .. member.at)
						end
					end
				end
			end
			T.truthy(byId.garage_duo.several and byId.podcast_duo.several)
		end)

		T.it("each have a place of their own, near their instrument", function()
			for id, own in GEAR do
				local items = placed(gear(HEART, own))
				local at = {}
				for _, member in byId[id].members do
					table.insert(at, member.at)
				end
				local spots = Stage.spots(room, items, at)
				T.eq(#spots, #at)
				local bodies = Layout.obstacles(items)
				for i, s in spots do
					local body = { x = s.x, z = s.z, r = s.r, half = 1.6, front = 0.8, back = 0.8 }
					for _, box in bodies do
						T.falsy(Layout.overlaps(body, box), id .. ": " .. at[i] .. " stands free")
					end
					table.insert(bodies, body)
					local nearest = math.huge
					for _, item in items do
						if item.defId == at[i] then
							local dx, dz = item.spot.x - s.x, item.spot.z - s.z
							nearest = math.min(nearest, math.sqrt(dx * dx + dz * dz))
						end
					end
					T.truthy(nearest < 7, string.format("%s: %s is %.1f studs away", id, at[i], nearest))
				end
			end
		end)

		T.it("two singers stand at two mics", function()
			local mics = {
				{ defId = "mic_dynamic", spot = { x = 8, z = 12, r = 0 } },
				{ defId = "mic_dynamic", spot = { x = 20, z = 12, r = 0 } },
			}
			local spots = Stage.spots(room, mics, { "mic_dynamic", "mic_dynamic" })
			T.near(spots[1].x, 8)
			T.near(spots[2].x, 20)
		end)
	end)
end
