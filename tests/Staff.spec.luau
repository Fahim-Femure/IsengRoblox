-- The staff (M2 K7): what the technician plugs in, who the receptionist takes, and hiring them.
local Actions = require("../src/shared/game/Actions")
local Assign = require("../src/shared/clients/Assign")
local AutoPatch = require("../src/shared/signal/AutoPatch")
local Catalog = require("../src/shared/signal/Catalog")
local Fit = require("../src/shared/clients/Fit")
local Graph = require("../src/shared/signal/Graph")
local Schema = require("../src/shared/save/Schema")
local Score = require("../src/shared/signal/Score")
local Wiring = require("../src/shared/signal/Wiring")
local archetypes = require("../src/shared/config/archetypes")
local npcs = require("../src/shared/config/npcs")
local plot = require("../src/shared/config/plot")
local staff = require("../src/shared/config/staff")
local studios = require("../src/shared/config/studios")

local BASIC = { "xlr_basic", "ts_basic", "trs_basic", "power_cord" }
local ALL = { "xlr_basic", "ts_basic", "trs_basic", "power_cord", "xlr_premium", "ts_premium" }

local function need(id)
	for _, a in archetypes do
		if a.id == id then
			return { id = a.id, displayName = a.displayName, items = a.items }
		end
	end
	error("no archetype " .. id)
end

local function room(defIds)
	local graph = Graph.new(Catalog.default())
	for i, defId in defIds do
		assert(Graph.addDevice(graph, "d" .. i, defId))
	end
	return graph
end

local function port(device, id)
	return { deviceId = "d" .. device, portId = id }
end

-- d1, d2 mics, d3 acoustic guitar, d4 mixer 4ch, d5 speaker, d6 strip
local MIXED =
	{ "mic_dynamic", "mic_dynamic", "guitar_acoustic", "mixer_4ch", "speaker_small", "power_strip_4" }
local DUO = { "mic_dynamic", "guitar_basic", "amp_basic", "mixer_4ch", "speaker_small", "power_strip_4" }
-- d1 mic, d2 acoustic guitar, d3 mixer 2ch, d4 speaker, d5 strip
local SOLO = { "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small", "power_strip_4" }

-- Does the steps the way the server does and returns how many cables were pulled and plugged.
local function run(T, graph, steps)
	local pulled, plugged = 0, 0
	for i, step in steps do
		if step.kind == "unplug" then
			T.truthy(Wiring.disconnect(graph, step.at), "step " .. i .. ": nothing to unplug")
			pulled += 1
		else
			T.truthy(Wiring.connect(graph, step.from, step.to, step.cableId).ok, "step " .. i .. " refused")
			plugged += 1
		end
	end
	return pulled, plugged
end

local function ready(graph, requirement)
	return Actions.isReady(Score.evaluate(graph, requirement))
end

