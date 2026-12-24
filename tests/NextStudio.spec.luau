-- The next room on the HUD and the pad says the same as the purchase itself.
local Actions = require("../src/shared/game/Actions")
local NextStudio = require("../src/shared/studio/NextStudio")
local Starter = require("./lib/Starter")

local ctx = Actions.context()

local function stateOf(data)
	local studios = {}
	for id, s in data.studios do
		if s.unlocked then
			table.insert(studios, id)
		end
	end
	return { cash = data.cash, reputation = data.reputation, studios = studios }
end

return function(T)
	T.describe("NextStudio", function()
		T.it("is ready exactly when the purchase goes through", function()
			for _, id in { "practice_room", "band_room" } do
				local price, minimum = ctx.studios[id].price, ctx.studios[id].minReputation
				for _, cash in { 0, price - 1, price, price * 4 } do
					for _, reputation in { 0, math.max(0, minimum - 1), minimum, 5000 } do
						local data = Starter.furnished(ctx)
						data.city.sessions = 1
						if id == "band_room" then
							data.studios.practice_room = { unlocked = true, connections = {} }
						end
						data.cash, data.reputation = cash, reputation
						local goal = NextStudio.goal(stateOf(data))
						T.eq(goal.studioId, id)
						local bought = Actions.buy(data, ctx, "unlock_" .. id) ~= nil
						T.eq(goal.ready, bought, cash .. " Cash, " .. reputation .. " reputation")
					end
				end
			end
		end)

		T.it("the second room takes Cash alone, and not more than the player started with", function()
			local room = ctx.studios.practice_room
			T.eq(room.minReputation, 0)
			T.truthy(room.price <= ctx.economy.startingCash)
		end)

		T.it("says what is missing", function()
			local goal = NextStudio.goal({ cash = 150, reputation = 0, studios = { "garage_booth" } })
			T.eq(NextStudio.missing(goal), "The Practice Room needs 250 more Cash.")
			local two = { "garage_booth", "practice_room" }
			goal = NextStudio.goal({ cash = 500, reputation = 50, studios = two })
			T.eq(NextStudio.missing(goal), "The Band Room needs 5,500 more Cash and 100 more reputation.")
		end)

		T.it("is over when every room is built", function()
			T.eq(
				NextStudio.goal({
					cash = 1,
					reputation = 1,
					studios = {
						"garage_booth",
						"practice_room",
						"band_room",
						"recording_studio",
						"pro_studio",
					},
				}),
				nil
			)
		end)
	end)
end
