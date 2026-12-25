--!strict
-- Prices and payouts (GDD 7.2). Pure: every number is checked, nothing here can return NaN,
-- infinity or a negative amount, so callers can trust the results without re-checking.
local Money = require("./Money")

local Economy = {}

-- A finite number, or nil (rejects NaN, +/-inf and non-numbers).
function Economy.finite(value: unknown): number?
	if typeof(value) ~= "number" then
		return nil
	end
	local n = value :: number
	if n ~= n or n == math.huge or n == -math.huge then
		return nil
	end
	return n
end

local function nonNegative(value: unknown, fallback: number): number
	local n = Economy.finite(value)
	if n == nil or n < 0 then
		return fallback
	end
	return n
end

-- Price of the next copy when `owned` copies are already owned: baseCost * growth ^ owned. `cut`: the share
-- the player pays less (city/City). Large prices are round, so a tag can tell all of it (Money).
function Economy.itemCost(baseCost: number, growth: number, owned: number, cut: number?): number
	local base = nonNegative(baseCost, 0)
	local g = math.max(1, nonNegative(growth, 1))
	local n = math.floor(nonNegative(owned, 0))
	local share = 1 - math.clamp(nonNegative(cut, 0), 0, 1)
	local cost = Economy.finite(base * g ^ n * share)
	return if cost then Money.round(cost) else math.huge
end

-- Price of the next `count` copies together: each costs what it would cost bought on its own.
function Economy.itemsCost(
	baseCost: number,
	growth: number,
	owned: number,
	count: number,
	cut: number?
): number
	local sum = 0
	for i = 0, math.floor(nonNegative(count, 1)) - 1 do
		sum += Economy.itemCost(baseCost, growth, owned + i, cut)
	end
	return sum
end

-- satisfaction 0..1 -> payout multiplier min..max (linear, clamped).
function Economy.satisfactionMult(satisfaction: number, range: { min: number, max: number }): number
	local s = math.clamp(nonNegative(satisfaction, 0), 0, 1)
	return range.min + (range.max - range.min) * s
end

export type PayoutMods = { specialization: number?, prestige: number?, pass: number? }

-- payout = basePay * satisfactionMult * specializationMult * (1 + prestige) * (1 + pass)
function Economy.payout(
	basePay: number,
	satisfaction: number,
	range: { min: number, max: number },
	mods: PayoutMods?
): number
	local m = mods or {}
	local specialization = nonNegative(m.specialization, 1)
	local prestige = nonNegative(m.prestige, 0)
	local pass = nonNegative(m.pass, 0)
	local amount = nonNegative(basePay, 0)
		* Economy.satisfactionMult(satisfaction, range)
		* specialization
		* (1 + prestige)
		* (1 + pass)
	return math.floor(amount + 0.5)
end

function Economy.canAfford(cash: number, cost: number): boolean
	local c = Economy.finite(cash)
	local price = Economy.finite(cost)
	return c ~= nil and price ~= nil and price >= 0 and c >= price
end

return Economy
