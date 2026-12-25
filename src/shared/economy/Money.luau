--!strict
-- How Cash is written (D54): 950, 1.25K, 34.5M, 7B, 1.2T and on. Three digits are enough to tell two amounts apart,
-- and stay readable on a phone however large they get.
-- From 1e36 on: UDc, DDc and so on, up to where a save ends (Money.MOST).
local SUFFIXES = {
	"K",
	"M",
	"B",
	"T",
	"Qa",
	"Qi",
	"Sx",
	"Sp",
	"Oc",
	"No",
	"Dc",
	"UDc",
	"DDc",
	"TDc",
	"QaDc",
	"QiDc",
	"SxDc",
	"SpDc",
	"ODc",
	"NDc",
	"Vg",
}

local Money = {}

-- As much as a wallet can hold. Nothing in the game costs near that: the largest studio in the last city is about
-- 1e35. An admin with unlimited Cash has this much.
Money.MOST = 1e63

-- 10 ^ `digits` as a whole number, without the errors of the power operator.
local function tens(digits: number): number
	local value = 1
	for _ = 1, digits do
		value *= 10
	end
	return value
end

-- Never more than there is: 1,999 is 1.99K.
function Money.short(n: number): string
	if n ~= n then
		return "0"
	elseif n < 0 then
		return "-" .. Money.short(-n)
	elseif n >= Money.MOST then
		return "Endless"
	end
	local whole = math.floor(n)
	if whole < 1000 then
		return tostring(whole)
	end
	local step = 0
	local unit = 1
	while step < #SUFFIXES and whole >= unit * 1000 do
		step += 1
		unit *= 1000
	end
	local value = whole / unit
	if value >= 1000 then -- past the last name there is
		return string.format("%.2e", whole)
	end
	-- The digits behind the point: 1.23, 12.3, 123.
	local behind = if value >= 100 then 0 elseif value >= 10 then 1 else 2
	local power = tens(behind)
	local cut = math.floor(value * power + 1e-9)
	local before, after = cut // power, cut % power
	local text = string.format("%d", before)
	if after > 0 then
		text ..= "." .. string.gsub(string.format("%0" .. behind .. "d", after), "0+$", "")
	end
	return text .. SUFFIXES[step]
end

-- Cash per second, with a digit behind the point while it is small: 1.9, 45, 1.25K.
function Money.rate(n: number): string
	if n >= 100 or n ~= n or n <= 0 then
		return Money.short(math.max(0, n))
	end
	return (string.gsub(string.format("%.1f", math.max(0.1, n)), "%.0$", ""))
end

-- A price as it can be written in full: three digits and zeros. Then what stands on a price tag is what it costs.
function Money.round(n: number): number
	local whole = math.floor(n + 0.5)
	if whole < 1000 then
		return whole
	end
	local unit = 1
	while whole / unit >= 1000 do
		unit *= 10
	end
	return math.floor(whole / unit + 0.5) * unit
end

return Money
