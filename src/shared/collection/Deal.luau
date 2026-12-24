--!strict
-- What a special band offers a player on one visit (GDD 16.2): one piece of its gear, for Cash. Fetching the
-- number takes a moment, in which anything can happen: a second request, other purchases, the player leaving.
-- The Cash is therefore taken together with handing over the piece, after the number is there, or not at all.
local Actions = require("../game/Actions")
local Bands = require("../clients/Bands")
local config = require("../config/bands")

export type Deal = {
	bandId: string,
	closesAt: number?, -- nil while the band is here
	sold: boolean,
	busy: boolean, -- a number is being fetched
}

local Deal = {}

function Deal.new(bandId: string): Deal
	return { bandId = bandId, closesAt = nil, sold = false, busy = false }
end

-- The band has played. The offer stands a little longer.
function Deal.played(deal: Deal, now: number)
	deal.closesAt = now + config.offerSeconds
end

-- Nil while there is no end in sight.
function Deal.secondsLeft(deal: Deal, now: number): number?
	return if deal.closesAt then math.max(0, deal.closesAt - now) else nil
end

function Deal.isOpen(deal: Deal, now: number): boolean
	return deal.closesAt == nil or now < deal.closesAt
end

-- `data`: the player's save as it is now, nil once they left. `take`: the next number (SerialBook.take).
-- Returns the key of the piece and what it cost, or nil with the reason. Yields.
function Deal.buy(
	deal: Deal,
	now: number,
	time: number,
	data: () -> any?,
	take: (bandId: string, supply: number) -> (number?, string?)
): (string?, string?, number?)
	if not Deal.isOpen(deal, now) then
		return nil, "GONE", nil
	elseif deal.sold then
		return nil, "ONE_PER_VISIT", nil
	elseif deal.busy then
		return nil, "BAD_STATE", nil
	end
	local before = data()
	if not before then
		return nil, "GONE", nil
	end
	local price, short = Actions.bandGearPrice(before, deal.bandId)
	if not price then
		return nil, short, nil
	end
	deal.busy = true
	local ok, serial, err = pcall(take, deal.bandId, (Bands.gradeOf(deal.bandId) :: any).supply)
	deal.busy = false
	if not ok or not serial then
		return nil, if ok then err else "OFFLINE", nil
	end
	-- From here on nothing yields.
	if data() ~= before then
		return nil, "GONE", nil
	end
	local key, failed = Actions.buyBandGear(before, deal.bandId, serial, time)
	if not key then
		return nil, failed, nil
	end
	deal.sold = true
	return key, nil, price
end

return Deal
