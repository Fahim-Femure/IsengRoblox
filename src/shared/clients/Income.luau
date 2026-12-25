--!strict
-- What a studio earns in a second (D59), for the board over it: what the clients who can play there with the gear that
-- stands in it pay on average, divided by the time from one client to the next. It counts everything Actions.settle
-- counts for a great session: the instruments, the studio and its style, the city, passes and boosts. Pure.
--
-- The average and not the best client, because everybody comes. With staff, along the route of tools/pace, the boards say
-- 0.8 to 1 times what is really earned; with the best client they would promise up to 2.8 times as much. They promise too
-- much where nobody has the time to fill the studios: without staff, or with many large ones.
local Actions = require("../game/Actions")
local City = require("../city/City")
local Fit = require("./Fit")
local Queue = require("./Queue")
local Quote = require("./Quote")
local Rent = require("./Rent")
local Robux = require("../robux/Robux")
local Style = require("./Style")
local archetypes = require("../config/archetypes")

local Income = {}

-- Cash per second, 0 if nobody can play there yet.
function Income.of(data: any, ctx: any, studioId: string, perks: Robux.Perks): number
	local defIds = Actions.placedDefs(data, studioId)
	local style = Actions.styleOf(data, studioId)
	-- Clients are shared by all studios: with many of them, each waits longer for the next one.
	local studios = Actions.studioCount(data, ctx)
	local gap = Queue.gap(ctx.economy.queue, studios) * City.gapMult(data.city) * Robux.gapMult(data.boosts)
	local sum, count = 0, 0
	for _, plain in archetypes do
		if data.reputation >= plain.minReputation and Fit.check(defIds, plain) == "OK" then
			local archetype = Style.apply(plain, style, studioId)
			local rent = Rent.best(defIds, archetype.items)
			local pay = Quote.cash(archetype, ctx.economy, data.city, perks, data.boosts, rent)
			sum += pay / math.max(archetype.sessionSeconds + ctx.economy.changeSeconds, gap * studios)
			count += 1
		end
	end
	return if count > 0 then sum / count else 0
end

return Income
