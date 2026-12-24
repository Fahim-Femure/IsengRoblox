-- How long the game takes (PLAN_M2 K8): plays it with the real rules and config, without Roblox.
--
--   lune run tools/pace              60 minutes, average of several runs
--   lune run tools/pace 120          120 minutes
--   lune run tools/pace 60 single    only one client at a time, as in M1, to compare
--   lune run tools/pace 60 polite    never sends a client away
--   lune run tools/pace 60 staff     hires the staff at the end of ROUTE, and plays on
--   lune run tools/pace 90 rock/acoustic/podcast   gives the Garage, the Practice Room and the Band Room
--                                    these styles once they open ("none" for a studio without)
--   lune run tools/pace 60 away      the same, but then leaves the keyboard: what the staff earns alone
--
-- The player in here buys along ROUTE as soon as the Cash and reputation allow it, takes the best paying
-- client a free studio can serve, and does one thing at a time. HANDS says how long each thing takes.
-- These are guesses until a playtest measures them, so read the result as an order of size.
local process = require("@lune/process")

local Actions = require("../src/shared/game/Actions")
local Assign = require("../src/shared/clients/Assign")
local AutoPatch = require("../src/shared/signal/AutoPatch")
local Queue = require("../src/shared/clients/Queue")
local Quests = require("../src/shared/quests/Quests")
local Route = require("../src/shared/clients/Route")
local Schema = require("../src/shared/save/Schema")
local Score = require("../src/shared/signal/Score")
local Session = require("../src/shared/clients/Session")
local Sessions = require("../src/shared/clients/Sessions")
local Walk = require("../src/shared/clients/Walk")
local Style = require("../src/shared/clients/Style")
local archetypes = require("../src/shared/config/archetypes")
local economy = require("../src/shared/config/economy")
local plot = require("../src/shared/config/plot")
local studios = require("../src/shared/config/studios")
local styles = require("../src/shared/config/styles")

local HANDS = {
	accept = 4, -- open the list, read, accept
	decline = 2, -- one client the studios cannot serve, once the line is full
	start = 2, -- press Start session
	visit = 3, -- go to another studio first
	trip = 25, -- to the Music Store and back
	item = 8, -- buy one thing and place it
	cable = 5, -- one cable
}
local SEEDS = 8
local BEGIN = 1798070400 -- a day begins, so all quests fall into one
local PLOT_INDEX = 1 -- an ordinary plot, with a station on both sides

-- What the player buys, in this order. `for_`: the client the studio is wired for afterwards.
local ROUTE = {
	{
		name = "Garage Booth: first gear",
		studio = "garage_booth",
		for_ = "solo_acoustic",
		buy = economy.firstGear,
	},
	{ name = "Garage Booth: posters", studio = "garage_booth", buy = { "poster_band", "poster_band" } },
	{
		name = "Premium cables",
		studio = "garage_booth",
		for_ = "solo_acoustic",
		buy = { "xlr_premium", "ts_premium" },
	},
	{ name = "Practice Room", studio = "practice_room", buy = { "practice_room" } },
	{
		name = "Practice Room: gear for a duo",
		studio = "practice_room",
		for_ = "garage_duo",
		buy = { "mic_dynamic", "guitar_basic", "amp_basic", "mixer_4ch", "speaker_small", "power_strip_4" },
	},
	{
		name = "Practice Room: rug and poster",
		studio = "practice_room",
		buy = { "rug_round", "poster_band" },
	},
	{
		name = "Practice Room: second mic",
		studio = "practice_room",
		for_ = "podcast_duo",
		buy = { "mic_dynamic" },
	},
	{
		name = "Practice Room: for a synth duo",
		studio = "practice_room",
		for_ = "synth_duo",
		buy = { "synth", "controller" },
	},
	{ name = "Band Room", studio = "band_room", buy = { "band_room" } },
	{
		name = "Band Room: gear for a trio",
		studio = "band_room",
		for_ = "punk_trio",
		buy = {
			"drum_kit",
			"mic_dynamic",
			"bass",
			"guitar_basic",
			"guitar_basic",
			"amp_basic",
			"amp_basic",
			"mixer_8ch",
			"speaker_small",
			"power_strip_6",
		},
	},
	{
		name = "Band Room: rugs and a lamp",
		studio = "band_room",
		buy = { "rug_round", "rug_round", "lamp_floor" },
	},
	{
		name = "Band Room: for a cover band",
		studio = "band_room",
		for_ = "cover_band",
		buy = { "mic_dynamic", "keyboard" },
	},
	{
		name = "Band Room: for a jazz quartet",
		studio = "band_room",
		for_ = "jazz_quartet",
		buy = { "piano", "mic_condenser" },
	},
}

