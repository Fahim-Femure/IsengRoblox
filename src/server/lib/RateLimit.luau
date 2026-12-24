--!strict
-- Per-player, per-key token bucket for remote handlers (roblox-security).
local Players = game:GetService("Players")

local TokenBucket = require(script.Parent:WaitForChild("TokenBucket") :: ModuleScript) :: any

local buckets: { [Player]: { [string]: any } } = {}

local allowedCallbacks: { (player: Player, key: string) -> () } = {}

local RateLimit = {}

-- Called for every request that gets through: the player did something (telemetry).
function RateLimit.onAllowed(callback: (player: Player, key: string) -> ())
	table.insert(allowedCallbacks, callback)
end

function RateLimit.allow(player: Player, key: string, ratePerSec: number, burst: number): boolean
	local now = os.clock()
	local perPlayer = buckets[player]
	if not perPlayer then
		perPlayer = {}
		buckets[player] = perPlayer
	end
	local bucket = perPlayer[key]
	if not bucket then
		bucket = TokenBucket.new(burst, now)
		perPlayer[key] = bucket
	end
	if not TokenBucket.take(bucket, now, ratePerSec, burst) then
		return false
	end
	for _, callback in allowedCallbacks do
		callback(player, key)
	end
	return true
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)

return RateLimit
