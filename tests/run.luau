--!strict
-- Test runner. Usage from the repo root:
--   lune run tests/run            -- all specs
--   lune run tests/run -- Rules   -- only spec files whose name contains "Rules"

local fs = require("@lune/fs")
local process = require("@lune/process")
local T = require("./lib/T")

local filter = process.args[1]

local specFiles = {}
for _, name in fs.readDir("tests") do
	if string.match(name, "%.spec%.luau$") and (filter == nil or string.find(name, filter, 1, true)) then
		table.insert(specFiles, name)
	end
end
table.sort(specFiles)

local passed, failed = 0, 0
local failures: { string } = {}

for _, file in specFiles do
	local moduleName = string.gsub(file, "%.luau$", "")
	local register = (require :: any)("./" .. moduleName)
	register(T)
	for _, case in T._take() do
		local ok, err = pcall(case.fn)
		if ok then
			passed += 1
		else
			failed += 1
			table.insert(failures, string.format("FAIL %s :: %s\n     %s", file, case.name, tostring(err)))
		end
	end
end

for _, line in failures do
	print(line)
end
print(string.format("\n%d passed, %d failed, %d spec files", passed, failed, #specFiles))

-- Always ends here: the services some specs run (tests/lib/SaveWorld) have loops that never do.
process.exit(if failed > 0 or #specFiles == 0 then 1 else 0)
