--!strict
-- What the instruments of a studio add to the pay (D57): every one has a share of its own (config/devices `rent`), and a
-- client pays it for each instrument they play. The level of the studio is a multiplier of its own (Style.apply).
local Catalog = require("../signal/Catalog")
local Types = require("../types")

local Rent = {}

local catalog = Catalog.default()

-- The share of one instrument, 0 for everything else.
function Rent.of(defId: string): number
	local def = catalog.devices[defId]
	return if def then def.rent or 0 else 0
end

-- "+20% Cash", nil for everything that is not an instrument.
function Rent.text(defId: string): string?
	local rent = Rent.of(defId)
	return if rent > 0 then string.format("+%d%% Cash", math.round(rent * 100)) else nil
end

-- After a session: of everything the client played and that could be heard.
function Rent.played(evaluation: Types.Evaluation): number
	local sum = 0
	for _, item in evaluation.items do
		if item.uses and item.path and item.path.complete then
			sum += Rent.of(item.uses)
		end
	end
	return sum
end

-- Before a session: of the best instruments in the studio for what this client plays, each used once. `defIds`:
-- everything placed there.
function Rent.best(defIds: { string }, items: { Types.RequirementItem }): number
	local fits: { { number } } = {} -- for every item, which of defIds would do
	for i, item in items do
		fits[i] = {}
		for index, defId in defIds do
			local def = catalog.devices[defId]
			if def and Catalog.fills(def, item.defId) then
				table.insert(fits[i], index)
			end
		end
	end
	-- Who has the least choice chooses first.
	table.sort(fits, function(a, b)
		return #a < #b
	end)
	local used: { [number]: boolean } = {}
	local sum = 0
	for _, choices in fits do
		local best: number? = nil
		for _, index in choices do
			if
				not used[index] and (best == nil or Rent.of(defIds[index]) > Rent.of(defIds[best :: number]))
			then
				best = index
			end
		end
		if best then
			used[best] = true
			sum += Rent.of(defIds[best])
		end
	end
	return sum
end

return Rent
