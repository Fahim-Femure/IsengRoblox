-- The Recording Studio and the Pro Studio (D44): control room, treatment, Pop Group, staff levels.
local Acoustics = require("../src/shared/studio/Acoustics")
local Actions = require("../src/shared/game/Actions")
local AutoPatch = require("../src/shared/signal/AutoPatch")
local CablePath = require("../src/shared/signal/CablePath")
local Catalog = require("../src/shared/signal/Catalog")
local Fit = require("../src/shared/clients/Fit")
local FloorRoute = require("../src/shared/studio/FloorRoute")
local Graph = require("../src/shared/signal/Graph")
local Layout = require("../src/shared/studio/Layout")
local Schema = require("../src/shared/save/Schema")
local Score = require("../src/shared/signal/Score")
local Stage = require("../src/shared/clients/Stage")
local Starter = require("./lib/Starter")
local archetypes = require("../src/shared/config/archetypes")
local economy = require("../src/shared/config/economy")
local staff = require("../src/shared/config/staff")
local studios = require("../src/shared/config/studios")

local ctx = Actions.context()
local byId = {}
for _, a in archetypes do
	byId[a.id] = a
end
local recording, pro = ctx.studios.recording_studio, ctx.studios.pro_studio

local POP = {
	"keyboard",
	"backing_player",
	"mic_broadcast",
	"mic_broadcast",
	"mic_broadcast",
	"mic_broadcast",
	"mixer_16ch",
	"monitor",
	"power_strip_6",
}
local PREMIUM = table.clone(economy.starterCables)
table.insert(PREMIUM, "xlr_premium")
table.insert(PREMIUM, "ts_premium")

local function graphOf(defIds)
	local graph = Graph.new(Catalog.default())
	for i, defId in defIds do
		assert(Graph.addDevice(graph, "d" .. i, defId), defId)
	end
	return graph
end

local function item(defId, x, z, r)
	return { defId = defId, spot = { x = x, z = z, r = r or 0 } }
end

local function owner()
	local data = Starter.furnished(ctx)
	data.cash, data.reputation, data.city.sessions = 1e9, 1e5, 1
	for _, id in { "practice_room", "band_room", "recording_studio", "pro_studio" } do
		assert(Starter.build(data, ctx, id), id)
	end
	return data
end

