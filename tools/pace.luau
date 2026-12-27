-- How long the game takes (PLAN_M2 K8): plays it with the real rules and config, without Roblox.
--
--   lune run tools/pace              60 minutes, average of several runs
--   lune run tools/pace 120          120 minutes
-- Words after the minutes, in any order:
--   single        only one client at a time, as in M1, to compare
--   polite        never sends a client away
--   staff         hires and trains the staff along the way (HIRE)
--   away          the same, and leaves the keyboard at the end of the route: what the staff earns alone
--   nobands       without the special bands, to compare
--   collect       buys the gear of every special band as soon as the Cash is there, before anything else
--   more          after the route four more Pro Studios with their gear
--   stage3        stops the route at the studio of this stage, and plays on
--   cities        moves to the next city as soon as that is allowed, and spends the Brand Equity on the
--                 cheapest bonus; "cities=pay" on one bonus only, "cities=none" on nothing
--   late          with cities: finishes the whole route before moving
--   robux=cash2x+rush   these passes and boosts (config/robux) on all the time
--   runs2         as many runs; several scenarios at the same time then take less time
--   rock/acoustic/podcast   styles for the studios in their order, once they open ("none" for one without)
--
-- The player in here buys along ROUTE as soon as the Cash and reputation allow it, takes the best paying
-- client a free studio can serve, and does one thing at a time. HANDS says how long each thing takes.
-- These are guesses until a playtest measures them, so read the result as an order of size.
local process = require("@lune/process")

local Actions = require("../src/shared/game/Actions")
local Assign = require("../src/shared/clients/Assign")
local AutoPatch = require("../src/shared/signal/AutoPatch")
local Bands = require("../src/shared/clients/Bands")
local City = require("../src/shared/city/City")
local Encore = require("../src/shared/clients/Encore")
local Income = require("../src/shared/clients/Income")
local Queue = require("../src/shared/clients/Queue")
local Quests = require("../src/shared/quests/Quests")
local Robux = require("../src/shared/robux/Robux")
local Regulars = require("../src/shared/clients/Regulars")
local Route = require("../src/shared/clients/Route")
local Schema = require("../src/shared/save/Schema")
local Session = require("../src/shared/clients/Session")
local Sessions = require("../src/shared/clients/Sessions")
local Walk = require("../src/shared/clients/Walk")
local Style = require("../src/shared/clients/Style")
local bandConfig = require("../src/shared/config/bands")
local cityConfig = require("../src/shared/config/cities")
local economy = require("../src/shared/config/economy")
local plot = require("../src/shared/config/plot")
local Money = require("../src/shared/economy/Money")
local Needs = require("../src/shared/studio/Needs")
local Site = require("../src/shared/plot/Site")
local Studios = require("../src/shared/studio/Studios")
local styles = require("../src/shared/config/styles")

local HANDS = {
	accept = 4, -- open the list, read, accept
	decline = 2, -- one client the studios cannot serve, once the line is full
	start = 2, -- press Start session
	visit = 3, -- go to another studio first
	trip = 25, -- to the Music Store and back
	item = 8, -- buy one thing and place it
	cable = 5, -- one cable
	build = 12, -- find a place for a studio and see it go up
}
local SEEDS = if (tonumber(process.args[1]) or 60) > 150 then 4 else 8 -- long runs even out by themselves
for _, word in process.args do
	SEEDS = tonumber(string.match(word, "^runs(%d+)$")) or SEEDS
end
local BEGIN = 1798070400 -- a day begins, so all quests fall into one
local PLOT_INDEX = 1 -- an ordinary plot, with a station on both sides