return function(T)
	T.describe("AutoPatch", function()
		T.it("wires an empty studio completely", function()
			local graph = room(SOLO)
			local pulled, plugged = run(T, graph, AutoPatch.plan(graph, need("solo_acoustic"), BASIC))
			T.eq(pulled, 0)
			T.eq(plugged, 5, "two sources, the speaker, two power cords")
			T.truthy(ready(graph, need("solo_acoustic")))
			T.eq(#AutoPatch.plan(graph, need("solo_acoustic"), BASIC), 0, "nothing left to do")
		end)

		T.it("leaves good wiring alone, even if it would plug it differently", function()
			local graph = room(MIXED)
			local list = {
				{ port(1, "out"), port(4, "in2"), "xlr_basic" }, -- the hints would take in1
				{ port(2, "out"), port(4, "in1"), "xlr_basic" },
				{ port(4, "main_out"), port(5, "in"), "trs_basic" },
				{ port(6, "s4"), port(4, "power"), "power_cord" },
				{ port(6, "s2"), port(5, "power"), "power_cord" },
			}
			for _, c in list do
				T.truthy(Wiring.connect(graph, c[1], c[2], c[3]).ok)
			end
			T.eq(#AutoPatch.plan(graph, need("podcast_duo"), BASIC), 0)
		end)

		T.it("adds what is missing without touching the rest", function()
			local graph = room(SOLO)
			T.truthy(Wiring.connect(graph, port(5, "s3"), port(3, "power"), "power_cord").ok)
			T.truthy(Wiring.connect(graph, port(1, "out"), port(3, "in1"), "xlr_basic").ok)
			local pulled, plugged = run(T, graph, AutoPatch.plan(graph, need("solo_acoustic"), BASIC))
			T.eq(pulled, 0)
			T.eq(plugged, 3)
			T.truthy(ready(graph, need("solo_acoustic")))
			T.truthy(Graph.connectionAt(graph, port(5, "s3")), "the player's own power cord stays")
		end)

		T.it("pulls a cable that is in the way", function()
			-- The guitar sits in a mic input, so the second mic of the duo has nowhere to go.
			local graph = room(MIXED)
			T.truthy(Wiring.connect(graph, port(3, "out"), port(4, "in1"), "ts_basic") ~= nil)
			for _, c in
				{
					{ port(1, "out"), port(4, "in2"), "xlr_basic" },
					{ port(4, "main_out"), port(5, "in"), "trs_basic" },
				}
			do
				T.truthy(Wiring.connect(graph, c[1], c[2], c[3]).ok)
			end
			run(T, graph, AutoPatch.plan(graph, need("podcast_duo"), BASIC))
			T.truthy(ready(graph, need("podcast_duo")))
		end)

		T.it("swaps basic for premium cables once the player owns them", function()
			local graph = room(SOLO)
			run(T, graph, AutoPatch.plan(graph, need("solo_acoustic"), BASIC))
			local before = Score.evaluate(graph, need("solo_acoustic")).signalScore
			local pulled, plugged = run(T, graph, AutoPatch.plan(graph, need("solo_acoustic"), ALL))
			T.eq(pulled, 2, "mic and guitar")
			T.eq(plugged, 2)
			T.truthy(Score.evaluate(graph, need("solo_acoustic")).signalScore > before + 5)
			T.eq(#AutoPatch.plan(graph, need("solo_acoustic"), ALL), 0)
		end)

		T.it("does what it can when gear is missing, and stops", function()
			local graph = room({ "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small" }) -- no strip
			local steps = AutoPatch.plan(graph, need("solo_acoustic"), BASIC)
			run(T, graph, steps)
			T.falsy(ready(graph, need("solo_acoustic")))
			T.eq(#AutoPatch.plan(graph, need("solo_acoustic"), BASIC), 0, "no endless plugging")
			T.eq(#AutoPatch.plan(room({}), need("solo_acoustic"), BASIC), 0, "an empty room")
		end)

		T.it("from any wiring to a working one, for every client", function()
			local rooms = {
				solo_acoustic = SOLO,
				podcast_duo = MIXED,
				garage_duo = DUO,
			}
			local seed = 11
			local function random(n)
				seed = (seed * 48271) % 2147483647
				return seed % n + 1
			end
			for id, defIds in rooms do
				for try = 1, 60 do
					local graph = room(defIds)
					for _ = 1, random(12) do -- somebody plugs around at random
						local a, b = random(#defIds), random(#defIds)
						local pa = graph.catalog.devices[defIds[a]].ports
						local pb = graph.catalog.devices[defIds[b]].ports
						Wiring.connect(
							graph,
							port(a, pa[random(#pa)].id),
							port(b, pb[random(#pb)].id),
							ALL[random(#ALL)]
						)
					end
					run(T, graph, AutoPatch.plan(graph, need(id), ALL))
					T.truthy(ready(graph, need(id)), id .. " try " .. try)
					T.eq(#AutoPatch.plan(graph, need(id), ALL), 0, id .. " try " .. try .. ": settles")
				end
			end
		end)
	end)

	T.describe("Fit", function()
		local function verdict(defIds, id)
			for _, a in archetypes do
				if a.id == id then
					local answer, defId = Fit.check(defIds, a)
					return answer .. (if defId then " " .. defId else "")
				end
			end
			error(id)
		end

		T.it("OK only if the client could really play", function()
			T.eq(verdict(SOLO, "solo_acoustic"), "OK")
			T.eq(verdict(DUO, "garage_duo"), "OK")
			T.eq(verdict(MIXED, "podcast_duo"), "OK")
			T.eq(verdict(SOLO, "podcast_duo"), "GEAR")
			T.eq(verdict({}, "solo_acoustic"), "GEAR")
		end)

		T.it("the 4-channel mixer has no input for an acoustic guitar, unless there is an amp", function()
			T.eq(verdict(MIXED, "solo_acoustic"), "INPUT guitar_acoustic")
			local withAmp = table.clone(MIXED)
			table.insert(withAmp, "amp_basic")
			T.eq(verdict(withAmp, "solo_acoustic"), "OK")
		end)

		T.it("speaker and power count too", function()
			T.eq(
				verdict({ "mic_dynamic", "guitar_acoustic", "mixer_2ch", "power_strip_4" }, "solo_acoustic"),
				"SPEAKER"
			)
			T.eq(
				verdict({ "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small" }, "solo_acoustic"),
				"POWER mixer_2ch"
			)
		end)

		T.it("decor and the order of the gear do not matter", function()
			T.eq(
				verdict({
					"power_strip_4",
					"poster_band",
					"speaker_small",
					"mixer_2ch",
					"guitar_acoustic",
					"mic_dynamic",
				}, "solo_acoustic"),
				"OK"
			)
		end)
	end)

	T.describe("Assign.best", function()
		local byId = {}
		for _, a in archetypes do
			byId[a.id] = a
		end
		local rooms = {
			{ id = "a", defIds = SOLO, busy = false },
			{ id = "b", defIds = DUO, busy = false },
		}
		local line = {
			{ id = 1, archetypeId = "podcast_duo" },
			{ id = 2, archetypeId = "solo_acoustic" },
			{ id = 3, archetypeId = "garage_duo" },
		}

		T.it("the best paying client a free studio can serve", function()
			local w, studioId = Assign.best(line, rooms, byId)
			T.eq(w.id, 3)
			T.eq(studioId, "b")
		end)

		T.it("skips studios that are taken and clients without gear", function()
			rooms[2].busy = true
			local w, studioId = Assign.best(line, rooms, byId)
			T.eq(w.id, 2)
			T.eq(studioId, "a")
			rooms[1].busy = true
			T.eq(Assign.best(line, rooms, byId), nil)
			T.eq(Assign.best({}, rooms, byId), nil)
		end)
	end)

	T.describe("Hiring", function()
		local ctx = Actions.context()

		local function owner(cash)
			local data = Schema.template()
			data.cash = cash
			data.studios.practice_room = { unlocked = true, connections = {} }
			return data
		end

		T.it("costs its price once, and is on duty right away", function()
			local data = owner(5000)
			T.eq(Actions.hire(data, ctx, "technician"), ctx.staff.technician.price)
			T.eq(data.cash, 5000 - ctx.staff.technician.price)
			T.eq(data.staff.technician.on, true)
			local cost, err = Actions.hire(data, ctx, "technician")
			T.eq(cost, nil)
			T.eq(err, "ALREADY_OWNED")
			T.eq(data.cash, 5000 - ctx.staff.technician.price)
		end)

		T.it("error codes, and nothing changes", function()
			local poor = owner(10)
			T.eq(select(2, Actions.hire(poor, ctx, "technician")), "NOT_ENOUGH_CASH")
			T.eq(select(2, Actions.hire(poor, ctx, "drummer")), "UNKNOWN_ITEM")
			T.eq(poor.cash, 10)
			T.eq(next(poor.staff), nil)
			local noLobby = Schema.template()
			noLobby.cash = 1e6
			T.eq(select(2, Actions.hire(noLobby, ctx, "technician")), "NEEDS_LOBBY")
			T.eq(noLobby.cash, 1e6)
		end)

		T.it("a break and back", function()
			local data = owner(5000)
			T.falsy(Actions.setDuty(data, "technician", false), "not hired")
			Actions.hire(data, ctx, "technician")
			T.truthy(Actions.setDuty(data, "technician", false))
			T.falsy(Actions.onDuty(data, "technician"))
			T.truthy(Actions.setDuty(data, "technician", true))
			T.truthy(Actions.onDuty(data, "technician"))
			T.falsy(Actions.onDuty(data, "receptionist"))
		end)

		T.it("survives saving; nonsense does not", function()
			local data = owner(5000)
			Actions.hire(data, ctx, "technician")
			Actions.setDuty(data, "technician", false)
			local m = Schema.migrate(data)
			T.eq(m.staff.technician.on, false)
			data.staff.pirate = { on = true }
			data.staff.receptionist = "yes"
			local clean = Schema.migrate(data)
			T.eq(clean.staff.pirate, nil)
			T.eq(clean.staff.receptionist, nil)
			T.truthy(clean.staff.technician)
		end)

		T.it("a save of version 3 has no staff and keeps everything else", function()
			local data = owner(777)
			data.version, data.staff = 3, nil
			local m = Schema.migrate(data)
			T.eq(m.version, Schema.CURRENT_VERSION)
			T.eq(next(m.staff), nil)
			T.eq(m.cash, 777)
			T.truthy(m.studios.practice_room.unlocked)
		end)
	end)

	T.describe("Staff config", function()
		T.it("stands in the lobby, clear of the desk", function()
			local lobby = plot.zones.lobby
			for _, person in staff do
				local x, z = person.at.x - lobby.position[1], person.at.z - lobby.position[2]
				T.truthy(x > 1.5 and x < lobby.size[1] - 1.5, person.id .. " x")
				T.truthy(z > 1.5 and z < lobby.size[2] - 1.5, person.id .. " z")
			end
		end)

		T.it("is not a client at the same time, and has a price", function()
			for _, person in staff do
				T.truthy(person.price > 0)
				for _, npc in npcs do
					T.truthy(npc.id ~= person.npc.id, npc.name .. " is a client too")
				end
			end
		end)

		T.it("the lobby comes with a studio that exists", function()
			local found = false
			for _, studio in studios do
				found = found or studio.stage == plot.lobbyStage
			end
			T.truthy(found)
		end)
	end)
end
