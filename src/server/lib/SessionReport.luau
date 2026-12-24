--!strict
-- What one player did from joining to leaving (GDD 12.6, PLAN_M2 wave E), for playtests and for tuning
-- tools/pace. Pure: times are passed in, in seconds. Holds no names or user ids. TelemetryService feeds
-- it, prints it and sends the parts that make sense to Roblox's analytics.
export type ClientCount = {
	came: number,
	accepted: number,
	declined: number,
	lost: number, -- went home because nobody took them in
	paid: number, -- finished sessions
	great: number,
	poor: number,
	cash: number,
}

export type Report = {
	start: number,
	before: { sessions: number, stage: number, played: number }, -- when they joined; played in seconds
	marks: { [string]: number }, -- the first time of something, seconds since joining
	step: string?, -- the last tutorial step done
	steps: { [string]: number }, -- when each was done, seconds since joining
	studios: { { id: string, at: number, played: number } }, -- played: seconds in all sessions together
	clients: { [string]: ClientCount },
	refused: { [string]: number }, -- clients who could not be let in, by reason
	plugs: number,
	unplugs: number,
	hints: number,
	failed: { [string]: number }, -- cables that did not fit, by rule
	cableGaps: { number }, -- seconds from one cable to the next
	acceptWaits: { number }, -- seconds a client stood in line before the player let them in
	startWaits: { number }, -- seconds from letting in to starting
	storeVisits: number,
	storeSeconds: number,
	storeSince: number?,
	earned: { [string]: number },
	spent: { [string]: number },
	bought: { string }, -- "what@minute", in order
	pause: { seconds: number, at: number, after: string }, -- the longest time without doing anything
	last: { what: string, at: number },
	lastPlug: number?,
}

local MAX_CABLE_GAP = 25 -- a longer one was a break, not a cable
local MAX_LIST = 80
local MAX_LINE = 700 -- Studio's log cuts a line at 1023 characters, with its own words in front

local SessionReport = {}

function SessionReport.new(now: number, before: { sessions: number, stage: number, played: number }): Report
	return {
		start = now,
		before = before,
		marks = {},
		step = nil,
		steps = {},
		studios = {},
		clients = {},
		refused = {},
		plugs = 0,
		unplugs = 0,
		hints = 0,
		failed = {},
		cableGaps = {},
		acceptWaits = {},
		startWaits = {},
		storeVisits = 0,
		storeSeconds = 0,
		storeSince = nil,
		earned = {},
		spent = {},
		bought = {},
		pause = { seconds = 0, at = 0, after = "join" },
		last = { what = "join", at = now },
		lastPlug = nil,
	}
end

local function add(counts: { [string]: number }, key: string, n: number)
	counts[key] = (counts[key] or 0) + n
end

local function keep(list: { any }, value: any)
	if #list < MAX_LIST then
		table.insert(list, value)
	end
end

-- The first time of something. True if it was.
function SessionReport.mark(r: Report, now: number, name: string): boolean
	if r.marks[name] then
		return false
	end
	r.marks[name] = now - r.start
	return true
end

-- A tutorial step was done.
function SessionReport.step(r: Report, now: number, stepId: string)
	r.step = stepId
	r.steps[stepId] = now - r.start
end

local function endPause(r: Report, now: number)
	local seconds = now - r.last.at
	if seconds > r.pause.seconds then
		r.pause = { seconds = seconds, at = r.last.at - r.start, after = r.last.what }
	end
end

-- The player asked the server for something (any remote).
function SessionReport.action(r: Report, now: number, what: string)
	endPause(r, now)
	r.last = { what = what, at = now }
end

function SessionReport.client(r: Report, archetypeId: string): ClientCount
	local count = r.clients[archetypeId]
	if not count then
		count = { came = 0, accepted = 0, declined = 0, lost = 0, paid = 0, great = 0, poor = 0, cash = 0 }
		r.clients[archetypeId] = count
	end
	return count
end

-- A client was let in by the player, after `waited` seconds in the line.
function SessionReport.accepted(r: Report, now: number, archetypeId: string, waited: number)
	SessionReport.client(r, archetypeId).accepted += 1
	keep(r.acceptWaits, math.max(0, waited))
	SessionReport.mark(r, now, "accept")
end

-- A session was started by the player, this long after the client was let in.
function SessionReport.started(r: Report, seconds: number)
	keep(r.startWaits, seconds)
end

function SessionReport.refused(r: Report, code: string)
	add(r.refused, code, 1)
end