local HIRE = {
	{ name = "Technician", hire = "technician" },
	{ name = "Receptionist", hire = "receptionist" },
}

local ctx = Actions.context()
local archetypeById, shopFor = {}, {}
for _, a in archetypes do
	archetypeById[a.id] = a
end
for id, item in ctx.shop do
	shopFor[item.refId] = id
end

local function seconds(points): number
	local list = {}
	for _, p in points do
		table.insert(list, { x = p.x, y = 0, z = p.z })
	end
	return Walk.new(list).length / plot.visitors.speed
end

local function walkToQueue(side: number, place: number): number
	local way = Route.approach(PLOT_INDEX, side)
	local points = Route.toQueue(way[1], place, way)
	table.insert(points, 1, way[1])
	return seconds(points)
end

local function walkToStudio(studio): number
	local way = Route.approach(PLOT_INDEX, 1)
	local here = Route.queue(1)
	local points = Route.toStudio(here, studio.id, studio.size[1], {}, way)
	table.insert(points, 1, here)
	return seconds(points) + 1
end

local function requirement(archetype)
	return { id = archetype.id, displayName = archetype.displayName, items = archetype.items }
end

-- Puts an item on the first place that will have it, from the back of the room to the front.
local function placeSomewhere(data, itemId: string, studio)
	for z = studio.size[2] - 1, 1, -1 do
		for x = 1, studio.size[1] - 1 do
			if Actions.place(data, ctx, itemId, studio.id, x, z, 0) then
				return
			end
		end
	end
	error("no room in " .. studio.id)
end

local function plan(data, studioId: string, archetype)
	local cables = {}
	for id in data.cables do
		table.insert(cables, id)
	end
	return AutoPatch.plan(Actions.buildGraph(data, ctx, studioId), requirement(archetype), cables)
end

-- Plugs everything in for this client. Returns the number of cables pulled and plugged.
local function wire(data, studioId: string, archetype): number
	local steps = plan(data, studioId, archetype)
	for _, step in steps do
		if step.kind == "unplug" then
			assert(Actions.disconnect(data, studioId, step.at))
		else
			local result = Actions.connect(data, ctx, studioId, step.from, step.to, step.cableId)
			assert(result and result.ok, "a planned cable was refused")
		end
	end
	return #steps
end

local function evaluate(data, studioId: string, archetype)
	return Score.evaluate(Actions.buildGraph(data, ctx, studioId), requirement(archetype))
end

local function costOf(data, step): (number, boolean)
	if step.hire then
		return ctx.staff[step.hire].price, true
	end
	local buy = step.buy
	local copy =
		{ reputation = data.reputation, studios = data.studios, cables = data.cables, stats = data.stats }
	copy.inventory = { items = table.clone(data.inventory.items), nextId = data.inventory.nextId }
	local total = 0
	for i, refId in buy do
		local price = Actions.price(copy, ctx, shopFor[refId])
		if not price then
			return math.huge, false
		end
		total += price
		copy.inventory.items["planned" .. i] = { defId = refId } -- the next one costs more
	end
	return total, true
end

-- Buys one step of the route. Returns how long that keeps the player busy.
local function follow(data, step): number
	if step.hire then
		assert(Actions.hire(data, ctx, step.hire))
		return HANDS.visit + HANDS.accept
	end
	local studio = ctx.studios[step.studio]
	local time = 0
	for _, refId in step.buy do
		local bought = assert(Actions.buy(data, ctx, shopFor[refId]))
		if bought.itemId then
			placeSomewhere(data, bought.itemId, studio)
		end
		time += HANDS.item
	end
	if step.for_ then
		time += wire(data, step.studio, archetypeById[step.for_]) * HANDS.cable
	end
	return time + (if ctx.studios[step.buy[1]] then 0 else HANDS.trip)
end

