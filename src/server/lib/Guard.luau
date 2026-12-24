--!strict
-- Argument validation for remote handlers. Every remote argument is hostile until checked.
local Guard = {}

local MAX_ID_LENGTH = 32

-- A short identifier made of letters, digits and underscores.
function Guard.id(value: unknown): string?
	if typeof(value) ~= "string" then
		return nil
	end
	local s = value :: string
	if #s == 0 or #s > MAX_ID_LENGTH then
		return nil
	end
	if not string.match(s, "^[%w_]+$") then
		return nil
	end
	return s
end

-- A whole number in [min, max] (rejects NaN, infinities, fractions and non-numbers).
function Guard.int(value: unknown, min: number, max: number): number?
	if typeof(value) ~= "number" then
		return nil
	end
	local n = value :: number
	if n ~= n or n ~= math.floor(n) or n < min or n > max then
		return nil
	end
	return n
end

-- A number in [min, max] (rejects NaN, infinities and non-numbers).
function Guard.number(value: unknown, min: number, max: number): number?
	if typeof(value) ~= "number" then
		return nil
	end
	local n = value :: number
	if n ~= n or n < min or n > max then
		return nil
	end
	return n
end

return Guard
