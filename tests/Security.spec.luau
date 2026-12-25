-- Hostile input (PLAN_M1 step 6): remote validators, the rate limit, and the game actions under
-- wrong ids, repeats and random spam. No sequence may create Cash or corrupt the save.
local Actions = require("../src/shared/game/Actions")
local Guard = require("../src/server/lib/Guard")
local Inventory = require("../src/shared/studio/Inventory")
local Layout = require("../src/shared/studio/Layout")
local Schema = require("../src/shared/save/Schema")
local Session = require("../src/shared/clients/Session")
local Site = require("../src/shared/plot/Site")
local Starter = require("./lib/Starter")
local Studios = require("../src/shared/studio/Studios")
local TokenBucket = require("../src/server/lib/TokenBucket")
local archetypes = require("../src/shared/config/archetypes")

local ctx = Actions.context()
local NAN = 0 / 0

return function(T)
	T.describe("Guard", function()
		T.it("id accepts short identifiers only", function()
			T.eq(Guard.id("garage_booth"), "garage_booth")
			T.eq(Guard.id(string.rep("a", 32)), string.rep("a", 32))
			local bad = {
				"",
				string.rep("a", 33),
				"a b",
				"a/b",
				"a" .. string.char(0) .. "b",
				"../x",
				"é",
				1,
				NAN,
				true,
				{},
				print,
			}
			for _, value in bad do
				T.eq(Guard.id(value), nil, tostring(value))
			end
			T.eq(Guard.id(nil), nil)
		end)

		T.it("number: finite and in range, fractions allowed", function()
			T.eq(Guard.number(3.25, 0, 10), 3.25)
			for _, value in { -0.01, 10.01, 0 / 0, math.huge, -math.huge, "3", true, {} } :: { any } do
				T.eq(Guard.number(value, 0, 10), nil, tostring(value))
			end
			T.eq(Guard.number(nil, 0, 10), nil)
		end)

		T.it("int accepts whole numbers in range only", function()
			T.eq(Guard.int(1, 1, 10), 1)
			T.eq(Guard.int(10, 1, 10), 10)
			for _, value in { 0, 11, -1, 1.5, NAN, math.huge, -math.huge, "1", {}, true } do
				T.eq(Guard.int(value, 1, 10), nil, tostring(value))
			end
			T.eq(Guard.int(nil, 1, 10), nil)
		end)
	end)

	T.describe("TokenBucket", function()
		T.it("spam gets the burst, then only the refill rate", function()
			local bucket = TokenBucket.new(6, 0)
			local allowed = 0
			for i = 1, 1000 do -- 1000 calls spread over one second
				if TokenBucket.take(bucket, i / 1000, 3, 6) then
					allowed += 1
				end
			end
			T.truthy(allowed >= 8 and allowed <= 9, "6 burst + 3 per second, got " .. allowed)
		end)

		T.it("a long pause refills to the burst, not beyond", function()
			local bucket = TokenBucket.new(2, 0)
			local allowed = 0
			for _ = 1, 10 do
				if TokenBucket.take(bucket, 1000, 3, 2) then
					allowed += 1
				end
			end
			T.eq(allowed, 2)
		end)
	end)

	T.describe("Starting Cash", function()
		T.it("is handed out once, however often a plot is claimed", function()
			local data = Schema.template()
			T.eq(Actions.claim(data, ctx, 2), ctx.economy.startingCash)
			T.eq(data.plot, 2)
			T.eq(Actions.claim(data, ctx, 4), 0)
			T.eq(data.plot, 4)
			T.eq(data.cash, ctx.economy.startingCash)
			T.eq(Actions.claim(Schema.migrate(data), ctx, 1), 0, "nor after a reload")
		end)

		T.it("buys all of the first gear", function()
			local data = Starter.furnished(ctx)
			T.truthy(data.cash >= 0)
			T.eq(next(Actions.neededGear(data, ctx)), nil)
			T.truthy(Actions.firstGearPlaced(data, ctx))
		end)
	end)

	T.describe("First gear", function()
		local function claimed()
			local data = Schema.template()
			Actions.claim(data, ctx, 0)
			return data
		end

		T.it("several of what the first client needs do not eat the Cash for the rest", function()
			local data = Schema.template()
			Actions.claim(data, ctx, 0)
			local before = data.cash
			T.eq(select(2, Actions.buy(data, ctx, "buy_mic_dynamic", 3)), "SAVE_FOR_FIRST_CLIENT")
			T.eq(data.cash, before, "nothing was paid")
			T.eq(next(data.inventory.items), nil, "and nothing was handed out")
			T.truthy(Actions.buy(data, ctx, "buy_mic_dynamic", 1))
		end)

		T.it("purchases that would leave too little for the first gear are refused", function()
			local data = claimed()
			T.truthy(Actions.buy(data, ctx, "buy_mic_dynamic"))
			local before = data.cash
			local _, err = Actions.buy(data, ctx, "buy_mic_dynamic") -- a second mic
			T.eq(err, "SAVE_FOR_FIRST_CLIENT")
			T.eq(data.cash, before)
			T.truthy(Actions.buy(data, ctx, "buy_poster_band"), "a poster still leaves enough")
			T.eq(select(2, Actions.buy(data, ctx, "buy_poster_band")), "SAVE_FOR_FIRST_CLIENT")
			for _, id in { "buy_mixer_2ch", "buy_guitar_acoustic", "buy_speaker_small", "buy_power_strip_4" } do
				T.truthy(Actions.buy(data, ctx, id), id .. " can always be bought")
			end
		end)

		T.it("the rule ends once the gear is owned or a session is done", function()
			local owned = Starter.furnished(ctx)
			owned.cash = 70
			T.truthy(Actions.buy(owned, ctx, "buy_mic_dynamic"))
			local played = claimed()
			played.city.sessions = 1
			played.cash = 60
			T.truthy(Actions.buy(played, ctx, "buy_mic_dynamic"))
		end)

		T.it("gear in the inventory does not count as placed", function()
			local data = Starter.furnished(ctx)
			Actions.unplace(data, ctx, "i5")
			T.falsy(Actions.firstGearPlaced(data, ctx))
		end)
	end)

	T.describe("Hostile action sequences", function()
		T.it("a session settles once however often it is polled or restarted", function()
			local s = Session.new(1, "solo_acoustic", "garage_booth")
			Session.seat(s)
			T.truthy(Session.start(s, 0, 45))
			T.falsy(Session.start(s, 40, 45), "restart does not move the end time")
			local paid = 0
			for now = 0, 200 do
				if Session.finish(s, now) then
					paid += 1
				end
				Session.start(s, now, 45)
			end
			T.eq(paid, 1)
		end)

		T.it("random spam never creates Cash, loses items or breaks a layout", function()
			local shopIds, itemIds = { "nope", "__index" }, { "i0", "i999", "nope" }
			for id in ctx.shop do
				table.insert(shopIds, id)
			end
			table.sort(shopIds)
			for i = 1, 20 do
				table.insert(itemIds, "i" .. i)
			end
			local actions = {
				"buy",
				"build",
				"relocate",
				"sell",
				"place",
				"place",
				"unplace",
				"connect",
				"connect",
				"disconnect",
				"settle",
			}
			local studioIds =
				{ "garage_booth", "practice_room", "garage_booth_2", "garage_booth_999999", "nope" }
			local land = { -1e9, -3, 0, 24, 40, 61.7, 96, 130, 200, 262, 300, 1e9, 0 / 0, math.huge }
			local places = { -1e9, -3, 0, 2, 5.5, 9, 12.05, 15, 18, 21, 24, 1e9 }
			local turns = { 0, 45, 90, 172, 270, 360 }
			local portIds = { "out", "in", "in1", "in2", "main_out", "power", "s1", "s2", "nope" }
			local cableIds = { "xlr_basic", "ts_basic", "trs_basic", "power_cord", "xlr_premium", "nope" }
			-- Starter.furnished: i1 mic, i2 mixer, i3 speaker, i4 power strip.
			local realCables = {
				{ "i1", "out", "i2", "in1", "xlr_basic" },
				{ "i2", "main_out", "i3", "in", "trs_basic" },
				{ "i4", "s1", "i2", "power", "power_cord" },
			}
			local hits = { buy = 0, place = 0, connect = 0, build = 0, relocate = 0, sell = 0 }

			for seed = 1, 20 do
				local state = seed
				local function pick(list)
					state = (state * 48271) % 2147483647
					return list[state % #list + 1]
				end
				local data = Starter.furnished(ctx)
				data.cash, data.reputation = 9000, 20
				local start, spent, bought = data.cash, 0, 0
				for _ = 1, 400 do
					local action = pick(actions)
					if action == "buy" then
						local before = data.cash
						local r = Actions.buy(data, ctx, pick(shopIds))
						if r then
							T.truthy(r.cost > 0)
							spent += r.cost
							bought += if r.itemId then 1 else 0
							hits.buy += 1
						else
							T.eq(data.cash, before, "a refused purchase is free")
						end
					elseif action == "build" or action == "relocate" or action == "sell" then
						local studioId = pick(studioIds)
						local spot = { x = pick(land), z = pick(land), r = pick(turns) }
						local cash = data.cash
						if action == "build" then
							local r = Actions.build(data, ctx, studioId, spot)
							spent += if r then r.cost else 0
							hits.build += if r then 1 else 0
						elseif action == "relocate" then
							hits.relocate += if Actions.relocate(data, studioId, spot, false) then 1 else 0
						else
							local value = Actions.sell(data, studioId, false)
							spent -= value or 0
							hits.sell += if value then 1 else 0
						end
						T.truthy(data.cash <= cash or action == "sell", "only selling brings Cash")
					elseif action == "place" then
						if
							Actions.place(
								data,
								ctx,
								pick(itemIds),
								pick(studioIds),
								pick(places),
								pick(places),
								pick(turns)
							)
						then
							hits.place += 1
						end
					elseif action == "unplace" then
						Actions.unplace(data, ctx, pick(itemIds))
					elseif action == "connect" then
						local a = { deviceId = pick(itemIds), portId = pick(portIds) }
						local b = { deviceId = pick(itemIds), portId = pick(portIds) }
						local studio, cable = pick(studioIds), pick(cableIds)
						if pick({ true, false }) then
							-- Pure noise almost never fits a plug: half the tries use a real pair.
							local real = pick(realCables)
							studio, cable = "garage_booth", real[5]
							a = { deviceId = real[1], portId = real[2] }
							b = { deviceId = real[3], portId = real[4] }
						end
						local r = Actions.connect(data, ctx, studio, a, b, cable)
						if r and r.ok then
							hits.connect += 1
						end
					elseif action == "disconnect" then
						local ref = { deviceId = pick(itemIds), portId = pick(portIds) }
						Actions.disconnect(data, pick(studioIds), ref)
					else
						Actions.settle(data, ctx, archetypes[1], { signalScore = 0, items = {} }, 0)
					end
					T.truthy(data.cash >= 0, "Cash never goes negative")
				end
				T.eq(data.cash, start + data.stats.revenue - spent, "Cash = start + earned - spent")
				local count = 0
				for _ in data.inventory.items do
					count += 1
				end
				T.eq(count, Starter.ITEMS + bought, "first gear + purchases, nothing duplicated or lost")
				local sites = Site.list(data.studios)
				T.truthy(#sites >= 1, "never without a studio")
				for index, site in sites do
					local others = table.clone(sites)
					table.remove(others, index)
					T.truthy(Site.check(site.id, site, others), site.id .. " stands where it may")
				end
				for _, studio in Studios.owned(data.studios) do
					local placed = Inventory.placedIn(data.inventory, studio.id)
					for index, item in placed do
						local others = table.clone(placed)
						table.remove(others, index)
						T.truthy(
							Layout.check(studio, item.defId, item.spot, others),
							"every spot obeys the rules"
						)
					end
				end
				T.eq(Schema.migrate(data).cash, data.cash, "the save survives a reload")
			end
			-- The spam must also get through sometimes, or the checks above prove nothing.
			T.truthy(hits.buy > 0 and hits.place > 0, "some actions succeed")
			T.truthy(hits.connect > 0, "some cables connect")
			T.truthy(hits.build > 0 and hits.relocate > 0 and hits.sell > 0, "some studios are built")
		end)
	end)
end
