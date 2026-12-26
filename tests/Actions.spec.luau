local Actions = require("../src/shared/game/Actions")
local AutoPatch = require("../src/shared/signal/AutoPatch")
local Inventory = require("../src/shared/studio/Inventory")
local Schema = require("../src/shared/save/Schema")
local Score = require("../src/shared/signal/Score")
local Starter = require("./lib/Starter")
local archetypes = require("../src/shared/config/archetypes")
local economy = require("../src/shared/config/economy")

local ctx = Actions.context()

-- Item ids in Starter.furnished, by the part they play here.
local ID = { src1 = "i1", rack1 = "i2", out1 = "i3", pwr1 = "i4", src2 = "i5" }

-- A furnished Garage Booth without the guitar: mic, mixer_2ch, speaker, power strip, and 150 Cash.
local function fresh()
	local data = Starter.furnished(ctx)
	Actions.unplace(data, ctx, ID.src2)
	data.inventory.items[ID.src2] = nil
	data.cash, data.stats.purchases = 150, 0
	return data
end

local function port(_data, part, portId)
	return { deviceId = ID[part], portId = portId }
end

return function(T)
	T.describe("Actions.buy", function()
		T.it("device: pays the growing price and adds an item", function()
			local data = fresh()
			data.cash = 1000
			local r1 = Actions.buy(data, ctx, "buy_mic_dynamic") -- one mic is owned already
			T.eq(r1.cost, 63, "second mic = 50 * 1.25")
			T.truthy(data.inventory.items[r1.itemId])
			local r2 = Actions.buy(data, ctx, "buy_mic_dynamic")
			T.eq(r2.cost, 78)
			T.eq(data.cash, 1000 - 63 - 78)
			T.eq(data.stats.purchases, 2)
		end)

		T.it("not enough cash changes nothing", function()
			local data = fresh()
			data.cash = 10
			local r, err = Actions.buy(data, ctx, "buy_guitar_acoustic")
			T.eq(r, nil)
			T.eq(err, "NOT_ENOUGH_CASH")
			T.eq(data.cash, 10)
			T.eq(Inventory.count(data.inventory, "guitar_acoustic"), 0)
		end)

		T.it("several at once: all of them or none, for what they cost one by one", function()
			local one, many = Schema.template(), Schema.template()
			for _, data in { one, many } do
				data.cash, data.city.sessions = 1000, 1
			end
			local sum = 0
			for _ = 1, 4 do
				sum += assert(Actions.buy(one, ctx, "buy_mic_dynamic")).cost
			end
			local r = assert(Actions.buy(many, ctx, "buy_mic_dynamic", 4))
			T.eq(r.cost, sum)
			T.eq(many.cash, one.cash)
			T.eq(Inventory.count(many.inventory, "mic_dynamic"), 4)
			T.eq(many.stats.purchases, 4)
			T.eq(Actions.price(many, ctx, "buy_mic_dynamic", 1), Actions.price(one, ctx, "buy_mic_dynamic"))
			many.cash = Actions.price(many, ctx, "buy_mic_dynamic", 3) - 1
			T.eq(select(2, Actions.buy(many, ctx, "buy_mic_dynamic", 3)), "NOT_ENOUGH_CASH")
			T.eq(Inventory.count(many.inventory, "mic_dynamic"), 4, "not some of them")
		end)

		T.it("a cable is bought once, however many were asked for", function()
			local data = Schema.template()
			data.cash, data.reputation, data.city.sessions = 5000, 100, 1
			local price = Actions.price(data, ctx, "unlock_xlr_premium")
			T.eq(assert(Actions.buy(data, ctx, "unlock_xlr_premium", 5)).cost, price)
			T.eq(data.stats.purchases, 1)
		end)

		T.it("never more at once than the store hands over the counter", function()
			local data = Schema.template()
			data.cash, data.city.sessions = 1e12, 1
			assert(Actions.buy(data, ctx, "buy_mic_dynamic", 5000))
			T.eq(Inventory.count(data.inventory, "mic_dynamic"), ctx.economy.buyMost)
		end)

		T.it("unknown item and reputation lock", function()
			local data = fresh()
			data.cash = 10000
			T.eq(select(2, Actions.buy(data, ctx, "buy_spaceship")), "UNKNOWN_ITEM")
			T.eq(select(2, Actions.buy(data, ctx, "buy_mixer_4ch")), "LOCKED", "needs reputation 8")
			data.reputation = 8
			T.truthy(Actions.buy(data, ctx, "buy_mixer_4ch"))
		end)

		T.it("cable types unlock once (D27 K1)", function()
			local data = fresh()
			data.cash, data.reputation = 1000, 5
			T.truthy(Actions.buy(data, ctx, "unlock_xlr_premium"))
			T.truthy(data.cables.xlr_premium)
			T.eq(select(2, Actions.buy(data, ctx, "unlock_xlr_premium")), "ALREADY_OWNED")
			T.eq(data.cash, 1000 - 80)
		end)

		T.it("any studio, any number of them, in any order: Cash and room decide (D54)", function()
			local data = fresh()
			local pro = ctx.studios.pro_studio
			data.cash, data.reputation, data.city.sessions = pro.price + pro.again, 0, 1
			local built = Starter.build(data, ctx, "pro_studio")
			T.eq(built.cost, pro.price)
			T.eq(built.studioId, "pro_studio")
			T.eq(Actions.studioPrice(data, "pro_studio"), pro.again, "another one costs more")
			T.eq(Starter.build(data, ctx, "pro_studio").studioId, "pro_studio_2")
			T.eq(data.cash, 0)
			T.eq(select(2, Starter.build(data, ctx, "practice_room")), "NOT_ENOUGH_CASH")
			T.eq(select(2, Actions.build(data, ctx, "castle", { x = 60, z = 60, r = 0 })), "UNKNOWN_ITEM")
			T.eq(Actions.studioCount(data, ctx), 3)
			T.eq(ctx.studios.pro_studio_2.displayName, "Pro Studio 2")
			T.eq(ctx.studios.pro_studio_2.size, pro.size)
		end)

		T.it("a studio never stands where it may not", function()
			local data = fresh()
			data.cash = 1e9
			local before = data.cash
			local garage = data.studios.garage_booth
			for problem, spot in
				{
					TOO_CLOSE = { x = garage.x - 4, z = garage.z, r = 0 },
					OFF_PLOT = { x = 0, z = 60, r = 0 },
					KEEP_FREE = { x = 180, z = 24, r = 0 },
				}
			do
				T.eq(select(2, Actions.build(data, ctx, "garage_booth", spot)), problem)
			end
			T.eq(data.cash, before)
			T.eq(Actions.studioCount(data, ctx), 1)
		end)

		T.it("the first studio is free, and does not eat the Cash for the first gear", function()
			local data = Schema.template()
			Actions.claim(data, ctx, 0)
			T.eq(select(2, Starter.build(data, ctx, "practice_room")), "SAVE_FOR_FIRST_CLIENT")
			T.eq(Starter.build(data, ctx, "garage_booth").cost, 0)
			T.eq(data.cash, ctx.economy.startingCash)
			T.eq(select(2, Starter.build(data, ctx, "garage_booth")), "SAVE_FOR_FIRST_CLIENT")
		end)

		T.it("moves with everything in it, but not while a client is there", function()
			local data = fresh()
			local gear = #Inventory.placedIn(data.inventory, "garage_booth")
			local spot = { x = 60, z = 100, r = 90 }
			T.eq(select(2, Actions.relocate(data, "garage_booth", spot, true)), "BUSY")
			T.truthy(Actions.relocate(data, "garage_booth", spot, false))
			local s = data.studios.garage_booth
			T.eq(s.x, 60)
			T.eq(s.z, 100)
			T.eq(s.r, 90)
			T.eq(#Inventory.placedIn(data.inventory, "garage_booth"), gear)
			T.truthy(
				Actions.relocate(data, "garage_booth", { x = 62, z = 100, r = 90 }, false),
				"over itself"
			)
			T.eq(select(2, Actions.relocate(data, "band_room", spot, false)), "STUDIO_LOCKED")
		end)

		T.it("sells for half, gives the gear back, and never the last one", function()
			local data = fresh()
			data.cash = 1e6
			T.eq(select(2, Actions.sell(data, "garage_booth", false)), "LAST_STUDIO")
			local cost = Starter.build(data, ctx, "garage_booth").cost
			local before = data.cash
			T.eq(select(2, Actions.sell(data, "garage_booth", true)), "BUSY")
			T.eq(Actions.sell(data, "garage_booth", false), math.floor(cost / 2))
			T.eq(data.cash, before + math.floor(cost / 2))
			T.eq(data.studios.garage_booth, nil)
			T.truthy(data.studios.garage_booth_2, "the other one keeps its name")
			for _, item in data.inventory.items do
				T.eq(item.spot, nil)
			end
			-- Buying and selling over and over never makes Cash.
			for _ = 1, 5 do
				local start = data.cash
				local built = assert(Starter.build(data, ctx, "garage_booth"))
				assert(Actions.sell(data, built.studioId, false))
				T.truthy(data.cash < start)
			end
		end)
	end)

	T.describe("A better cable (audit C9)", function()
		T.it("takes the place of every plainer one of its kind, in all studios", function()
			local data = Starter.furnished(ctx)
			local room = "garage_booth"
			local function plug(from, fromPort, to, toPort, cableId)
				local result = assert(
					Actions.connect(
						data,
						ctx,
						room,
						{ deviceId = from, portId = fromPort },
						{ deviceId = to, portId = toPort },
						cableId
					)
				)
				T.truthy(result.ok)
			end
			plug("i1", "out", "i2", "in1", "xlr_basic")
			plug("i5", "out", "i2", "in2", "ts_basic")
			data.cash, data.reputation = 1e6, 1000
			local bought = assert(Actions.buy(data, ctx, "unlock_xlr_premium"))
			T.eq(bought.swapped, 1)
			local used = {}
			for _, conn in data.studios[room].connections do
				used[conn.cableId] = (used[conn.cableId] or 0) + 1
			end
			T.eq(used.xlr_premium, 1)
			T.eq(used.xlr_basic, nil)
			T.eq(used.ts_basic, 1, "another plug is another cable")
			T.eq(assert(Actions.buy(data, ctx, "buy_mic_dynamic")).swapped, nil)
		end)
	end)

	T.describe("Actions.setUp", function()
		-- Everything for the first client is bought, nothing is placed yet.
		local function bought()
			local data = Starter.furnished(ctx)
			for _, itemId in ID do
				Actions.unplace(data, ctx, itemId)
			end
			return data
		end

		T.it("places all of the first gear, ready for the cables of the first client", function()
			local data = bought()
			T.eq(Actions.setUp(data, ctx), 5)
			T.truthy(Actions.firstGearPlaced(data, ctx))
			local solo = archetypes[1]
			T.eq(solo.id, "solo_acoustic")
			local graph = Actions.buildGraph(data, ctx, "garage_booth")
			T.eq(AutoPatch.finish(graph, solo, economy.starterCables).kind, "DONE")
		end)

		T.it("leaves what the player placed where it stands", function()
			local data = bought()
			T.truthy(Actions.place(data, ctx, ID.src1, "garage_booth", 12, 14, 45))
			T.eq(Actions.setUp(data, ctx), 4)
			local spot = data.inventory.items[ID.src1].spot
			T.eq(spot.x, 12)
			T.eq(spot.z, 14)
			T.eq(spot.r, 45)
		end)

		T.it("finds room wherever the player put the rest", function()
			local seed = 7
			local function random(n)
				seed = (seed * 48271) % 2147483647
				return seed % n
			end
			local byHand = 0
			for try = 1, 200 do
				local data = bought()
				for _, itemId in { "i1", "i2", "i3", "i4", "i5" } do
					if random(3) > 0 then
						local x, z, turn = 1 + random(23), 1 + random(23), random(24) * 15
						if Actions.place(data, ctx, itemId, "garage_booth", x, z, turn) then
							byHand += 1
						end
					end
				end
				Actions.setUp(data, ctx)
				T.truthy(Actions.firstGearPlaced(data, ctx), "try " .. try)
			end
			T.truthy(byHand > 200, "the player really was in the way: " .. byHand)
		end)

		T.it("a second copy stays in the player's gear", function()
			local data = bought()
			local extra = Inventory.add(data.inventory, "mic_dynamic")
			T.eq(Actions.setUp(data, ctx), 5)
			T.eq(data.inventory.items[ID.src1].spot ~= nil, true, "the first one is used")
			T.eq(data.inventory.items[extra].spot, nil)
		end)

		T.it("does nothing without gear, a second time, or after the first session", function()
			local empty = Schema.template()
			Actions.claim(empty, ctx, 0)
			T.eq(select(2, Actions.setUp(empty, ctx)), "BAD_STATE")
			local data = bought()
			Actions.setUp(data, ctx)
			T.eq(select(2, Actions.setUp(data, ctx)), "BAD_STATE")
			local later = bought()
			later.city.sessions = 1
			T.eq(select(2, Actions.setUp(later, ctx)), "BAD_STATE")
			T.eq(later.inventory.items[ID.src1].spot, nil)
		end)
	end)

	T.describe("Actions.place / unplace", function()
		T.it("places a bought guitar anywhere on the floor, turned any way", function()
			local data = fresh()
			local r = Actions.buy(data, ctx, "buy_guitar_acoustic")
			T.truthy(Actions.place(data, ctx, r.itemId, "garage_booth", 12.34, 13.21, 45))
			local spot = data.inventory.items[r.itemId].spot
			T.eq(spot.studio, "garage_booth")
			T.near(spot.x, 12.35, 1e-6)
			T.near(spot.z, 13.2, 1e-6)
			T.eq(spot.r, 45)
		end)

		T.it("error codes", function()
			local data = fresh()
			local r = Actions.buy(data, ctx, "buy_guitar_acoustic")
			local function err(...)
				return select(2, Actions.place(data, ctx, ...))
			end
			T.eq(err(r.itemId, "practice_room", 12, 14, 0), "STUDIO_LOCKED")
			T.eq(err(r.itemId, "nope", 12, 14, 0), "STUDIO_LOCKED")
			T.eq(err("i999", "garage_booth", 12, 14, 0), "NOT_OWNED")
			T.eq(err(r.itemId, "garage_booth", 6, 14, 0), "OVERLAP", "the mic is there")
			T.eq(err(r.itemId, "garage_booth", 18, 4, 0), "BLOCKS_DOOR")
			T.eq(data.inventory.items[r.itemId].spot, nil, "a refused item stays in the gear")
		end)

		T.it("a spot outside the room is moved inside, never saved as it came", function()
			local data = fresh()
			local r = Actions.buy(data, ctx, "buy_guitar_acoustic")
			T.truthy(Actions.place(data, ctx, r.itemId, "garage_booth", 0, 9, 7))
			local spot = data.inventory.items[r.itemId].spot
			T.truthy(spot.x > 0.6 and spot.z > 0.6)
			T.eq(spot.r, 0)
		end)

		T.it("moving an item keeps its cables in the same studio", function()
			local data = fresh()
			T.truthy(
				Actions.connect(
					data,
					ctx,
					"garage_booth",
					port(data, "src1", "out"),
					port(data, "rack1", "in1"),
					"xlr_basic"
				).ok
			)
			T.truthy(
				Actions.place(data, ctx, ID.src1, "garage_booth", 6.5, 13, 90),
				"may overlap where it stood"
			)
			T.eq(#data.studios.garage_booth.connections, 1)
			T.eq(#Actions.buildGraph(data, ctx, "garage_booth").connections, 1)
		end)

		T.it("moving an item to another studio unplugs it", function()
			local data = fresh()
			Starter.open(data, "practice_room")
			Actions.connect(
				data,
				ctx,
				"garage_booth",
				port(data, "src1", "out"),
				port(data, "rack1", "in1"),
				"xlr_basic"
			)
			T.truthy(Actions.place(data, ctx, ID.src1, "practice_room", 10, 13, 0))
			T.eq(#data.studios.garage_booth.connections, 0)
			T.eq(#Inventory.placedIn(data.inventory, "practice_room"), 1)
			T.eq(#Inventory.placedIn(data.inventory, "garage_booth"), 3)
		end)

		T.it("unplace removes the item's cables in that studio", function()
			local data = fresh()
			local mic, mixerIn = port(data, "src1", "out"), port(data, "rack1", "in1")
			T.truthy(Actions.connect(data, ctx, "garage_booth", mic, mixerIn, "xlr_basic").ok)
			T.eq(#data.studios.garage_booth.connections, 1)
			T.eq(Actions.unplace(data, ctx, ID.src1), "garage_booth")
			T.eq(Actions.unplace(data, ctx, ID.src1), nil, "nothing left to take")
			T.eq(Actions.unplace(data, ctx, "nope"), nil)
			T.eq(#data.studios.garage_booth.connections, 0)
			T.eq(Inventory.count(data.inventory, "mic_dynamic"), 1, "still owned")
		end)
	end)

	T.describe("Actions.connect / buildGraph", function()
		T.it("saves a valid cable and rebuilds it into the graph", function()
			local data = fresh()
			local r = Actions.connect(
				data,
				ctx,
				"garage_booth",
				port(data, "rack1", "in1"),
				port(data, "src1", "out"),
				"xlr_basic"
			)
			T.truthy(r.ok)
			local saved = data.studios.garage_booth.connections[1]
			T.eq(saved.from.deviceId, ID.src1, "stored oriented out -> in")
			local graph = Actions.buildGraph(data, ctx, "garage_booth")
			T.eq(#graph.connections, 1)
		end)

		T.it("rejected connections are not saved", function()
			local data = fresh()
			local r = Actions.connect(
				data,
				ctx,
				"garage_booth",
				port(data, "src1", "out"),
				port(data, "rack1", "in2"),
				"xlr_basic"
			)
			T.falsy(r.ok, "XLR into the Hi-Z jack")
			T.eq(#data.studios.garage_booth.connections, 0)
		end)

		T.it("needs an unlocked cable", function()
			local data = fresh()
			local _, err = Actions.connect(
				data,
				ctx,
				"garage_booth",
				port(data, "src1", "out"),
				port(data, "rack1", "in1"),
				"xlr_premium"
			)
			T.eq(err, "CABLE_LOCKED")
		end)

		T.it("buildGraph drops saved cables that are no longer valid", function()
			local data = fresh()
			table.insert(data.studios.garage_booth.connections, {
				from = { deviceId = "i999", portId = "out" },
				to = port(data, "rack1", "in1"),
				cableId = "xlr_basic",
			})
			Actions.buildGraph(data, ctx, "garage_booth")
			T.eq(#data.studios.garage_booth.connections, 0)
		end)

		T.it("disconnect removes the saved cable", function()
			local data = fresh()
			local mic = port(data, "src1", "out")
			Actions.connect(data, ctx, "garage_booth", mic, port(data, "rack1", "in1"), "xlr_basic")
			T.truthy(Actions.disconnect(data, "garage_booth", mic))
			T.falsy(Actions.disconnect(data, "garage_booth", mic))
			T.eq(#data.studios.garage_booth.connections, 0)
		end)

		T.it("full starter studio reaches the speaker when wired by hand", function()
			local data = fresh()
			local function c(a, b, cable)
				T.truthy(Actions.connect(data, ctx, "garage_booth", a, b, cable).ok)
			end
			c(port(data, "src1", "out"), port(data, "rack1", "in1"), "xlr_basic")
			c(port(data, "rack1", "main_out"), port(data, "out1", "in"), "trs_basic")
			c(port(data, "pwr1", "s1"), port(data, "rack1", "power"), "power_cord")
			c(port(data, "pwr1", "s2"), port(data, "out1", "power"), "power_cord")
			local graph = Actions.buildGraph(data, ctx, "garage_booth")
			T.truthy(Score.traceDevice(graph, ID.src1).complete)
		end)

		T.it("autoPower plugs devices in without saving power cords (K2)", function()
			local data = fresh()
			local autoCtx = table.clone(ctx)
			autoCtx.economy = table.clone(ctx.economy)
			autoCtx.economy.autoPower = true
			Actions.connect(
				data,
				autoCtx,
				"garage_booth",
				port(data, "src1", "out"),
				port(data, "rack1", "in1"),
				"xlr_basic"
			)
			Actions.connect(
				data,
				autoCtx,
				"garage_booth",
				port(data, "rack1", "main_out"),
				port(data, "out1", "in"),
				"trs_basic"
			)
			local graph = Actions.buildGraph(data, autoCtx, "garage_booth")
			T.truthy(Score.traceDevice(graph, ID.src1).complete)
			T.eq(#data.studios.garage_booth.connections, 2, "only signal cables are saved")
		end)
	end)

	T.describe("Actions.settle", function()
		local SOLO = {
			id = "solo",
			displayName = "Solo",
			items = { { defId = "mic_dynamic", weight = 2 }, { defId = "guitar_acoustic", weight = 1 } },
			targetSignal = 50,
			environmentTarget = 2,
			basePay = 40,
			sessionSeconds = 45,
			minReputation = 0,
		}
		local function evaluation(score, micDone, guitarDone)
			return {
				signalScore = score,
				items = {
					{ defId = "mic_dynamic", weight = 2, deviceId = "m", path = { complete = micDone } },
					{
						defId = "guitar_acoustic",
						weight = 1,
						deviceId = "g",
						path = { complete = guitarDone },
					},
				},
			}
		end

		T.it("a perfect session pays the bonus and adds reputation", function()
			local data = fresh()
			local cash = data.cash
			local s = Actions.settle(data, ctx, SOLO, evaluation(60, true, true), 2)
			T.eq(s.tier, "bonus")
			T.eq(s.pay, 60, "40 * 1.5")
			T.eq(data.cash, cash + 60)
			T.eq(data.reputation, 3)
			T.eq(data.stats.sessions, 1)
			T.eq(data.stats.revenue, 60)
		end)

		T.it(
			"big bands bring more reputation, special ones by their grade, and a bad session costs the same",
			function()
				local Bands = require("../src/shared/clients/Bands")
				local Fame = require("../src/shared/clients/Fame")
				local bands = require("../src/shared/config/bands")
				local usual = economy.reputation.bonus
				T.eq(Fame.of(Bands.directory.garage_duo, "bonus", economy), usual, "two are not a big band")
				local before = usual + economy.bigBand.more
				for _, id in { "punk_trio", "cover_band", "metal_four", "jazz_quartet", "pop_group" } do
					T.eq(Fame.of(Bands.directory[id], "bonus", economy), before, id)
					T.eq(Fame.of(Bands.directory[id], "poor", economy), economy.reputation.poor, id)
				end
				for _, grade in bands.grades do
					for _, band in Bands.list do
						if Bands.gradeOf(band.id) == grade then
							local great, good =
								Fame.of(band, "bonus", economy), Fame.of(band, "normal", economy)
							T.eq(great, usual + grade.reputation, band.id)
							T.truthy(
								great >= before and good >= economy.reputation.normal and good < great,
								band.id
							)
							T.eq(Fame.of(band, "poor", economy), economy.reputation.poor, band.id)
						end
					end
					T.truthy(
						usual + grade.reputation > before,
						grade.id .. " brings more than the grade below"
					)
					before = usual + grade.reputation
				end
				local data = fresh()
				local s =
					Actions.settle(data, ctx, Bands.directory.willow_bench, evaluation(100, true, true), 10)
				T.eq(s.tier, "bonus")
				T.eq(data.reputation, Fame.of(Bands.directory.willow_bench, "bonus", economy))
			end
		)

		T.it("a poor session pays less and never drops reputation below 0", function()
			local data = fresh()
			local s = Actions.settle(data, ctx, SOLO, evaluation(0, false, false), 0)
			T.eq(s.tier, "poor")
			T.eq(s.pay, 20, "40 * 0.5")
			T.eq(data.reputation, 0)
			T.eq(s.reputationDelta, 0, "the message must not claim a loss that did not happen")
			data.reputation = 5
			T.eq(Actions.settle(data, ctx, SOLO, evaluation(0, false, false), 0).reputationDelta, -2)
			T.eq(data.reputation, 3)
		end)

		T.it("isReady needs every device to reach the output", function()
			T.truthy(Actions.isReady(evaluation(60, true, true)))
			T.falsy(Actions.isReady(evaluation(60, true, false)))
			T.falsy(Actions.isReady({ signalScore = 0, items = {} }))
			T.falsy(Actions.isReady({ signalScore = 0, items = { { defId = "mic_dynamic", weight = 1 } } }))
		end)

		T.it("placedDefs lists what a studio holds", function()
			local data = fresh()
			local defs = Actions.placedDefs(data, "garage_booth")
			table.sort(defs)
			T.eq(table.concat(defs, ","), "mic_dynamic,mixer_2ch,power_strip_4,speaker_small")
		end)
	end)

	T.describe("Actions.servable", function()
		local function names(set)
			local list = {}
			for id in set do
				table.insert(list, id)
			end
			table.sort(list)
			return table.concat(list, ",")
		end

		-- Garage: all for a soloist. Practice Room: all for a garage duo.
		local function twoStudios()
			local data = fresh()
			data.cash, data.reputation = 1e5, 100
			T.truthy(Starter.build(data, ctx, "practice_room"))
			local guitar = Actions.buy(data, ctx, "buy_guitar_acoustic")
			T.truthy(Actions.place(data, ctx, guitar.itemId, "garage_booth", 12, 14, 0))
			local gear =
				{ "mic_dynamic", "guitar_basic", "amp_basic", "mixer_4ch", "speaker_small", "power_strip_4" }
			for i, defId in gear do
				local r = Actions.buy(data, ctx, "buy_" .. defId)
				local x, z = 5 + (i - 1) % 3 * 9, if i > 3 then 20 else 12
				T.truthy(Actions.place(data, ctx, r.itemId, "practice_room", x, z, 0), defId)
			end
			return data
		end

		T.it("what the free studios can take", function()
			local data = twoStudios()
			T.eq(names(Actions.servable(data, archetypes, {})), "garage_duo,solo_acoustic")
			T.eq(names(Actions.servable(data, archetypes, { practice_room = true })), "solo_acoustic")
			T.eq(names(Actions.servable(data, archetypes, { garage_booth = true })), "garage_duo")
		end)

		T.it("any studio, if all of them are taken", function()
			local all = { garage_booth = true, practice_room = true }
			T.eq(names(Actions.servable(twoStudios(), archetypes, all)), "garage_duo,solo_acoustic")
		end)

		T.it("nothing without gear", function()
			T.eq(names(Actions.servable(Schema.template(), archetypes, {})), "")
		end)
	end)

	T.describe("Actions.comfort", function()
		T.it("sums decor placed in the studio", function()
			local data = fresh()
			data.cash = 500
			data.reputation = 2
			local poster = Actions.buy(data, ctx, "buy_poster_band")
			local rug = Actions.buy(data, ctx, "buy_rug_round")
			T.truthy(Actions.place(data, ctx, poster.itemId, "garage_booth", 2, 8, 0))
			T.truthy(Actions.place(data, ctx, rug.itemId, "garage_booth", 7, 14, 0), "under the mic")
			T.eq(Actions.comfort(data, ctx, "garage_booth"), 3)
		end)
	end)
end
