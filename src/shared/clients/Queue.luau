--!strict
-- Client queue (GDD 4.3). Deterministic: time is passed in (`now`, seconds) and randomness comes
-- from a seeded generator, so the same inputs always give the same queue.
local Types = require("../types")

export type Waiting = { id: number, archetypeId: string, arrivedAt: number }

export type QueueConfig = {
	maxSize: number,
	firstArrivalSeconds: number,
	arrivalSeconds: number,
	patienceSeconds: number,
}

export type Queue = {
	config: QueueConfig,
	waiting: { Waiting },
	nextArrival: number,
	nextId: number,
	seed: number,
}

export type TickResult = { arrived: { Waiting }, left: { Waiting } }

local MODULUS = 2147483647 -- Park-Miller minimal standard generator
local MULTIPLIER = 48271

local Queue = {}

local function nextRandom(q: Queue): number
	q.seed = (q.seed * MULTIPLIER) % MODULUS
	return q.seed / MODULUS
end

function Queue.new(config: QueueConfig, now: number, seed: number): Queue
	local s = math.floor(math.abs(seed)) % MODULUS
	if s == 0 then
		s = 1
	end
	return {
		config = config,
		waiting = {},
		nextArrival = now + config.firstArrivalSeconds,
		nextId = 1,
		seed = s,
	}
end

-- Archetypes the studio's reputation allows.
function Queue.eligible(archetypes: { Types.Archetype }, reputation: number): { Types.Archetype }
	local list = {}
	for _, archetype in archetypes do
		if reputation >= archetype.minReputation then
			table.insert(list, archetype)
		end
	end
	return list
end

-- Advance time: clients past their patience leave, new clients arrive while there is room.
-- `force` (optional) picks the archetype of the next arrival, e.g. for the tutorial.
function Queue.tick(
	q: Queue,
	now: number,
	reputation: number,
	archetypes: { Types.Archetype },
	force: string?
): TickResult
	local left: { Waiting } = {}
	for index = #q.waiting, 1, -1 do
		local w = q.waiting[index]
		if now - w.arrivedAt >= q.config.patienceSeconds then
			table.remove(q.waiting, index)
			table.insert(left, 1, w)
		end
	end

	local arrived: { Waiting } = {}
	local pool = Queue.eligible(archetypes, reputation)
	while now >= q.nextArrival and #q.waiting < q.config.maxSize and #pool > 0 do
		local archetypeId: string
		if force then
			archetypeId = force
			force = nil
		else
			local pick = math.floor(nextRandom(q) * #pool) + 1
			archetypeId = pool[math.min(pick, #pool)].id
		end
		local w = { id = q.nextId, archetypeId = archetypeId, arrivedAt = q.nextArrival }
		q.nextId += 1
		table.insert(q.waiting, w)
		table.insert(arrived, w)
		q.nextArrival += q.config.arrivalSeconds
	end
	-- A full queue does not bank arrivals: the next one comes a full gap after room appears.
	if #q.waiting >= q.config.maxSize and q.nextArrival < now then
		q.nextArrival = now + q.config.arrivalSeconds
	end
	return { arrived = arrived, left = left }
end

local function removeById(q: Queue, id: number): Waiting?
	for index, w in q.waiting do
		if w.id == id then
			table.remove(q.waiting, index)
			return w
		end
	end
	return nil
end

-- Take a waiting client into a studio. Nil if there is no such client (already taken, gone).
function Queue.take(q: Queue, id: number): Waiting?
	return removeById(q, id)
end

-- Turn a client away. No penalty in M1 (D27 K7).
function Queue.decline(q: Queue, id: number): boolean
	return removeById(q, id) ~= nil
end

return Queue