return function(T)
	T.describe("Control room", function()
		T.it("the partition leaves a way through, and the door zone free", function()
			for _, studio in studios do
				T.eq(studio.control ~= nil, studio.walls ~= nil, studio.id)
				for _, wall in Layout.walls(studio) do
					T.truthy(wall.z > studio.control and wall.z < studio.size[2] / 2, studio.id)
					T.truthy(math.abs(wall.x - studio.size[1] / 2) - wall.half >= 5, "a wide opening")
				end
			end
			T.eq(#Layout.walls(ctx.studios.garage_booth), 0)
		end)

		T.it("nothing stands in it, except on the outer walls and on either side", function()
			T.eq(select(2, Layout.check(recording, "mic_dynamic", { x = 6, z = 17.2, r = 0 }, {})), "IN_WALL")
			T.eq(select(2, Layout.check(recording, "rug_round", { x = 6, z = 17, r = 0 }, {})), "IN_WALL")
			T.truthy(Layout.check(recording, "mic_dynamic", { x = 30, z = 19, r = 0 }, {}), "in the opening")
			T.truthy(Layout.check(recording, "mic_dynamic", { x = 6, z = 22, r = 0 }, {}))
			local spot = Layout.nearest(recording, "amp_basic", { x = 6, z = 17.2, r = 0 }, {})
			T.truthy(Layout.check(recording, "amp_basic", spot, {}))
		end)

		T.it("the console fits in the control room of both studios", function()
			for _, studio in { recording, pro } do
				local spot = Layout.nearest(studio, "mixer_16ch", { x = 12, z = 8, r = 0 }, {})
				T.truthy(spot.z < studio.control, studio.id)
			end
		end)

		T.it("clients and cables go through the opening", function()
			for _, studio in { recording, pro } do
				local gear = { item("mic_dynamic", 6, 28), item("mixer_16ch", studio.size[1] - 11, 8) }
				local boxes = Layout.obstacles(gear, studio)
				local spot = Stage.spots(studio, gear, { "mic_dynamic" })[1]
				local way = Stage.way(studio, gear, spot)
				for i = 2, #way do
					T.truthy(FloorRoute.isClear(way[i - 1], way[i], boxes), studio.id .. " step " .. i)
				end
				local w, d = studio.size[1], studio.size[2]
				local points = CablePath.plugged(
					{ x = 6, y = 1, z = 20 },
					{ x = 0, y = 0, z = -1 },
					{ x = w - 11, y = 1, z = 5 },
					{ x = 0, y = 0, z = -1 },
					0.1,
					1,
					boxes,
					{ x0 = 0.8, z0 = 0.8, x1 = w - 0.8, z1 = d - 0.8 }
				)
				local crossed = false
				for i = 2, #points do
					local a, b = points[i - 1], points[i]
					if (a.z > studio.control) ~= (b.z > studio.control) then
						crossed = true
						for _, wall in Layout.walls(studio) do
							T.truthy(
								math.abs(a.x - wall.x) > wall.half - 0.1,
								studio.id .. ": through the wall"
							)
						end
					end
				end
				T.truthy(crossed, "it did go to the other side")
			end
		end)
	end)

	T.describe("Acoustics", function()
		T.it("a bare room changes nothing", function()
			T.eq(Acoustics.factor(ctx.studios.garage_booth, {}), 1)
			T.eq(Acoustics.factor(recording, { item("mixer_16ch", 12, 20) }), 1)
		end)

		T.it("treatment adds up, to a limit", function()
			local items = {}
			local last = 1
			for i = 1, 9 do
				table.insert(items, item(if i % 2 == 0 then "bass_trap" else "diffuser", i, 20))
				local factor = Acoustics.factor(ctx.studios.garage_booth, items)
				T.truthy(factor >= last)
				last = factor
			end
			T.near(last, 1 + economy.acoustics.maxTreatment)
			T.near(Acoustics.factor(ctx.studios.garage_booth, { items[1] }), 1.03)
		end)

		T.it("the control room counts once every mixer and speaker is in it", function()
			local bonus = 1 + economy.acoustics.controlRoom
			local mixer, speaker = item("mixer_16ch", 10, 8), item("monitor", 30, 8)
			T.eq(Acoustics.factor(recording, { mixer }), 1, "no speaker yet")
			T.near(Acoustics.factor(recording, { mixer, speaker }), bonus)
			T.near(Acoustics.factor(recording, { mixer, speaker, item("drum_kit", 20, 25) }), bonus)
			T.eq(Acoustics.factor(recording, { mixer, speaker, item("speaker_small", 20, 25) }), 1)
			T.eq(Acoustics.factor(ctx.studios.band_room, { mixer, speaker }), 1, "only where there is one")
		end)

		T.it("reaches the pay, and the score never passes 100", function()
			local data = owner()
			local function put(defId, studioId, x, z)
				local bought = assert(Actions.buy(data, ctx, "buy_" .. defId), defId)
				assert(Actions.place(data, ctx, bought.itemId, studioId, x, z, 0), defId)
				return bought.itemId
			end
			local mic, mixer =
				put("mic_condenser", "recording_studio", 20, 22), put("mixer_8ch", "recording_studio", 9, 8)
			local out, strip =
				put("monitor", "recording_studio", 34, 8), put("power_strip_6", "recording_studio", 28, 8)
			local function plug(a, ap, b, bp, cable)
				local r = Actions.connect(
					data,
					ctx,
					"recording_studio",
					{ deviceId = a, portId = ap },
					{ deviceId = b, portId = bp },
					cable
				)
				assert(r and r.ok, ap .. " to " .. bp)
			end
			plug(mic, "out", mixer, "in1", "xlr_basic")
			plug(mixer, "main_out", out, "in", "trs_basic")
			plug(strip, "s1", mixer, "power", "power_cord")
			plug(strip, "s2", out, "power", "power_cord")
			local need = { id = "x", displayName = "x", items = { { defId = "mic_dynamic", weight = 1 } } }
			local bare = Score.evaluate(Actions.buildGraph(data, ctx, "recording_studio"), need).signalScore
			local there = Actions.evaluate(data, ctx, "recording_studio", need).signalScore
			T.near(there / bare, 1.05, 1e-6)
			T.eq(
				Score.evaluate(Actions.buildGraph(data, ctx, "recording_studio"), need, { roomFactor = 9 }).signalScore,
				100
			)
		end)
	end)

	T.describe("Pop Group", function()
		T.it("needs good gear and a good room to be happy", function()
			T.eq(Fit.check(POP, byId.pop_group), "OK")
			local graph = graphOf(POP)
			T.eq(AutoPatch.finish(graph, byId.pop_group, PREMIUM).kind, "DONE")
			local goal = byId.pop_group.targetSignal
			local bare = Score.evaluate(graph, byId.pop_group).signalScore
			local treated = Score.evaluate(graph, byId.pop_group, { roomFactor = 1.14 }).signalScore
			T.truthy(bare < goal, string.format("bare %.1f of %d", bare, goal))
			T.truthy(treated >= goal, string.format("treated %.1f of %d", treated, goal))
		end)

		T.it("plays in a simple room too, but not well", function()
			local simple = table.clone(POP)
			simple[7], simple[8] = "mixer_8ch", "speaker_small"
			for i = 3, 6 do
				simple[i] = "mic_dynamic"
			end
			T.eq(Fit.check(simple, byId.pop_group), "OK")
		end)
	end)

	T.describe("Console and patch panel", function()
		local ALL = {
			"drum_kit",
			"piano",
			"bass",
			"mic_condenser",
			"mic_dynamic",
			"mic_dynamic",
			"mic_dynamic",
			"keyboard",
			"backing_player",
			"guitar_basic",
			"guitar_basic",
			"amp_basic",
			"amp_basic",
			"monitor",
			"power_strip_6",
			"power_strip_6",
		}

		T.it("with the console every band can play", function()
			local gear = table.clone(ALL)
			table.insert(gear, "mixer_16ch")
			for _, id in { "punk_trio", "cover_band", "metal_four", "jazz_quartet", "pop_group" } do
				T.eq(Fit.check(gear, byId[id]), "OK", id)
			end
		end)

		T.it("the panel makes room on a mixer that is full", function()
			local gear = { "mixer_4ch", "monitor", "power_strip_4", "drum_kit", "mic_dynamic" }
			local need = {
				id = "x",
				displayName = "x",
				items = { { defId = "drum_kit", weight = 1 }, { defId = "mic_dynamic", weight = 1 } },
			}
			local without = graphOf(gear)
			T.eq(AutoPatch.finish(without, need, PREMIUM).kind, "NO_TARGET")
			table.insert(gear, "patch_panel")
			local with = graphOf(gear)
			T.eq(AutoPatch.finish(with, need, PREMIUM).kind, "DONE")
			for _, one in Score.evaluate(with, need).items do
				T.truthy(one.path.complete, one.defId)
			end
		end)

		T.it("the mix goes to the better speaker", function()
			local graph = graphOf({ "speaker_small", "mixer_8ch", "monitor", "power_strip_4", "mic_dynamic" })
			local need = { id = "x", displayName = "x", items = { { defId = "mic_dynamic", weight = 1 } } }
			AutoPatch.finish(graph, need, PREMIUM)
			local path = Score.evaluate(graph, need).items[1].path
			T.eq(path.deviceIds[#path.deviceIds], "d3")
		end)
	end)

	T.describe("Staff levels", function()
		T.it("are complete, and each gets more done", function()
			for _, person in staff do
				T.eq(#person.work, #person.says, person.id)
				T.eq(#person.upgrades, #person.work - 1, person.id)
				for i = 2, #person.upgrades do
					T.truthy(person.upgrades[i].price > person.upgrades[i - 1].price, person.id)
				end
			end
		end)

		T.it("training costs Cash and the studio it takes", function()
			local data = Starter.furnished(ctx)
			data.cash, data.reputation, data.city.sessions = 1e9, 1e5, 1
			local function train()
				local before = data.cash
				local cost, err = Actions.train(data, ctx, "technician")
				T.eq(data.cash, before - (cost or 0))
				return cost or err
			end
			local steps = ctx.staff.technician.upgrades
			T.eq(select(2, Actions.train(data, ctx, "drummer")), "UNKNOWN_ITEM")
			T.eq(train(), "NOT_OWNED")
			assert(Starter.build(data, ctx, "practice_room"), "practice")
			assert(Actions.hire(data, ctx, "technician"), "hire")
			T.eq(Actions.workOf(data, ctx, "technician"), 2)
			T.eq(train(), "NEEDS_BIGGER_STUDIO")
			assert(Starter.build(data, ctx, "band_room"), "band")
			assert(Starter.build(data, ctx, "recording_studio"), "recording")
			T.eq(train(), steps[1].price)
			T.eq(Actions.workOf(data, ctx, "technician"), 4)
			T.eq(train(), "NEEDS_BIGGER_STUDIO")
			assert(Starter.build(data, ctx, "pro_studio"), "pro")
			data.cash = steps[2].price - 1
			T.eq(train(), "NOT_ENOUGH_CASH")
			data.cash = steps[2].price
			T.eq(train(), steps[2].price)
			T.eq(Actions.workOf(data, ctx, "technician"), 8)
			T.eq(train(), "TOP_LEVEL")
			T.eq(Schema.migrate(data).staff.technician.level, 3)
		end)

		T.it("a save without levels starts at the first; nonsense is put right", function()
			local data = owner()
			data.staff.technician = { on = true }
			T.eq(Schema.migrate(data).staff.technician.level, 1)
			for level, expected in { [99] = 3, [0] = 1, [-4] = 1, [2.7] = 2 } do
				data.staff.technician = { on = true, level = level }
				T.eq(Schema.migrate(data).staff.technician.level, expected)
			end
			data.staff.technician = { on = true, level = "3" }
			T.eq(Schema.migrate(data).staff.technician.level, 1)
		end)
	end)
end
