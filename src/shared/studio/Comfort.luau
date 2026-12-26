--!strict
-- How cosy a studio is (GDD 4.2 environmentFit): the points of all decor in it (config/decor).
local decor = require("../config/decor")

local Comfort = {}

local pointsOf: { [string]: number } = {}
for _, d in decor do
	pointsOf[d.id] = d.comfort
end

-- `defIds`: everything that stands in it, gear and decor.
function Comfort.of(defIds: { string }): number
	local total = 0
	for _, defId in defIds do
		total += pointsOf[defId] or 0
	end
	return total
end

return Comfort