-- What the player buys, in this order. `for_`: the client the studio is wired for afterwards.
local ROUTE = {
	{ name = "Garage Booth", studio = "garage_booth", buy = { "garage_booth" } },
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
		buy = Needs.recipe(Bands.directory.garage_duo), -- what the game tells the player to buy (D69)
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
		buy = { "mic_dynamic", "mixer_4ch" },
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
		buy = Needs.recipe(Bands.directory.punk_trio),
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
	{ name = "Recording Studio", studio = "recording_studio", buy = { "recording_studio" } },
	{
		name = "Recording Studio: for a pop group",
		studio = "recording_studio",
		for_ = "pop_group",
		buy = Needs.recipe(Bands.directory.pop_group), -- what the HUD asks for (D71)
	},
	{
		name = "Recording Studio: better gear",
		studio = "recording_studio",
		for_ = "pop_group",
		buy = {
			"mixer_16ch",
			"monitor",
			"power_strip_6",
			"mic_broadcast",
			"mic_broadcast",
			"mic_broadcast",
			"mic_broadcast",
			"rug_round",
			"rug_round",
			"diffuser",
			"diffuser",
			"bass_trap",
			"bass_trap",
			"bass_trap",
		},
	},
	{
		name = "Recording Studio: and for a trio",
		studio = "recording_studio",
		for_ = "punk_trio",
		buy = {
			"drum_kit",
			"bass",
			"guitar_basic",
			"guitar_basic",
			"amp_basic",
			"amp_basic",
			"power_strip_6",
		},
	},
	{ name = "Pro Studio", studio = "pro_studio", buy = { "pro_studio" } },
	{
		name = "Pro Studio: for a pop group",
		studio = "pro_studio",
		for_ = "pop_group",
		buy = {
			"mixer_16ch",
			"monitor",
			"power_strip_6",
			"keyboard",
			"backing_player",
			"mic_broadcast",
			"mic_broadcast",
			"mic_broadcast",
			"mic_condenser",
			"rug_round",
			"rug_round",
			"diffuser",
			"diffuser",
			"bass_trap",
			"bass_trap",
			"bass_trap",
		},
	},
	{
		name = "Pro Studio: for jazz and a trio",
		studio = "pro_studio",
		for_ = "jazz_quartet",
		buy = {
			"drum_kit",
			"bass",
			"piano",
			"guitar_basic",
			"guitar_basic",
			"amp_basic",
			"amp_basic",
			"power_strip_6",
		},
	},
}

-- Four more of the largest, each with the gear of the first ("more").
local MORE = {}
for i = 2, 5 do
	local id = "pro_studio_" .. i
	table.insert(MORE, { name = "Pro Studio " .. i, studio = id, buy = { id } })
	for _, step in ROUTE do
		if step.studio == "pro_studio" and step.for_ then
			local name = string.gsub(step.name, "Pro Studio", "Pro Studio " .. i)
			table.insert(MORE, { name = name, studio = id, for_ = step.for_, buy = step.buy })
		end
	end
end

-- With staff: each of these before the first step of ROUTE that starts with `before`.
local HIRE = {
	{ name = "Technician", hire = "technician", before = "Band Room" },
	{ name = "Receptionist", hire = "receptionist", before = "Band Room" },
	{ name = "Technician, level 2", train = "technician", before = "Pro Studio" },
	{ name = "Receptionist, level 2", train = "receptionist", before = "Pro Studio" },
	{ name = "Technician, level 3", train = "technician" },
	{ name = "Receptionist, level 3", train = "receptionist" },
}

local ctx = Actions.context()
local archetypeById, shopFor = Bands.directory, {}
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

-- How long a client walks, on the usual plot: the studios are where they are offered first.
local USUAL = {}
for _, kind in Studios.types do
	table.insert(USUAL, Site.of(kind.id, (plot.usual :: any)[kind.id]))
end
local BLOCKS = Site.blocks(USUAL)

local function walkToQueue(side: number, place: number): number
	local way = Route.approach(PLOT_INDEX, side)
	local points = Route.toQueue(way[1], place, way, BLOCKS)
	table.insert(points, 1, way[1])
	return seconds(points)
end

local function walkToStudio(studio): number
	local way = Route.approach(PLOT_INDEX, 1)
	local here = Route.queue(1)
	local points = Route.toStudio(here, Site.find(USUAL, studio.typeId) :: any, {}, way, BLOCKS)
	table.insert(points, 1, here)
	return seconds(points) + 1
