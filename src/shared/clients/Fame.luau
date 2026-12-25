--!strict
-- What a good session does for the name of the studio (D55). People talk about a big band longer than about somebody
-- with a guitar: bands of three and more, and special bands by their grade, bring more reputation.
local Bands = require("./Bands")
local Types = require("../types")

export type Rules = {
	reputation: { [string]: number }, -- by tier (config/economy)
	bigBand: { from: number, more: number },
}

local Fame = {}

-- How much more a great session with this client brings than one with anybody else.
function Fame.more(archetype: Types.Archetype, rules: Rules): number
	local grade = Bands.gradeOf(archetype.id)
	if grade then
		return grade.reputation
	end
	local members = archetype.members
	return if members and #members >= rules.bigBand.from then rules.bigBand.more else 0
end

-- The change of the reputation after a session of this tier, before what the city adds (city/City). Half of the extra
-- for one that was only good; a bad one costs the same with everybody.
function Fame.of(archetype: Types.Archetype, tier: string, rules: Rules): number
	local usual = rules.reputation[tier] or 0
	if usual <= 0 then
		return usual
	end
	local more = Fame.more(archetype, rules)
	return usual + (if tier == "bonus" then more else math.floor(more / 2))
end

return Fame