function SessionReport.settled(r: Report, now: number, archetypeId: string, tier: string, pay: number)
	local count = SessionReport.client(r, archetypeId)
	count.paid += 1
	count.cash += pay
	count.great += if tier == "bonus" then 1 else 0
	count.poor += if tier == "poor" then 1 else 0
	SessionReport.mark(r, now, "pay")
end

-- A cable was plugged in by hand; `errors`: the rules it broke, empty if it fitted.
function SessionReport.cable(r: Report, now: number, errors: { string })
	if #errors > 0 then
		for _, code in errors do
			add(r.failed, code, 1)
		end
		return
	end
	r.plugs += 1
	SessionReport.mark(r, now, "cable")
	local before = r.lastPlug
	if before and now - before <= MAX_CABLE_GAP then
		keep(r.cableGaps, now - before)
	end
	r.lastPlug = now
end

function SessionReport.store(r: Report, now: number, inside: boolean)
	local since = r.storeSince
	if inside and not since then
		r.storeVisits += 1
		r.storeSince = now
		SessionReport.mark(r, now, "store")
	elseif not inside and since then
		r.storeSeconds += now - since
		r.storeSince = nil
	end
end

function SessionReport.cash(
	r: Report,
	now: number,
	spent: boolean,
	amount: number,
	kind: string,
	what: string
)
	add(if spent then r.spent else r.earned, kind, amount)
	if spent then
		keep(r.bought, string.format("%s@%.1f", what, (now - r.start) / 60))
		if kind == "Shop" then
			SessionReport.mark(r, now, "buy")
		end
	end
end

-- A studio was built; `played`: seconds the player has played in all sessions together.
function SessionReport.built(r: Report, now: number, studioId: string, played: number)
	table.insert(r.studios, { id = studioId, at = now - r.start, played = played })
end

function SessionReport.median(list: { number }): number?
	if #list == 0 then
		return nil
	end
	local sorted = table.clone(list)
	table.sort(sorted)
	local middle = #sorted // 2
	return if #sorted % 2 == 1 then sorted[middle + 1] else (sorted[middle] + sorted[middle + 1]) / 2
end

local function round(n: number?): number?
	return if n then math.floor(n * 10 + 0.5) / 10 else nil
end

local function rounded(map: { [string]: number }): { [string]: number }
	local out = {}
	for key, value in map do
		out[key] = round(value) :: number
	end
	return out
end

export type Finish = { cash: number, reputation: number, sessions: number, stage: number }

-- Everything as plain data, for one line of JSON (read by tools/report). Leaves the report as it is, so it
-- can be taken while the player still plays.
function SessionReport.summary(r: Report, now: number, finish: Finish): any
	local pause = r.pause
	if now - r.last.at > pause.seconds then
		pause = { seconds = now - r.last.at, at = r.last.at - r.start, after = r.last.what }
	end
	local studios = {}
	for _, s in r.studios do
		table.insert(studios, { id = s.id, at = round(s.at), played = round(s.played) })
	end
	return {
		v = 1,
		seconds = round(now - r.start),
		before = r.before,
		finish = finish,
		marks = rounded(r.marks),
		step = r.step,
		steps = rounded(r.steps),
		studios = studios,
		clients = r.clients,
		refused = r.refused,
		cables = {
			plugs = r.plugs,
			unplugs = r.unplugs,
			hints = r.hints,
			failed = r.failed,
			seconds = round(SessionReport.median(r.cableGaps)),
		},
		waits = {
			accept = round(SessionReport.median(r.acceptWaits)),
			start = round(SessionReport.median(r.startWaits)),
		},
		store = {
			visits = r.storeVisits,
			seconds = round(r.storeSeconds + (if r.storeSince then now - r.storeSince else 0)),
		},
		earned = r.earned,
		spent = r.spent,
		bought = r.bought,
		pause = { seconds = round(pause.seconds), at = round(pause.at), after = pause.after },
		last = { what = r.last.what, ago = round(now - r.last.at) },
	}
end

-- The summary as lines to print, short enough for Studio's log: "[PlaytestData] id#print part/parts <...>".
-- `print`: how often this session has been printed. tools/lib/Playtests puts them together again.
function SessionReport.lines(id: string, print: number, json: string): { string }
	local parts = math.ceil(#json / MAX_LINE)
	local list = {}
	for part = 1, parts do
		local text = string.sub(json, (part - 1) * MAX_LINE + 1, part * MAX_LINE)
		table.insert(list, string.format("[PlaytestData] %s#%d %d/%d <%s>", id, print, part, parts, text))
	end
	return list
end

return SessionReport