end

local function requirement(archetype)
	return { id = archetype.id, displayName = archetype.displayName, items = archetype.items }
end

-- Puts an item on the first place that will have it, from the back of the room to the front; mixers and
-- speakers in the control room, if there is one.
local function placeSomewhere(data, itemId: string, studio)
	local def = ctx.catalog.devices[data.inventory.items[itemId].defId]
	local inFront = def and studio.control and (def.kind == "mixer" or def.kind == "output")
	for z = if inFront then studio.control else studio.size[2] - 1, 1, -1 do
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
	return Actions.evaluate(data, ctx, studioId, requirement(archetype))
end

local function costOf(data, step): (number, boolean)
	if step.hire then
		return Actions.staffPrice(data, ctx, step.hire), true
	elseif step.train then
		return (Actions.nextLevel(data, ctx, step.train) :: any).price, true
	end
	local buy = step.buy
	local copy =
		{ reputation = data.reputation, studios = data.studios, cables = data.cables, city = data.city }
	copy.inventory = { items = table.clone(data.inventory.items), nextId = data.inventory.nextId }
	local total = 0
	for i, refId in buy do
		if Studios.def(refId) then
			return Actions.studioPrice(data, Studios.typeOf(refId)), true
		end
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
	elseif step.train then
		assert(Actions.train(data, ctx, step.train))
		return HANDS.visit + HANDS.accept
	end
	local studio = ctx.studios[step.studio]
	local time = 0
	for _, refId in step.buy do
		if Studios.def(refId) then
			local typeId = Studios.typeOf(refId)
			local wish = (plot.usual :: any)[typeId]
			local spot = assert(Site.nearest(typeId, wish, Site.list(data.studios)), "the plot is full")
			assert(Actions.build(data, ctx, typeId, spot))
			return HANDS.build
		end
		local bought = assert(Actions.buy(data, ctx, shopFor[refId]))
		if bought.itemId then
			placeSomewhere(data, bought.itemId, studio)
		end
		time += HANDS.item
	end
	if step.for_ then
		time += wire(data, step.studio, archetypeById[step.for_]) * HANDS.cable
	end
	return time + HANDS.trip
end

-- Somebody who came along from the last city needs no hiring.
local function isDone(data, step): boolean
	if step.hire then
		return Actions.levelOf(data, step.hire) > 0
	elseif step.train then
		return Actions.levelOf(data, step.train) >= tonumber(string.match(step.name, "%d"))
	end
	return false
end

local function spend(data, how: string)
	while how ~= "none" do
		local best, least = nil, math.huge
		for _, bonus in cityConfig.bonuses do
			local cost = City.nextCost(data.city, bonus.id)
			if cost and cost < least and (how == "all" or how == bonus.id) then
				best, least = bonus.id, cost
			end
		end
		if not best or not Actions.buyBonus(data, best) then
			return
		end
	end
end

