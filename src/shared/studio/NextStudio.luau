--!strict
-- The next room a player can build and how far they are (D36). Display only: Actions.buy decides.
local Money = require("../economy/Money")
local Store = require("../store/Store")
local studios = require("../config/studios")

export type Goal = {
	studioId: string,
	name: string,
	price: number,
	cash: number,
	minReputation: number,
	reputation: number,
	ready: boolean,
	pay: number, -- clients pay this many times as much there
}

local NextStudio = {}

-- From the player's state (EconomyService snapshot); nil when every room is built.
function NextStudio.goal(state: { cash: number, reputation: number, studios: { string } }): Goal?
	local best = nil
	for _, studio in studios do
		if not table.find(state.studios, studio.id) and (best == nil or studio.stage < best.stage) then
			best = studio
		end
	end
	if not best then
		return nil
	end
	return {
		studioId = best.id,
		name = best.displayName,
		price = best.price,
		cash = state.cash,
		minReputation = best.minReputation,
		reputation = state.reputation,
		pay = best.pay or 1,
		ready = state.cash >= best.price and state.reputation >= best.minReputation,
	}
end

-- What is still missing, as a sentence.
function NextStudio.missing(goal: Goal): string
	local parts = {}
	if goal.cash < goal.price then
		table.insert(parts, Money.short(goal.price - goal.cash) .. " more Cash")
	end
	if goal.reputation < goal.minReputation then
		table.insert(parts, Store.withCommas(goal.minReputation - goal.reputation) .. " more reputation")
	end
	if #parts == 0 then
		return "You can build the " .. goal.name .. " now."
	end
	return "The " .. goal.name .. " needs " .. table.concat(parts, " and ") .. "."
end

return NextStudio