local function play(seed: number, minutes: number, mode: string, route)
	local wanted = string.split(mode, "/") -- styles, by stage
	local single, polite = mode == "single", mode == "polite"
	local data = Schema.template()
	Actions.claim(data, ctx, PLOT_INDEX)
	local queue = Queue.new(economy.queue, 0, seed)
	local active = Sessions.new()
	local freeAt, nextStep, viewed = 20, 1, "garage_booth" -- choosing a plot takes a moment
	local reached, income = {}, {}
	local declined = 0
	local quested, questTimes = 0, {} -- Cash from quests, and when each was done
	local deskFree = 0 -- when the receptionist has time again

	for now = 1, minutes * 60 do
		local owned = {}
		for _, studio in studios do
			local s = data.studios[studio.id]
			if s and s.unlocked then
				table.insert(owned, studio)
			end
		end
		if nextStep == 1 then
			queue.nextArrival = now + economy.queue.firstArrivalSeconds -- nobody comes before the first gear
		end
		local force = if data.stats.sessions == 0 then "solo_acoustic" else nil
		Quests.refresh(data, BEGIN + now, seed, Actions.servable(data, archetypes, {}))
		local gap = Queue.gap(economy.queue, #owned)
		local servable = Actions.servable(data, archetypes, active)
		local result = Queue.tick(queue, now, data.reputation, archetypes, {
			force = force,
			gap = gap,
			servable = servable,
			playing = Sessions.kinds(active),
			drawn = Actions.drawn(data, archetypes),
			draw = styles.draw,
		})
		for _, w in result.arrived do
			w.arrivedAt = now + walkToQueue(w.id % 2 + 1, table.find(queue.waiting, w) or 1)
		end
		for _, entry in active do
			if entry.session.state == "waiting" and now >= entry.seatAt then
				Session.seat(entry.session)
			end
		end
		for _, entry in Sessions.finished(active, now) do
			local id = entry.session.studioId
			local before = data.cash
			local paid = Actions.settle(
				data,
				ctx,
				entry.archetype,
				evaluate(data, id, entry.archetype),
				Actions.comfort(data, ctx, id)
			)
			local minute = now // 60 + 1
			income[minute] = (income[minute] or 0) + data.cash - before
			Quests.record(data, { pay = paid.pay, tier = paid.tier, archetypeId = entry.archetype.id })
			for _, span in { "daily", "weekly" } do
				for index = 1, #data.quests[span] do
					local cash = Quests.claim(data, span, index)
					if cash then
						quested += cash
						table.insert(questTimes, now)
					end
				end
			end
			Sessions.close(active, id)
		end

		for _, studio in owned do
			local style = Style.get(wanted[studio.stage])
			if style and not Actions.styleOf(data, studio.id) then
				Actions.setStyle(data, ctx, studio.id, style.id, active[studio.id] ~= nil)
			end
		end
		local rooms = {}
		for _, studio in owned do
			table.insert(rooms, {
				id = studio.id,
				defIds = Actions.placedDefs(data, studio.id),
				busy = active[studio.id] ~= nil,
				style = Actions.styleOf(data, studio.id),
			})
		end
		-- Takes a client in. Returns how long the wiring keeps the player busy.
		local function admit(w, studioId: string, from: number): number
			local archetype = Style.apply(archetypeById[w.archetypeId], Actions.styleOf(data, studioId))
			Queue.take(queue, w.id)
			local cables = wire(data, studioId, archetype)
			Sessions.open(active, {
				session = Session.new(w.id, w.archetypeId, studioId),
				archetype = archetype,
				seatAt = math.max(from, w.arrivedAt) + walkToStudio(ctx.studios[studioId]),
			})
			return if Actions.onDuty(data, "technician") then 0 else cables * HANDS.cable
		end

		if Actions.onDuty(data, "receptionist") and now >= deskFree then
			local seated = nil
			for _, entry in active do
				seated = if entry.session.state == "seated" then entry else seated
			end
			if seated then
				Session.start(seated.session, now, seated.archetype.sessionSeconds)
				deskFree = now + economy.receptionistSeconds
			else
				local line = {}
				for _, w in queue.waiting do
					if now >= w.arrivedAt then
						table.insert(line, w)
					end
				end
				local w, studioId = Assign.best(line, rooms, archetypeById)
				if w then
					admit(w, studioId, now)
					deskFree = now + economy.receptionistSeconds
				end
			end
		end
		if now >= freeAt then
			local step = route[nextStep]
			local cost, possible = math.huge, false
			if step then
				cost, possible = costOf(data, step)
			end
			local seated = nil
			for _, entry in active do
				if entry.session.state == "seated" then
					seated = entry
				end
			end
			-- A studio is only rewired between two clients.
			if step and possible and data.cash >= cost and not (step.for_ and active[step.studio]) then
				freeAt = now + follow(data, step)
				reached[nextStep] = freeAt
				nextStep += 1
				if mode == "away" and nextStep > #route then
					freeAt = math.huge
				end
			elseif seated then
				local id = seated.session.studioId
				freeAt = now + HANDS.start + (if id == viewed then 0 else HANDS.visit)
				viewed = id
				Session.start(seated.session, freeAt, seated.archetype.sessionSeconds)
			elseif not single or Sessions.count(active) == 0 then
				local best, bestStudio, bestPay = nil, nil, 0
				local hopeless = nil
				for _, w in queue.waiting do
					local archetype = archetypeById[w.archetypeId]
					local id, verdict = Assign.choose(rooms, archetype, nil)
					local pay = if id then Assign.payIn(rooms, archetype, id) else 0
					if id and verdict == "OK" then
						-- Worth the work: Cash per second the client keeps the player busy.
						local cables = if Actions.onDuty(data, "technician")
							then 0
							else #plan(data, id, archetype)
						pay /= HANDS.accept + HANDS.start + HANDS.visit + cables * HANDS.cable
					end
					if id and verdict == "OK" and pay > bestPay then
						best, bestStudio, bestPay = w, id, pay
					elseif verdict == "UNFIT" then
						hopeless = hopeless or w
					end
				end
				if best and bestStudio then
					freeAt = now + HANDS.accept
					freeAt += admit(best, bestStudio, freeAt)
				elseif hopeless and not polite and #queue.waiting >= economy.queue.maxSize then
					Queue.decline(queue, hopeless.id)
					freeAt = now + HANDS.decline
					declined += 1
				end
			end
		end
	end
	return {
		reached = reached,
		income = income,
		data = data,
		declined = declined,
		quested = quested,
		questTimes = questTimes,
	}
end

local minutes = tonumber(process.args[1]) or 60
local mode = process.args[2] or "normal"
local route = table.clone(ROUTE)
if mode == "staff" or mode == "away" then
	table.move(HIRE, 1, #HIRE, #route + 1, route)
end
local runs = {}
for seed = 1, SEEDS do
	table.insert(runs, play(seed * 7919, minutes, mode, route))
end

print(string.format("%d runs of %d minutes, %s", SEEDS, minutes, mode))
for index, step in route do
	local total, n = 0, 0
	for _, run in runs do
		if run.reached[index] then
			total += run.reached[index]
			n += 1
		end
	end
	local when = if n > 0 then string.format("%5.1f min", total / n / 60) else "  never  "
	print(
		string.format(
			"  %s  %-32s %s",
			when,
			step.name,
			if n < SEEDS then string.format("(%d of %d runs)", n, SEEDS) else ""
		)
	)
end
local last, sessions, cash, declined = 0, 0, 0, 0
local window = math.min(15, minutes)
for _, run in runs do
	for minute = minutes - window + 1, minutes do
		last += run.income[minute] or 0
	end
	sessions += run.data.stats.sessions
	cash += run.data.stats.revenue
	declined += run.declined
end
print(string.format("  last %d minutes: %.0f Cash per minute", window, last / SEEDS / window))
print(
	string.format(
		"  %.0f sessions, %.0f sent away, %.0f Cash earned, reputation %d in the first run",
		sessions / SEEDS,
		declined / SEEDS,
		cash / SEEDS,
		runs[1].data.reputation
	)
)
local quested, done = 0, {}
for _, run in runs do
	quested += run.quested
	for i, at in run.questTimes do
		done[i] = done[i] or { total = 0, n = 0 }
		done[i].total += at
		done[i].n += 1
	end
end
local times = {}
for _, d in done do
	table.insert(times, string.format("%.0f (%d of %d runs)", d.total / d.n / 60, d.n, SEEDS))
end
print(string.format("  quests: %.0f Cash, done at minute %s", quested / SEEDS, table.concat(times, ", ")))