local function play(seed: number, minutes: number, words, route)
	local wanted = words.styles
	local single, polite = words.single, words.polite
	local data = Schema.template()
	Actions.claim(data, ctx, PLOT_INDEX)
	for key in words.robux do
		local product = Robux.get(key)
		data.boosts[key] = if product and product.minutes then 1 else nil
	end
	local queue = Queue.new(economy.queue, 0, seed)
	local active = Sessions.new()
	local freeAt, nextStep, viewed = 20, 1, "garage_booth" -- choosing a plot takes a moment
	local reached, income = {}, {}
	local declined = 0
	local quested, questTimes = 0, {} -- Cash from quests, and when each was done
	-- `could`: how often the Cash for their gear was there when they had played, and of how many
	local bands = {
		came = {},
		played = 0,
		cash = 0,
		first = nil :: number?,
		could = {},
		of = {},
		bought = 0,
		purse = nil :: number?,
	}
	local cities, arrivedAt = {}, 0 -- each city that was left: minutes, sessions, revenue, equity
	local opened = {} -- stage -> seconds after arriving in this city
	local chance = seed
	local function roll(): number
		chance = (chance * 48271) % 2147483647
		return chance / 2147483647
	end
	local deskFree, techFree = 0, 0 -- when the receptionist and the technician have time again

	for now = 1, minutes * 60 do
		if
			words.cities
			and now >= freeAt
			and Actions.canMove(data, ctx)
			and (nextStep > #route or not words.late)
		then
			local left = data.city
			local entry = {
				seconds = now - arrivedAt,
				sessions = left.sessions,
				revenue = left.revenue,
				cash = data.cash,
				step = nextStep,
				opened = opened,
			}
			opened = {}
			entry.equity = assert(Actions.move(data, ctx, City.choices(left)[1]))
			spend(data, words.cities)
			table.insert(cities, entry)
			queue, active = Queue.new(economy.queue, now, seed + now), Sessions.new()
			freeAt, nextStep, viewed, arrivedAt = now + 20, 1, "garage_booth", now
			deskFree, techFree = 0, 0
		end
		while route[nextStep] and isDone(data, route[nextStep]) do
			nextStep += 1
		end
		local owned = Studios.owned(data.studios)
		for _, studio in owned do
			opened[studio.stage] = opened[studio.stage] or now - arrivedAt
		end
		if nextStep <= 2 then
			queue.nextArrival = now + economy.queue.firstArrivalSeconds -- nobody comes before the first gear
		end
		local archetypes = City.clients(data.city.id)
		local force = if data.city.sessions == 0 then "solo_acoustic" else nil
		Quests.refresh(data, BEGIN + now, seed, Actions.servable(data, archetypes, {}))
		local gap = Queue.gap(economy.queue, #owned) * City.gapMult(data.city) * Robux.gapMult(data.boosts)
		local servable = Actions.servable(data, archetypes, active)
		local result = Queue.tick(queue, now, data.reputation, archetypes, {
			force = force,
			gap = gap,
			servable = servable,
			playing = Sessions.kinds(active),
			drawn = Actions.drawn(data, archetypes),
			draw = styles.draw,
			extra = Robux.places(words.robux),
		})
		if not words.nobands then
			local here = false
			for _, w in queue.waiting do
				here = here or w.special == true
			end
			for _, entry in active do
				here = here or Bands.gradeOf(entry.archetype.id) ~= nil
			end
			local bandId = Encore.tick(data.bands, 1, {
				stage = Actions.stageOf(data, ctx),
				city = data.city.id,
				prestiged = data.city.moves > 0,
				here = here,
				servable = function()
					return Actions.servable(data, Bands.list, active)
				end,
			}, roll)
			if bandId then
				table.insert(result.arrived, Queue.join(queue, bandId, now, bandConfig.patienceSeconds))
				local grade = (Bands.gradeOf(bandId) :: any).id
				bands.came[grade] = (bands.came[grade] or 0) + 1
				bands.first = bands.first or now
			end
		end
		local here: { [string]: boolean } = {}
		for _, entry in active do
			here[entry.npc] = true
		end
		for _, w in queue.waiting do
			here[(w :: any).npc or ""] = true
		end
		for _, w in result.arrived do
			local people = Regulars.speakers(archetypeById[w.archetypeId])
			if not w.special then
				(w :: any).npc = Regulars.choose(people, w.id, here, data.regulars)
				here[(w :: any).npc] = true
			end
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
				Actions.comfort(data, ctx, id),
				words.robux,
				if entry.npc ~= "" then entry.npc else nil
			)
			local minute = now // 60 + 1
			income[minute] = (income[minute] or 0) + data.cash - before
			if Bands.gradeOf(entry.archetype.id) then
				bands.played += 1
				bands.cash += paid.pay
				local grade = (Bands.gradeOf(entry.archetype.id) :: any).id
				local can = Actions.bandGearPrice(data, entry.archetype.id) ~= nil
				bands.purse = bands.purse or data.cash
				bands.of[grade] = (bands.of[grade] or 0) + 1
				bands.could[grade] = (bands.could[grade] or 0) + (if can then 1 else 0)
				if words.collect and can then
					bands.bought += 1
					Actions.buyBandGear(data, entry.archetype.id, bands.bought, now)
				end
			end
			local kind = Bands.kindOf(entry.archetype)
			Quests.record(data, { pay = paid.pay, tier = paid.tier, archetypeId = kind })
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
			local archetype =
				Style.apply(archetypeById[w.archetypeId], Actions.styleOf(data, studioId), studioId)
			Queue.take(queue, w.id)
			local cables = wire(data, studioId, archetype)
			local speed = Actions.wiringSpeed(data, ctx, words.robux)
			local helped = speed ~= nil
			if speed then -- one studio after the other
				techFree = math.max(techFree, from) + cables / speed
			end
			local there = math.max(from, w.arrivedAt) + walkToStudio(ctx.studios[studioId])
			Sessions.open(active, {
				session = Session.new(w.id, w.archetypeId, studioId),
				archetype = archetype,
				npc = w.npc or "",
				seatAt = if helped then math.max(there, techFree) else there,
			})
			for _, room in rooms do
				room.busy = room.busy or room.id == studioId
			end
			return if helped then 0 else cables * HANDS.cable
		end

		-- Everybody who waits, as clients/Assign sees them.
		local function lineAt(at: number): { any }
			local line = {}
			for _, w in queue.waiting do
				local entry = table.clone(w)
				entry.holds = Assign.holds(w.special, w.arrivedAt, at)
				table.insert(line, entry)
			end
			return line
		end

		if Actions.onDuty(data, "receptionist") and now >= deskFree then
			local seated = nil
			for _, entry in active do
				seated = if entry.session.state == "seated" then entry else seated
			end
			if seated then
				Session.start(seated.session, now, seated.archetype.sessionSeconds)
				deskFree = now + Actions.workOf(data, ctx, "receptionist")
			else
				local w, studioId = Assign.best(lineAt(now), rooms, archetypeById, function(one)
					return now >= one.arrivedAt
				end)
				if w then
					admit(w, studioId, now)
					deskFree = now + Actions.workOf(data, ctx, "receptionist")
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
				reached[nextStep] = reached[nextStep] or freeAt
				nextStep += 1
				if words.away and nextStep > #route then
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
				local places = Assign.plan(lineAt(now), rooms, archetypeById, nil)
				for _, w in queue.waiting do
					local archetype = archetypeById[w.archetypeId]
					local id, verdict = places[w.id].studioId, places[w.id].verdict
					local pay = if id then Assign.payIn(rooms, archetype, id) else 0
					if id and verdict == "OK" then
						-- Worth the work: Cash per second the client keeps the player busy.
						local cables = if Actions.wiringSpeed(data, ctx, words.robux)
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
		bands = bands,
		cities = cities,
	}
