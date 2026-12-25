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

-- From the player's state (EconomyService snapshot); nil once they have one of every kind.
function NextStudio.goal(state: { cash: number, studios: { string } }): Goal?
	local have: { [string]: boolean } = {}
	for _, studioId in state.studios do
		have[Studios.typeOf(studioId)] = true
	end
	for _, kind in Studios.types do -- small ones first
		if not have[kind.id] then
			return {
				typeId = kind.id,
				name = kind.displayName,
				price = kind.price,
				cash = state.cash,
				pay = kind.pay or 1,
				ready = state.cash >= kind.price,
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
