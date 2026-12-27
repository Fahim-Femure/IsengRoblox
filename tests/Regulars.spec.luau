-- Clients who come back (GDD 4.3).
local Actions = require("../src/shared/game/Actions")
local Bands = require("../src/shared/clients/Bands")
local Quote = require("../src/shared/clients/Quote")
local Regulars = require("../src/shared/clients/Regulars")
local Schema = require("../src/shared/save/Schema")
local config = require("../src/shared/config/regulars")

local ctx = Actions.context()
local SOLO = Bands.directory.solo_acoustic
local LIST = { "c01", "c02", "c03", "c04" }

local function heard()
	return {
		signalScore = 100,
		items = { { weight = 1, path = { complete = true } } },
	}
end

return function(T)
	T.describe("Regulars", function()
		T.it("a stranger becomes a regular, then a friend, then a superfan", function()
			local state, risen = Regulars.new(), {}
			for i = 1, config.levels[3].visits do
				local rank = Regulars.note(state, "c01")
				if rank then
					table.insert(risen, i .. ":" .. rank)
				end
			end
			T.eq(table.concat(risen, " "), "3:1 8:2 20:3")
			T.eq(Regulars.pay(Regulars.rank(state, "c01")), 0.3)
			T.eq(Regulars.pay(Regulars.rank(state, "c02")), 0)
			T.eq(Regulars.rank(state, nil), 0)
			T.eq(Regulars.count(state), 1)
		end)

		T.it("each level takes more visits and pays more", function()
			for i = 2, #config.levels do
				T.truthy(config.levels[i].visits > config.levels[i - 1].visits)
				T.truthy(config.levels[i].pay > config.levels[i - 1].pay)
			end
		end)

		T.it("a broken save leaves only what makes sense", function()
			local state = Regulars.restore({
				c01 = 4.7,
				c02 = -1,
				c03 = "9",
				nobody = 5,
				[3] = 2,
				c04 = 0 / 0,
				c06 = 1e99,
			})
			T.eq(state.c01, 4)
			T.eq(state.c02, nil)
			T.eq(state.c03, nil)
			T.eq(state.nobody, nil)
			T.eq(state.c04, nil)
			T.eq(state.c06, 1e6)
			T.eq(next(Regulars.restore("x")), nil)
			T.eq(Regulars.note(state, "nobody"), nil)
			T.eq(state.nobody, nil)
		end)

		T.it("everybody takes turns, and whoever knows the player best comes more often", function()
			local count = {}
			for i = 1, 400 do
				local id = Regulars.choose(LIST, i, {}, { c03 = 5, c01 = 1 })
				count[id] = (count[id] or 0) + 1
			end
			for _, id in LIST do
				T.truthy((count[id] or 0) >= 50, id)
			end
			T.truthy(count.c03 > 200)
			for i = 1, 8 do -- with nobody known it is as before
				T.eq(Regulars.choose(LIST, i, {}, {}), LIST[(i - 1) % 4 + 1])
			end
		end)

		T.it("nobody is here twice while somebody else is free", function()
			for i = 1, 8 do
				local id = Regulars.choose(LIST, i, { c03 = true, c01 = true }, { c03 = 50, c01 = 9 })
				T.truthy(id == "c02" or id == "c04", id)
			end
			T.eq(Regulars.choose({ "c18" }, 4, { c18 = true }, {}), "c18", "the only drummer there is")
		end)
	end)

	T.describe("Regulars and pay", function()
		T.it("a great session counts, any other does not", function()
			local data = Schema.template()
			Actions.settle(data, ctx, SOLO, heard(), 10, nil, "c01")
			T.eq(data.regulars.c01, 1)
			Actions.settle(data, ctx, SOLO, { signalScore = 0, items = {} }, 0, nil, "c01")
			T.eq(data.regulars.c01, 1)
			Actions.settle(data, ctx, SOLO, heard(), 10)
			T.eq(data.regulars.c01, 1, "a special band is nobody's regular")
		end)

		T.it("pays more from the visit after, as the list said", function()
			local data = Schema.template()
			data.regulars.c01 = config.levels[1].visits - 1
			local plain = Actions.settle(Schema.template(), ctx, SOLO, heard(), 10, nil, "c01")
			local third = Actions.settle(data, ctx, SOLO, heard(), 10, nil, "c01")
			T.eq(third.pay, plain.pay)
			T.eq(third.regular, 1, "news for the player")
			local fourth = Actions.settle(data, ctx, SOLO, heard(), 10, nil, "c01")
			T.eq(fourth.regular, nil)
			T.near(fourth.pay / plain.pay, 1.1, 0.02)
			local function quote(rank)
				return Quote.cash(SOLO, ctx.economy, data.city, {}, {}, 0, rank)
			end
			T.near(quote(1) / quote(0), 1.1, 0.02)
			T.eq(quote(nil), quote(0))
		end)

		T.it("stays behind when the player moves, and comes with a save", function()
			local data = Schema.template()
			data.regulars.c01 = 9
			local loaded = Schema.migrate(data)
			T.eq(loaded.regulars.c01, 9)
			data.version, data.regulars = 10, nil
			T.eq(next(Schema.migrate(data).regulars), nil, "an older save knows nobody yet")
		end)
	end)
end