end

local minutes = tonumber(process.args[1]) or 60
local words: any, lastStage = { styles = {}, robux = {} }, 5
for i = 2, #process.args do
	local word = process.args[i]
	local stage = tonumber(string.match(word, "^stage(%d)$"))
	local how = string.match(word, "^cities=?(%a*)$")
	local bought = string.match(word, "^robux=([%w_+]+)$")
	if stage then
		lastStage = stage
	elseif bought then
		for _, key in string.split(bought, "+") do
			words.robux[key] = true
		end
	elseif how then
		words.cities = if how == "" then "all" else how
	elseif string.find(word, "/") then
		words.styles = string.split(word, "/")
	else
		words[word] = true
	end
end
local route = {}
local function hireBefore(name: string?)
	for _, step in HIRE do
		if (words.staff or words.away) and step.before == name then
			table.insert(route, step)
		end
	end
end
for _, step in ROUTE do
	if ctx.studios[step.studio].stage <= lastStage then
		if not step.for_ then
			hireBefore(step.name)
		end
		table.insert(route, step)
	end
end
for _, step in if words.more then MORE else {} do
	table.insert(route, step)
end
for _, step in HIRE do -- whoever the route did not get to
	local stage = if step.train
		then ctx.staff[step.train].upgrades[tonumber(string.match(step.name, "%d")) - 1].stage
		else 0
	if (words.staff or words.away) and stage <= lastStage and not table.find(route, step) then
		table.insert(route, step)
	end
