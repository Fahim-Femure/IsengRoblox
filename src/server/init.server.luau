--!strict
-- Server entry point. Services are wired here in PLAN.md step 8.
--
-- Startup self-check (PLAN.md step 2): loads the signal modules, which use string
-- requires such as require("../config/devices"). If this prints OK in Studio, the same
-- modules work under both Lune (tests) and Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("signal"):WaitForChild("Catalog") :: ModuleScript) :: any

local ok, result = pcall(function()
	return Catalog.validate(Catalog.default())
end)

if not ok then
	warn("[Server] Signal self-check FAILED to load modules: " .. tostring(result))
elseif #result > 0 then
	warn("[Server] Signal self-check: catalog problems:\n" .. table.concat(result, "\n"))
else
	print("[Server] Rent the Studio booted. Signal self-check OK")
end
