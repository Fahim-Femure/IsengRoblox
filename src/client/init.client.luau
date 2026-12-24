--!strict
-- Client entry point: the only LocalScript. Loads ./controllers in two phases (init, then start).
local controllers = script:WaitForChild("controllers")

local loaded: { [string]: any } = {}
for _, child in controllers:GetChildren() do
	if child:IsA("ModuleScript") then
		loaded[child.Name] = require(child) :: any
	end
end

for name, controller in loaded do
	if typeof(controller.init) == "function" then
		local ok, err = pcall(controller.init)
		if not ok then
			warn("[Client] " .. name .. ".init failed: " .. tostring(err))
		end
	end
end

for _, controller in loaded do
	if typeof(controller.start) == "function" then
		task.spawn(controller.start)
	end
end