end
local runs = {}
for seed = 1, SEEDS do
	table.insert(runs, play(seed * 7919, minutes, words, route))
end

print(string.format("%d runs of %d minutes %s", SEEDS, minutes, table.concat(process.args, " ", 2)))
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
print(string.format("  last %d minutes: %s Cash per minute", window, Money.short(last / SEEDS / window)))
do -- what the boards over the studios promise at the end (clients/Income)
	local promised = 0
	for _, run in runs do
		for _, studio in Studios.owned(run.data.studios) do
			promised += Income.of(run.data, ctx, studio.id, words.robux) * 60
		end
	end
	local share = promised / math.max(1, last / window)
	print(
		string.format(
			"  the boards say %s Cash per minute, %.2f times that",
			Money.short(promised / SEEDS),
			share
		)
	)
end
print(
	string.format(
		"  %.0f sessions, %.0f sent away, %s Cash earned, reputation %d in the first run",
		sessions / SEEDS,
		declined / SEEDS,
		Money.short(cash / SEEDS),
		runs[1].data.reputation
	)
)
for index = 1, if words.cities then 12 else 0 do
	local n, sum = 0, { seconds = 0, sessions = 0, revenue = 0, equity = 0, cash = 0, step = 0 }
	local opened = {}
	for _, run in runs do
		local city = run.cities[index]
		if city then
			n += 1
			for key in sum do
				sum[key] += city[key]
			end
			for stage, at in city.opened do
				opened[stage] = (opened[stage] or 0) + at
			end
		end
	end
	if n > 0 then
		local steps = {}
		for stage = 2, #Studios.types do
			table.insert(steps, if opened[stage] then string.format("%.0f", opened[stage] / n / 60) else "-")
		end
		print(
			string.format(
				"  city %d: left after %.0f min (%d of %d runs), %.0f sessions, %s Cash earned, %s in hand, %.1f Brand Equity, %.0f of %d steps, studios 2-5 at minute %s",
				index,
				sum.seconds / n / 60,
				n,
				SEEDS,
				sum.sessions / n,
				Money.short(sum.revenue / n),
				Money.short(sum.cash / n),
				sum.equity / n,
				sum.step / n - 1,
				#route,
				table.concat(steps, " ")
			)
		)
	end
end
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
print(
	string.format(
		"  quests: %s Cash, done at minute %s",
		Money.short(quested / SEEDS),
		table.concat(times, ", ")
	)
)
if not words.nobands then
	local parts, played, earned, first = {}, 0, 0, 0
	for _, grade in bandConfig.grades do
		local n = 0
		for _, run in runs do
			n += run.bands.came[grade.id] or 0
		end
		table.insert(parts, string.format("%.1f %s", n / SEEDS, grade.id))
	end
	local buys, purses = {}, {}
	for _, grade in bandConfig.grades do
		local could, of = 0, 0
		for _, run in runs do
			could += run.bands.could[grade.id] or 0
			of += run.bands.of[grade.id] or 0
		end
		if of > 0 then
			table.insert(buys, string.format("%s %d of %d", grade.id, could, of))
		end
	end
	for _, run in runs do
		table.insert(purses, run.bands.purse or 0)
		played += run.bands.played
		earned += run.bands.cash
		first += (run.bands.first or 0) / 60
	end
	print(
		string.format(
			"  special bands: %s; %.1f played for %s Cash, the first at minute %.0f",
			table.concat(parts, ", "),
			played / SEEDS,
			Money.short(earned / SEEDS),
			first / SEEDS
		)
	)
	print("  Cash for their gear was there: " .. table.concat(buys, ", ") .. " (all runs together)")
	table.sort(purses)
	for i, purse in purses do
		purses[i] = Money.short(purse)
	end
	print("  Cash in hand after the first band played, in each run: " .. table.concat(purses, " "))
end
