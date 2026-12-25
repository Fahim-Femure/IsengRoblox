--!strict
-- The next kind of studio a player does not have yet and how far they are (D36). Display only: Actions.build
-- decides.
local Money = require("../economy/Money")
local Studios = require("./Studios")

export type Goal = {
	typeId: string,
	name: string,
	price: number,
	cash: number,
	ready: boolean,
	pay: number, -- clients pay this many times as much there
}

local NextStudio = {}

-- From the player's state (EconomyService snapshot); nil once they have one of every kind. `kinds`: what the next
-- one of each costs.
function NextStudio.goal(state: {
	cash: number,
	studios: { string },
	kinds: { { id: string, price: number } },
}): Goal?
	local have: { [string]: boolean } = {}
	local prices: { [string]: number } = {}
	for _, kind in state.kinds do
		prices[kind.id] = kind.price
	end
	for _, studioId in state.studios do
		have[Studios.typeOf(studioId)] = true
	end
	for _, kind in Studios.types do -- small ones first
		if not have[kind.id] then
			return {
				typeId = kind.id,
				name = kind.displayName,
				price = prices[kind.id],
				cash = state.cash,
				pay = kind.pay or 1,
				ready = state.cash >= prices[kind.id],
			}
		end
	end
	return nil
end

-- What is still missing, as a sentence.
function NextStudio.missing(goal: Goal): string
	if goal.ready then
		return "You can build the " .. goal.name .. " now."
	end
	return "The " .. goal.name .. " needs " .. Money.short(goal.price - goal.cash) .. " more Cash."
end

return NextStudio
