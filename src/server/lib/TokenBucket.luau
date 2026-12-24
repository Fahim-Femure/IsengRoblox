--!strict
-- Token bucket used by RateLimit. Pure: time is passed in, so it is tested under Lune.
export type Bucket = { tokens: number, last: number }

local TokenBucket = {}

function TokenBucket.new(burst: number, now: number): Bucket
	return { tokens = burst, last = now }
end

-- Spends one token if there is one. Refills at `ratePerSec`, never above `burst`.
function TokenBucket.take(bucket: Bucket, now: number, ratePerSec: number, burst: number): boolean
	bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.last) * ratePerSec)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

return TokenBucket
