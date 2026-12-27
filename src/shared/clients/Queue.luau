--!strict
-- Client queue (GDD 4.3). Deterministic: time is passed in (`now`, seconds) and randomness comes
-- from a seeded generator, so the same inputs always give the same queue.
local Types = require("../types")

-- `special`: a special band (Queue.join), who waits `patience` seconds.
export type Waiting = {
	id: number,
	archetypeId: string,
	arrivedAt: number,
	special: boolean?,
	patience: number?,
}

export type QueueConfig = {
	maxSize: number,
	firstArrivalSeconds: number,
	arrivalSeconds: number, -- with one studio
	minArrivalSeconds: number?, -- however many studios
	patienceSeconds: number,
}

export type Queue = {
	config: QueueConfig,
	waiting: { Waiting },
	nextArrival: number,
	nextId: number,
	seed: number,
}

-- What decides who comes next. `force`: this archetype, for the tutorial. `gap`: seconds from one arrival
-- to the next, instead of the one for a single studio. `servable`: the archetypes the player has the gear
-- for; the line is never full of clients who have to be sent away: if nobody in it can be served, the next
-- one can. `playing`: the ones in a studio now (Queue.others). `drawn`: the ones who like a studio's style or the city;
-- they come `draw` times as often once they can be served. `extra`: places in the line on top of the usual ones.
export type Options = {
	extra: number?,
	force: string?,
	gap: number?,
	servable: { [string]: boolean }?,
	playing: { [string]: boolean }?,
	drawn: { [string]: boolean }?,
	draw: number?,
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

-- A special band joins the line, however long it is. It takes no place away from the ordinary clients and
-- changes nothing about when they come.
function Queue.join(q: Queue, archetypeId: string, now: number, patience: number): Waiting
	local w = {
		id = q.nextId,
		archetypeId = archetypeId,
		arrivedAt = now,
		special = true,
		patience = patience,
	}
	q.nextId += 1
	table.insert(q.waiting, w)
	return w
end

-- The line without special bands.
local function ordinary(q: Queue): { Waiting }
	local list = {}
	for _, w in q.waiting do
		if not w.special then
			table.insert(list, w)
		end
	end
	return list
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

-- Who may come next: everyone, or only those the player can serve if there is none of them in the line.
function Queue.choices(
	waiting: { Waiting },
	pool: { Types.Archetype },
	servable: { [string]: boolean }
): { Types.Archetype }
	for _, w in waiting do
		if servable[w.archetypeId] then
			return pool
		end
	end
	local list = {}
	for _, archetype in pool do
		if servable[archetype.id] then
			table.insert(list, archetype)
		end
	end
	return if #list > 0 then list else pool
end

-- Without the bands that are here already, in the line or in a studio (`playing`, archetype ids): two of the
-- same band side by side look like a mistake, unless they are other people (`several`). If nobody else is left,
-- they come anyway.
function Queue.others(
	waiting: { Waiting },
	pool: { Types.Archetype },
	playing: { [string]: boolean }
): { Types.Archetype }
	local here = table.clone(playing)
	for _, w in waiting do
		here[w.archetypeId] = true
	end
	local list = {}
	for _, archetype in pool do
		if archetype.several or not (archetype.members and here[archetype.id]) then
			table.insert(list, archetype)
		end
	end
	return if #list > 0 then list else pool
end

-- Seconds between two arrivals with this many studios: twice the studios, twice the clients.
function Queue.gap(config: QueueConfig, studios: number): number
	return math.max(config.minArrivalSeconds or 0, config.arrivalSeconds / math.max(1, studios))
end

-- Every client once, and the drawn ones as often as they are likelier to come.
local function tickets(
	pool: { Types.Archetype },
	drawn: { [string]: boolean },
	draw: number,
	servable: { [string]: boolean }?
): { Types.Archetype }
	local list = {}
	for _, archetype in pool do
		local likely = drawn[archetype.id] and (servable == nil or servable[archetype.id])
		for _ = 1, if likely then draw else 1 do
			table.insert(list, archetype)
		end
	end
	return list
end

-- Advance time: clients past their patience leave, new clients arrive while there is room.
function Queue.tick(
	q: Queue,
	now: number,
	reputation: number,
	archetypes: { Types.Archetype },
	options: Options?
): TickResult
	local o: Options = options or {}
	local force, servable = o.force, o.servable
	local wait = o.gap or q.config.arrivalSeconds
	local left: { Waiting } = {}
	for index = #q.waiting, 1, -1 do
		local w = q.waiting[index]
		if now - w.arrivedAt >= (w.patience or q.config.patienceSeconds) then
			table.remove(q.waiting, index)
			table.insert(left, 1, w)
		end
	end

	local arrived: { Waiting } = {}
	local pool = Queue.eligible(archetypes, reputation)
	local line = ordinary(q)
	local places = q.config.maxSize + (o.extra or 0)
	while now >= q.nextArrival and #line < places and #pool > 0 do
		local archetypeId: string
		if force then
			archetypeId = force
			force = nil
		else
			local from = if servable then Queue.choices(line, pool, servable) else pool
			from = tickets(Queue.others(line, from, o.playing or {}), o.drawn or {}, o.draw or 1, servable)
			local pick = math.floor(nextRandom(q) * #from) + 1
			archetypeId = from[math.min(pick, #from)].id
		end
		local w: Waiting = { id = q.nextId, archetypeId = archetypeId, arrivedAt = q.nextArrival }
		q.nextId += 1
		table.insert(q.waiting, w)
		table.insert(line, w)
		table.insert(arrived, w)
		q.nextArrival += wait
	end
	-- A full queue does not bank arrivals: the next one comes a full gap after room appears.
	if #line >= places and q.nextArrival < now then
		q.nextArrival = now + wait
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
