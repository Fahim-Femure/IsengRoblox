-- The next kind of studio on the HUD says the same as building it.
local Actions = require("../src/shared/game/Actions")
local NextStudio = require("../src/shared/studio/NextStudio")
local Starter = require("./lib/Starter")
local Studios = require("../src/shared/studio/Studios")

local ctx = Actions.context()

local function stateOf(data)
	local studios = {}
	for id in data.studios do
		table.insert(studios, id)
	end
	local kinds = {}
	for _, kind in Studios.types do
		table.insert(kinds, { id = kind.id, price = Actions.studioPrice(data, kind.id) })
	end
	return { cash = data.cash, studios = studios, kinds = kinds }
end

-- What the first of each costs in the first city.
local KINDS = {}
for _, kind in Studios.types do
	table.insert(KINDS, { id = kind.id, price = kind.price })
end

return function(T)
	T.describe("NextStudio", function()
		T.it("is ready exactly when it can be built", function()
			for _, id in { "practice_room", "band_room" } do
				local price = ctx.studios[id].price
				for _, cash in { 0, price - 1, price, price * 4 } do
					local data = Starter.furnished(ctx)
					data.city.sessions = 1
					if id == "band_room" then
						Starter.open(data, "practice_room")
						Starter.open(data, "garage_booth_2")
					end
					data.cash = cash
					local goal = NextStudio.goal(stateOf(data))
					T.eq(goal.typeId, id)
					T.eq(goal.ready, Starter.build(data, ctx, id) ~= nil, cash .. " Cash")
				end
			end
		end)

		T.it("the second room takes not more than the player started with", function()
			T.truthy(ctx.studios.practice_room.price <= ctx.economy.startingCash)
		end)

		T.it("begins with a free one, and says what is missing", function()
			local goal = NextStudio.goal({ cash = 0, studios = {}, kinds = KINDS })
			T.eq(goal.typeId, "garage_booth")
			T.truthy(goal.ready and goal.price == 0)
			goal = NextStudio.goal({ cash = 150, studios = { "garage_booth" }, kinds = KINDS })
			T.eq(NextStudio.missing(goal), "The Practice Room needs 250 more Cash.")
		end)

		T.it("is over when there is one of every kind", function()
			T.eq(
				NextStudio.goal({
					cash = 1,
					kinds = KINDS,
					studios = {
						"garage_booth",
						"practice_room",
						"band_room_2",
						"recording_studio",
						"pro_studio",
					},
				}),
				nil
			)
		end)
	end)
end
