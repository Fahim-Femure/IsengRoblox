--!strict
-- Two players at one table (GDD 16.3): what each puts on it, and how they agree. First both say they are ready, then both
-- look at the whole of it for a moment and say yes. Whatever changes takes back what both said, so nobody can swap a
-- piece for a worse one at the last second.
--
-- Pure, and about keys and numbers only: what may be traded is up to trade/Swap.
local config = require("../config/trade")

export type Side = { items: { string }, cash: number, ready: boolean, sure: boolean }
export type Phase = "offer" | "review" | "saving"
export type Table = {
	sides: { Side }, -- two of them
	phase: Phase,
	reviewAt: number, -- since when they look at it
}

local Offers = {}

function Offers.new(): Table
	local function side(): Side
		return { items = {}, cash = 0, ready = false, sure = false }
	end
	return { sides = { side(), side() }, phase = "offer", reviewAt = 0 }
end

local function takeBack(t: Table)
	t.phase = "offer"
	for _, side in t.sides do
		side.ready, side.sure = false, false
	end
end

-- Back to the table, with everything still on it: it could not be done after all.
function Offers.reopen(t: Table)
	takeBack(t)
end

-- Puts a piece on the table or takes it off. Returns whether that changed anything.
function Offers.setItem(t: Table, i: number, key: string, on: boolean): boolean
	local items = t.sides[i].items
	local at = table.find(items, key)
	if t.phase ~= "offer" or (at ~= nil) == on or (on and #items >= config.mostItems) then
		return false
	end
	if at then
		table.remove(items, at)
	else
		table.insert(items, key)
	end
	takeBack(t)
	return true
end

function Offers.setCash(t: Table, i: number, cash: number): boolean
	if t.phase ~= "offer" or t.sides[i].cash == cash then
		return false
	end
	t.sides[i].cash = cash
	takeBack(t)
	return true
end

-- `most`: the Cash each side can put in as things are now. Returns whether somebody had more.
function Offers.limit(t: Table, most: { number }): boolean
	local changed = false
	for i, side in t.sides do
		if t.phase == "offer" and side.cash > most[i] then
			side.cash = most[i]
			changed = true
		end
	end
	if changed then
		takeBack(t)
	end
	return changed
end

-- The first yes. Taken back while both look at it, it sends both back to the table.
function Offers.setReady(t: Table, i: number, on: boolean, now: number): boolean
	if t.phase == "saving" or t.sides[i].ready == on then
		return false
	elseif not on then
		if t.phase == "review" then
			takeBack(t)
		end
		t.sides[i].ready = false
		return true
	end
	t.sides[i].ready = true
	if t.sides[1].ready and t.sides[2].ready then
		t.phase, t.reviewAt = "review", now
	end
	return true
end

function Offers.secondsToWait(t: Table, now: number): number
	return if t.phase == "review" then math.max(0, t.reviewAt + config.reviewSeconds - now) else 0
end

-- The second yes. With both, the phase is "saving".
function Offers.setSure(t: Table, i: number, now: number): boolean
	if t.phase ~= "review" or t.sides[i].sure or Offers.secondsToWait(t, now) > 0 then
		return false
	end
	t.sides[i].sure = true
	if t.sides[1].sure and t.sides[2].sure then
		t.phase = "saving"
	end
	return true
end

return Offers
