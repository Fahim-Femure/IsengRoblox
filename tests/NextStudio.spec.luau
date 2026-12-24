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
			for _, cash in { 0, 1199, 1200, 5000 } do
				for _, reputation in { 0, 9, 10, 50 } do
					local data = Starter.furnished(ctx)
					data.stats.sessions = 1
					data.cash, data.reputation = cash, reputation
					local goal = NextStudio.goal(stateOf(data))
					T.eq(goal.studioId, "practice_room")
					local bought = Actions.buy(data, ctx, "unlock_practice_room") ~= nil
					T.eq(goal.ready, bought, cash .. " Cash, " .. reputation .. " reputation")
				end
			end
		end)

		T.it("says what is missing", function()
			local goal = NextStudio.goal({ cash = 200, reputation = 4, studios = { "garage_booth" } })
			T.eq(NextStudio.missing(goal), "The Practice Room needs 1000 more Cash and 6 more reputation.")
			goal = NextStudio.goal({ cash = 200, reputation = 40, studios = { "garage_booth" } })
			T.eq(NextStudio.missing(goal), "The Practice Room needs 1000 more Cash.")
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
