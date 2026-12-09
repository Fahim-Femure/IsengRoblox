local Inventory = require("../src/shared/studio/Inventory")
local Schema = require("../src/shared/save/Schema")
local economy = require("../src/shared/config/economy")

return function(T)
	T.describe("Schema.template", function()
		T.it("fresh player: version, starting cash, starter kit placed, starter cables", function()
			local d = Schema.template()
			T.eq(d.version, Schema.CURRENT_VERSION)
			T.eq(d.cash, economy.startingCash)
			T.truthy(d.studios.garage_booth.unlocked)
			T.eq(#Inventory.placedIn(d.inventory, "garage_booth"), #economy.starterKit)
			for _, id in economy.starterCables do
				T.truthy(d.cables[id], id)
			end
		end)
		T.it("each template is a separate table", function()
			local a, b = Schema.template(), Schema.template()
			a.cash = 1
			T.eq(b.cash, economy.startingCash)
		end)
	end)

	T.describe("Schema.migrate", function()
		T.it("nil or non-table becomes a fresh template", function()
			for _, raw in { nil, 5, "x", true } do
				local d = Schema.migrate(raw)
				T.truthy(d)
				T.eq(d.cash, economy.startingCash)
			end
		end)

		T.it("valid current data survives a round trip unchanged", function()
			local d = Schema.template()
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
			T.eq(#Inventory.placedIn(m.inventory, "garage_booth"), #economy.starterKit)
		end)

		T.it("v0 shape migrates to v1", function()
			local m = Schema.migrate({ money = 500, rep = 4 })
			T.eq(m.version, 1)
			T.eq(m.cash, 500)
			T.eq(m.reputation, 4)
		end)

		T.it("refuses data from a newer version (no downgrade overwrite)", function()
			local m, err = Schema.migrate({ version = 99, cash = 5 })
			T.eq(m, nil)
			T.eq(err, "FUTURE_VERSION")
		end)

		T.it("corrupted numbers are normalised", function()
			local m = Schema.migrate({
				version = 1,
				cash = 0 / 0,
				reputation = -50,
				stats = { revenue = math.huge },
			})
			T.eq(m.cash, economy.startingCash, "NaN cash -> default")
			T.eq(m.reputation, 0, "negative reputation -> 0")
			T.truthy(m.stats.revenue < math.huge, "infinite revenue clamped")
		end)

		T.it("unknown fields are dropped", function()
			local m = Schema.migrate({ version = 1, cash = 10, hacked = true })
			T.eq((m :: any).hacked, nil)
		end)

		T.it("Garage Booth is always unlocked", function()
			local m = Schema.migrate({ version = 1, studios = { garage_booth = { unlocked = false } } })
			T.truthy(m.studios.garage_booth.unlocked)
		end)

		T.it("inventory: nextId moves above existing ids; broken slots are repaired", function()
			local m = Schema.migrate({
				version = 1,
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
			local m = Schema.migrate({ version = 1, cables = { xlr_premium = true, ts_premium = "yes" } })
			T.truthy(m.cables.xlr_premium)
			T.eq(m.cables.ts_premium, nil)
		end)
	end)
end
