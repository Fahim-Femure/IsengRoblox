-- The Cash shown for a waiting client next to what the session pays.
local Actions = require("../src/shared/game/Actions")
local Bands = require("../src/shared/clients/Bands")
local Quote = require("../src/shared/clients/Quote")
local Starter = require("./lib/Starter")

local ctx = Actions.context()

return function(T)
	T.describe("Quote.cash", function()
		local archetype = Bands.directory.solo_acoustic

		local function quote(data, perks)
			return Quote.cash(archetype, ctx.economy, data.city, perks or {}, data.boosts)
		end

		T.it("lies between the worst and the best session", function()
			local data = Starter.furnished(ctx)
			local mult = ctx.economy.satisfactionMult
			T.truthy(quote(data) > archetype.basePay * mult.min)
			T.truthy(quote(data) <= archetype.basePay * mult.max)
		end)

		T.it("counts bonuses, passes and boosts in", function()
			local data = Starter.furnished(ctx)
			local plain = quote(data)
			T.truthy(quote(data, { cash2x = true }) > plain, "pass")
			data.boosts.boost = 60
			T.truthy(quote(data) > plain, "boost")
			data.boosts = {}
			data.city.bonuses = { pay = 2 }
			T.truthy(quote(data) > plain, "bonus")
		end)
	end)
end
