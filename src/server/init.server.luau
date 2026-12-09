--!strict
-- Server entry point: the only Script. Loads every module in ./services in two phases:
-- init() for all (create remotes, wire dependencies), then start() for all.
local services = script:WaitForChild("services")

local loaded: { [string]: any } = {}
for _, child in services:GetChildren() do
	if child:IsA("ModuleScript") then
		loaded[child.Name] = require(child) :: any
	end
end

for name, service in loaded do
	if typeof(service.init) == "function" then
		local ok, err = pcall(service.init)
		if not ok then
			warn("[Server] " .. name .. ".init failed: " .. tostring(err))
		end
	end
end

for _, service in loaded do
	if typeof(service.start) == "function" then
		task.spawn(service.start)
	end
end
