--!strict
-- Per-player, per-key token bucket for remote handlers (roblox-security).
local Players = game:GetService("Players")

local TokenBucket = require(script.Parent:WaitForChild("TokenBucket") :: ModuleScript) :: any

local buckets: { [Player]: { [string]: any } } = {}

local RateLimit = {}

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
	return TokenBucket.take(bucket, now, ratePerSec, burst)
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)

return RateLimit
