--!strict
-- What a waiting client is about to pay: a great session (config/economy thresholds), with everything that
-- raises pay counted in. The real sum is Actions.settle; this is the number the lists show before it.
local City = require("../city/City")
local Economy = require("../economy/Economy")
local Regulars = require("./Regulars")
local Robux = require("../robux/Robux")

local Quote = {}

-- `archetype` as clients/Style gives it for the studio it would go to; `city`, `perks` and `boosts` as in the
-- player's state. `rent`: what the instruments there add (Rent.best). `regular`: how well they know the player
-- (Regulars.rank).
function Quote.cash(
	archetype: any,
	economy: any,
	city: any,
	perks: Robux.Perks,
	boosts: Robux.Boosts,
	rent: number?,
	regular: number?
): number
	return Economy.payout(
		archetype.basePay * (1 + (rent or 0)) * (1 + Regulars.pay(regular)) * City.scale(city),
		economy.thresholds.bonus,
		economy.satisfactionMult,
		{
			prestige = City.payBonus(city),
			pass = Robux.payShare(perks, boosts),
		}
	)
end

return Quote
