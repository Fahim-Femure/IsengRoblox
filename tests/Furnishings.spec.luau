-- The twelve pieces of decor made of parts (D72): their models, where they may be, and that they leave the pay alone.
local roblox = require("@lune/roblox")

local Actions = require("../src/shared/game/Actions")
local Arrange = require("../src/shared/studio/Arrange")
local Comfort = require("../src/shared/studio/Comfort")
local Inventory = require("../src/shared/studio/Inventory")
local Layout = require("../src/shared/studio/Layout")
local Offline = require("./lib/Offline")
local Satisfaction = require("../src/shared/clients/Satisfaction")
local Schema = require("../src/shared/save/Schema")
local Stock = require("../src/shared/studio/Stock")
local Store = require("../src/shared/store/Store")
local Studios = require("../src/shared/studio/Studios")
local archetypes = require("../src/shared/config/archetypes")
local furnishings = require("../src/shared/config/furnishings")
local visuals = require("../src/shared/config/deviceVisuals")

local ctx = Actions.context()
local MOST_PARTS = 80

return function(T)
	T.describe("Furnishings", function()
		T.it(
			"twelve, each dearer than the one before and later to be had, in the store and in the inventory",
			function()
				T.eq(#furnishings.list, 12)
				local price, reputation, names = 0, -1, {}
				for _, item in furnishings.list do
					T.truthy(item.price > price and item.minReputation > reputation, item.id)
					price, reputation = item.price, item.minReputation
					T.falsy(names[item.name], item.name)
					names[item.name] = true
					T.eq(ctx.shop["buy_" .. item.id].kind, "decor")
					T.eq(Stock.sectionOf(item.id), "decor")
					T.eq(Stock.nameOf(item.id), item.name)
					T.eq(Comfort.of({ item.id }), item.comfort)
					local shown = Store.byRef(item.id)
					T.eq(Store.sectionOf(shown.id).id, "decor")
					T.eq(Store.gain(shown), "+" .. item.comfort .. " Comfort")
				end
			end
		)

		T.it("there is something new for every studio", function()
			local perStage = {}
			for _, item in furnishings.list do
				for i, bounds in { { 0, 12 }, { 12, 150 }, { 150, 550 }, { 550, 1500 } } do
					if item.minReputation >= bounds[1] and item.minReputation < bounds[2] then
						perStage[i] = (perStage[i] or 0) + 1
					end
				end
			end
			for i = 1, 4 do
				T.truthy((perStage[i] or 0) >= 2, "stage " .. i)
			end
		end)

		T.it("more comfort than a client asks for changes nothing", function()
			local heard = { signalScore = 100, items = { { weight = 1, path = { complete = true } } } }
			for _, archetype in archetypes do
				local most = archetype.environmentTarget
				local enough = Satisfaction.evaluate(heard, archetype, most, ctx.economy).satisfaction
				T.eq(
					Satisfaction.evaluate(heard, archetype, most + 50, ctx.economy).satisfaction,
					enough,
					archetype.id
				)
			end
		end)
	end)

	T.describe("Their models", function()
		local env = Offline.new({})
		local Instruments = env.require("shared/ui/Instruments")

		T.it("are there, as large as config says, without light and with few parts", function()
			for _, item in furnishings.list do
				local shapes = Instruments.shapes(item.id)
				T.truthy(#shapes >= 12 and #shapes <= MOST_PARTS, item.id .. ": " .. #shapes)
				local low, size = math.huge, item.size
				for _, s in shapes do
					T.truthy(s.material ~= roblox.Enum.Material.Neon, item.id)
					local p = s.cf.Position
					low = math.min(low, p.Y)
					T.truthy(math.abs(p.X) <= size[1] / 2 + 0.05, item.id .. " x " .. p.X)
					T.truthy(p.Y <= size[2] + 0.05, item.id .. " y " .. p.Y)
					T.truthy(math.abs(p.Z) <= size[3] / 2 + 0.05, item.id .. " z " .. p.Z)
				end
				T.truthy(low > -0.25, item.id .. " " .. low)
			end
		end)

		T.it("a rug lies flat: no long part of it leans", function()
			for _, item in furnishings.list do
				if item.flat then
					for _, s in Instruments.shapes(item.id) do
						for _, axis in { s.cf.XVector, s.cf.YVector, s.cf.ZVector } do
							local up = math.abs(axis.Y)
							T.truthy(up < 0.003 or up > 0.9999, item.id .. " leans: " .. up)
						end
					end
				end
			end
		end)
	end)

	T.describe("Their place in a studio", function()
		T.it("what hangs is against a wall, its back in it and its front in the room", function()
			for _, kind in Studios.types do
				for _, item in furnishings.list do
					if item.hangs then
						for _, wish in { { 0, 15 }, { kind.size[1], 15 }, { kind.size[1] / 2, kind.size[2] } } do
							local spot = Layout.fit(kind, item.id, { x = wish[1], z = wish[2], r = 0 })
							local away = if spot.r == 90
								then spot.x
								elseif spot.r == 270 then kind.size[1] - spot.x
								else kind.size[2] - spot.z
							local front = away + item.size[3] / 2
							T.truthy(front > Layout.WALL + 0.04, item.id .. " is in the wall")
							T.truthy(away - item.size[3] / 2 < 0.75, item.id .. " floats " .. away)
							T.truthy(Layout.check(kind, item.id, spot, {}), item.id)
						end
						T.truthy(item.hangs + item.size[2] < 14, item.id .. " is under the ceiling")
					end
				end
			end
		end)

		T.it("all twelve find room beside a full band, and leave the door free", function()
			for _, kindId in { "band_room", "pro_studio" } do
				local studio = Studios.def(kindId)
				local placed = {}
				local list = {
					"drum_kit",
					"bass",
					"guitar_basic",
					"guitar_basic",
					"mic_dynamic",
					"amp_basic",
					"amp_basic",
					"mixer_8ch",
					"speaker_small",
					"power_strip_6",
				}
				for _, item in furnishings.list do
					table.insert(list, item.id)
				end
				for _, defId in list do
					local spot = Layout.nearest(studio, defId, { x = 25, z = 25, r = 0 }, placed)
					T.truthy(spot, defId .. " in " .. kindId)
					table.insert(placed, { defId = defId, spot = spot })
				end
			end
			T.eq(Arrange.kindOf("decor_sofa"), "lamp")
			T.eq(Arrange.kindOf("decor_pick"), "rug")
			T.eq(Arrange.kindOf("decor_shelf"), "wall")
		end)

		T.it("is saved and comes back where it was", function()
			local data = Schema.template()
			Actions.claim(data, ctx, 1)
			local built = Actions.build(data, ctx, "garage_booth", { x = 180, z = 60, r = 0 })
			T.truthy(built)
			data.cash, data.reputation, data.city.sessions = 1e9, 2000, 5
			for _, item in furnishings.list do
				local bought = assert(Actions.buy(data, ctx, "buy_" .. item.id))
				local others = Inventory.placedIn(data.inventory, "garage_booth")
				local wish = { x = 9, z = 20, r = 0 }
				local spot = Layout.nearest(ctx.studios.garage_booth, item.id, wish, others)
				T.truthy(spot, item.id .. " has room in the smallest studio")
				Actions.place(data, ctx, bought.itemId, "garage_booth", spot.x, spot.z, spot.r)
			end
			local before, after = 0, 0
			local loaded = Schema.migrate(data)
			for id, item in data.inventory.items do
				before += if item.spot then 1 else 0
				after += if loaded.inventory.items[id].spot then 1 else 0
			end
			T.eq(before, 12)
			T.eq(after, before)
			T.truthy(visuals.decor_sofa.made)
		end)
	end)
end
