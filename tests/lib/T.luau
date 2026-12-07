--!strict
-- Minimal test helpers for pure modules, run by tests/run.luau under Lune.

export type TestCase = { name: string, fn: () -> () }

local T = {}

local registered: { TestCase } = {}
local group = ""

local function fmt(value: any): string
	if type(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

local function fail(message: string?, detail: string)
	local prefix = if message then message .. ": " else ""
	error(prefix .. detail, 3)
end

function T.describe(name: string, body: () -> ())
	local previous = group
	group = if previous == "" then name else previous .. " > " .. name
	body()
	group = previous
end

function T.it(name: string, fn: () -> ())
	local full = if group == "" then name else group .. " > " .. name
	table.insert(registered, { name = full, fn = fn })
end

function T.eq(actual: any, expected: any, message: string?)
	if actual ~= expected then
		fail(message, "expected " .. fmt(expected) .. ", got " .. fmt(actual))
	end
end

function T.near(actual: number, expected: number, epsilon: number?, message: string?)
	local eps = epsilon or 1e-6
	if math.abs(actual - expected) > eps then
		fail(message, "expected " .. fmt(expected) .. " (+/-" .. eps .. "), got " .. fmt(actual))
	end
end

function T.truthy(value: any, message: string?)
	if not value then
		fail(message, "expected truthy, got " .. fmt(value))
	end
end

function T.falsy(value: any, message: string?)
	if value then
		fail(message, "expected falsy, got " .. fmt(value))
	end
end

function T.contains(list: { any }, value: any, message: string?)
	if not table.find(list, value) then
		local items = {}
		for _, item in list do
			table.insert(items, fmt(item))
		end
		fail(
			message,
			"expected list to contain " .. fmt(value) .. ", got {" .. table.concat(items, ", ") .. "}"
		)
	end
end

function T.notContains(list: { any }, value: any, message: string?)
	if table.find(list, value) then
		fail(message, "expected list not to contain " .. fmt(value))
	end
end

-- Runner API: hand over the cases registered since the last call.
function T._take(): { TestCase }
	local taken = registered
	registered = {}
	group = ""
	return taken
end

return T
