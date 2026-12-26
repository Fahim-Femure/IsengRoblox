--!strict
-- What lies on a table of two players, in words and numbers for the screen (GDD 16.3): how much each side is worth, and
-- the steps in which Cash goes up and down. The server sends the sides (TradeService); it alone decides what is allowed.
local Collection = require("../collection/Collection")
local Money = require("../economy/Money")

export type Side = {
	items: { { band: string } },
	cash: number,
	fair: number, -- what the pieces across the table are worth in Cash
	most: number,
}

local Worth = {}

local UNEVEN = 0.5 -- to get less than this share of what one gives is worth a warning
local STEPS = 10 -- from nothing to the fair price

function Worth.pieces(items: { { band: string } }): number
	local total = 0
	for _, item in items do
		total += Collection.worth(item.band)
	end
	return total
end

-- What a side gives, by the catalogue. Its Cash counts by what it buys: the fair price is worth as much as the pieces.
function Worth.of(side: Side, other: Side): number
	local cash = if side.fair > 0 then side.cash / side.fair * Worth.pieces(other.items) else 0
	return Worth.pieces(side.items) + cash
end

-- Whether whoever gives `mine` for `theirs` should look twice.
function Worth.isUneven(mine: Side, theirs: Side): boolean
	return Worth.of(theirs, mine) < UNEVEN * Worth.of(mine, theirs)
end

-- The Cash one step up (1) or down (-1) from here.
function Worth.step(side: Side, way: number): number
	local size = math.max(1, Money.round(side.fair / STEPS))
	local at = side.cash / size
	local to = if way > 0 then math.floor(at + 1e-9) + 1 else math.ceil(at - 1e-9) - 1
	return math.clamp(to * size, 0, side.most)
end

-- The Cash with which this side gives as much as it gets, 0 if its pieces alone are worth that.
function Worth.even(side: Side, other: Side): number
	local across = Worth.pieces(other.items)
	if across <= 0 then
		return 0
	end
	return math.max(0, math.floor(side.fair * (1 - Worth.pieces(side.items) / across) + 0.5))
end

-- A few words under the Cash of a side: how it compares.
function Worth.priceText(side: Side, other: Side): string
	local even = Worth.even(side, other)
	if side.cash == even then
		return "Makes it even"
	end
	return if side.cash > even then "More than even" else "Even at " .. Money.short(even)
end

return Worth
