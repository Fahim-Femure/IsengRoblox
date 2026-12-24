local Actions = require("../src/shared/game/Actions")
local Inventory = require("../src/shared/studio/Inventory")
local Schema = require("../src/shared/save/Schema")
local Starter = require("./lib/Starter")
local economy = require("../src/shared/config/economy")

return function(T)
	T.describe("Schema.template", function()
		T.it("fresh player: no plot, no Cash, an empty booth, starter cables", function()
			local d = Schema.template()
			T.eq(d.version, Schema.CURRENT_VERSION)
			T.eq(d.plot, nil)
			T.eq(d.cash, 0, "the starting Cash comes with the plot")
			T.eq(d.funded, false)
			T.truthy(d.studios.garage_booth.unlocked)
			T.eq(next(d.inventory.items), nil)
			for _, id in economy.starterCables do
				T.truthy(d.cables[id], id)
			end
		end)
		T.it("each template is a separate table", function()
			local a, b = Schema.template(), Schema.template()
			a.cash = 1
			T.eq(b.cash, 0)
		end)
	end)

	T.describe("Schema.migrate", function()
		T.it("nil or non-table becomes a fresh template", function()
			for _, raw in { nil, 5, "x", true } do
				local d = Schema.migrate(raw)
				T.truthy(d)
				T.eq(d.cash, 0)
				T.eq(d.funded, false)
			end
		end)

		T.it("valid current data survives a round trip unchanged", function()
			local d = Starter.furnished(Actions.context())
			d.plot = 3
			d.cash = 1234
			d.reputation = 7
			d.cables.xlr_premium = true
			d.tutorial.acks.welcome = true
			d.stats.sessions = 3
			local m = Schema.migrate(d)
			T.eq(m.cash, 1234)
			T.eq(m.reputation, 7)
			T.truthy(m.cables.xlr_premium)
			T.truthy(m.tutorial.acks.welcome)
			T.eq(m.stats.sessions, 3)
			T.eq(#Inventory.placedIn(m.inventory, "garage_booth"), Starter.ITEMS)
			T.eq(m.plot, 3)
			T.eq(m.funded, true, "the starting Cash is not handed out twice")
		end)

		T.it("v0 shape migrates to the current version", function()
			local m = Schema.migrate({ money = 500, rep = 4 })
			T.eq(m.version, Schema.CURRENT_VERSION)
			T.eq(m.cash, 500)
			T.eq(m.reputation, 4)
		end)

		local function v1(sessions, done)
			return {
				version = 1,
				cash = 77,
				reputation = 1,
				studios = { garage_booth = { unlocked = true, connections = {} } },
				inventory = {
					items = { i1 = { defId = "mic_dynamic", slot = "garage_booth/src1" } },
					slots = { ["garage_booth/src1"] = "i1" },
					nextId = 2,
				},
				tutorial = { acks = { welcome = true }, done = done },
				stats = { sessions = sessions },
			}
		end

		T.it("v1: whoever finished a session keeps everything and gets no second start", function()
			local m = Schema.migrate(v1(2, true))
			T.eq(m.version, Schema.CURRENT_VERSION)
			T.eq(m.cash, 77)
			T.eq(m.inventory.items.i1.defId, "mic_dynamic")
			T.eq(m.funded, true)
			T.eq(m.plot, nil, "they still choose a plot")
			T.truthy(m.tutorial.done)
		end)

		T.it("v1: whoever never finished a session starts over with the new opening", function()
			local m = Schema.migrate(v1(0, false))
			T.eq(m.cash, 0)
			T.eq(next(m.inventory.items), nil)
			T.eq(m.funded, false)
			T.eq(m.tutorial.acks.welcome, nil)
		end)

		T.it("a save that lost its gear gets the starting Cash again", function()
			local d = Starter.furnished(Actions.context())
			d.inventory = nil
			T.eq(Schema.migrate(d).funded, false)
		end)

		T.it("refuses data from a newer version (no downgrade overwrite)", function()
			local m, err = Schema.migrate({ version = 99, cash = 5 })
			T.eq(m, nil)
			T.eq(err, "FUTURE_VERSION")
		end)

		T.it("corrupted numbers are normalised", function()
			local m = Schema.migrate({
				version = 2,
				cash = 0 / 0,
				reputation = -50,
				stats = { revenue = math.huge },
				plot = -4,
			})
			T.eq(m.cash, 0, "NaN cash -> 0")
			T.eq(m.plot, nil, "no such plot")
			T.eq(m.reputation, 0, "negative reputation -> 0")
			T.truthy(m.stats.revenue < math.huge, "infinite revenue clamped")
		end)

		T.it("unknown fields are dropped", function()
			local m = Schema.migrate({ version = 2, cash = 10, hacked = true })
			T.eq((m :: any).hacked, nil)
		end)

		T.it("Garage Booth is always unlocked", function()
			local m = Schema.migrate({ version = 2, studios = { garage_booth = { unlocked = false } } })
			T.truthy(m.studios.garage_booth.unlocked)
		end)

		T.it("inventory: nextId moves above existing ids; broken slots are repaired", function()
			local m = Schema.migrate({
				version = 2,
				inventory = {
					items = { i7 = { defId = "mic_dynamic", slot = "garage_booth/src1" }, bad = 5 },
					slots = { ["garage_booth/src1"] = "i7", ["garage_booth/src2"] = "i404" },
					nextId = 2,
				},
			})
			T.eq(m.inventory.nextId, 8)
			T.eq(m.inventory.slots["garage_booth/src2"], nil)
			T.eq(m.inventory.items.bad, nil)
			local newId = Inventory.add(m.inventory, "mic_dynamic")
			T.eq(newId, "i8", "never reuses an existing id")
		end)

		T.it("cables only accept true values", function()
			local m = Schema.migrate({ version = 2, cables = { xlr_premium = true, ts_premium = "yes" } })
			T.truthy(m.cables.xlr_premium)
			T.eq(m.cables.ts_premium, nil)
		end)
	end)
end
