-- The special bands (M3 wave A, D47): what they are, when they come, and that nothing else decides it.
local Assign = require("../src/shared/clients/Assign")
local Bands = require("../src/shared/clients/Bands")
local Catalog = require("../src/shared/signal/Catalog")
local Encore = require("../src/shared/clients/Encore")
local Queue = require("../src/shared/clients/Queue")
local Schema = require("../src/shared/save/Schema")
local Style = require("../src/shared/clients/Style")
local UiModels = require("../src/shared/ui/UiModels")
local archetypes = require("../src/shared/config/archetypes")
local config = require("../src/shared/config/bands")
local economy = require("../src/shared/config/economy")
local plot = require("../src/shared/config/plot")

local baseById, gradeById, bandById = {}, {}, {}
for _, a in archetypes do
	baseById[a.id] = a
end
for _, g in config.grades do
	gradeById[g.id] = g
end
for _, b in config.list do
	bandById[b.id] = b
end

-- A fair, repeatable source of numbers from 0 up to 1.
local function dice(seed: number): () -> number
	return function()
		seed = (seed * 48271) % 2147483647
		return seed / 2147483647
	end
end

local function always(value: number): () -> number
	return function()
		return value
	end
end

local ALL = {}
for _, b in config.list do
	ALL[b.id] = true
end

local function world(changes)
	local w = {
		stage = 5,
		city = "rock",
		prestiged = false,
		here = false,
		servable = function()
			return ALL
		end,
	}
	for key, value in changes or {} do
		w[key] = value
	end
	return w
end

-- Plays for `seconds`; returns the bands that came, and when.
local function play(state, seconds: number, w, random)
	local came = {}
	for now = 1, seconds do
		local id = Encore.tick(state, 1, w, random)
		if id then
			table.insert(came, { id = id, at = now })
		end
	end
	return came
end

local function afterFirst()
	local state = Encore.new()
	state.met.willow_bench = 1
	return state
end

return function(T)
	T.describe("Special bands", function()
		T.it("so far: 8 rare, all 10 epic, a legendary one per city, 1 mythical", function()
			local count, cities = {}, {}
			local seen = {}
			for _, b in config.list do
				T.falsy(seen[b.id], b.id .. " twice")
				seen[b.id] = true
				count[b.grade] = (count[b.grade] or 0) + 1
				T.eq(b.city ~= nil, b.grade == "legendary", b.id)
				if b.city then
					T.falsy(cities[b.city], "two in " .. b.city)
					cities[b.city] = true
				end
			end
			T.eq(count.rare, 8)
			T.eq(count.epic, 10)
			T.eq(count.legendary, 4)
			T.eq(count.mythical, 1)
		end)

		T.it("everyone in them plays something that exists", function()
			local catalog = Catalog.default()
			for _, b in config.list do
				T.truthy(baseById[b.base], b.id .. " plays like " .. b.base)
				T.truthy(#b.members >= 2 and #b.members <= 4, b.id)
				for _, m in b.members do
					T.truthy(catalog.devices[m.at], b.id .. ": " .. m.name)
				end
			end
		end)

		T.it("need what their kind of client needs, and pay more", function()
			for _, b in config.list do
				local band, base = Bands.directory[b.id], baseById[b.base]
				T.eq(band.displayName, b.name)
				T.eq(band.items, base.items, b.id .. " needs no other gear")
				T.eq(band.targetSignal, base.targetSignal)
				T.truthy(band.basePay >= base.basePay * gradeById[b.grade].pay - 1, b.id)
				T.eq(#band.members, #b.members)
			end
			T.eq(Bands.directory.punk_trio, baseById.punk_trio, "ordinary clients are in there too")
		end)

		T.it("a higher grade never pays less than a lower one", function()
			local least, most = {}, {}
			for _, b in config.list do
				local pay = Bands.directory[b.id].basePay
				least[b.grade] = math.min(least[b.grade] or math.huge, pay)
				most[b.grade] = math.max(most[b.grade] or 0, pay)
			end
			T.truthy(least.epic >= most.rare, "epic " .. least.epic .. ", rare up to " .. most.rare)
			T.truthy(least.legendary >= most.epic, "legendary " .. least.legendary .. ", epic " .. most.epic)
			T.truthy(least.mythical >= most.legendary)
		end)

		T.it("like the studio style of their kind", function()
			local band = Bands.directory.brittle_coil
			T.eq(Style.apply(band, "rock").basePay, math.floor(band.basePay * 1.3 + 0.5))
			T.eq(Style.apply(band, "podcast").basePay, band.basePay)
			T.eq(Bands.kindOf(band), "punk_trio", "counts as one for the quests")
			T.eq(Bands.kindOf(baseById.punk_trio), "punk_trio")
		end)

		T.it("the picture of who speaks for them is there", function()
			T.eq(UiModels.npc("Grit", "brittle_coil"), "CH_BrittleCoil_Grit")
			for _, b in config.list do -- made on every screen (tests/BandArt)
				T.eq(UiModels.npc(b.members[1].name, b.id), "CH_" .. b.model .. "_" .. b.members[1].name)
			end
		end)

		T.it("the rarer they are, the more light there is on the ground", function()
			local before = 0
			for _, g in config.grades do
				local much = #g.floor.discs + g.floor.sparks
				for _, ring in g.floor.rings do
					much += ring.n
				end
				T.truthy(much > before, g.id)
				before = much
			end
		end)
	end)

	T.describe("Encore", function()
		T.it("nobody comes before the second studio, and the time before it does not count", function()
			local state = Encore.new()
			T.eq(#play(state, 5000, world({ stage = 1 }), always(0)), 0)
			T.eq(state.clock, 0)
		end)

		T.it("the first one is certain, on time and rare", function()
			for seed = 1, 20 do
				local came = play(Encore.new(), config.firstSeconds, world({ stage = 2 }), dice(seed))
				T.eq(#came, 1, "seed " .. seed)
				T.eq(came[1].at, config.firstSeconds)
				T.eq(bandById[came[1].id].grade, "rare")
			end
		end)

		T.it("the first one waits until a studio can serve it", function()
			local state = Encore.new()
			local none = world({
				servable = function()
					return {}
				end,
			})
			T.eq(#play(state, 5000, none, always(0)), 0)
			local came = play(
				state,
				5,
				world({
					servable = function()
						return { willow_bench = true }
					end,
				}),
				always(0)
			)
			T.eq(came[1].id, "willow_bench")
			T.eq(came[1].at, 1, "right away")
			T.eq(#came, 1)
		end)

		T.it("each grade comes as often as the info panel says", function()
			local state, random = afterFirst(), dice(11)
			local tries = 20000
			local count = {}
			local w = world({ prestiged = true })
			for _ = 1, tries do
				state.clock = config.everySeconds - 1
				local id = Encore.tick(state, 1, w, random)
				if id then
					local grade = bandById[id].grade
					count[grade] = (count[grade] or 0) + 1
				end
			end
			for _, g in config.grades do
				local share = (count[g.id] or 0) / tries
				local spread = 4 * math.sqrt(g.chance * (1 - g.chance) / tries)
				T.near(share, g.chance, spread, g.id)
			end
		end)

		T.it("one try per round, and none while a band is here", function()
			local state = afterFirst()
			local calls = 0
			local function count()
				calls += 1
				return 0.999 -- nobody
			end
			play(state, config.everySeconds * 3, world(), count)
			T.eq(calls, 3)
			T.eq(#play(state, config.everySeconds * 3, world({ here = true }), always(0)), 0)
			T.eq(state.clock, 0, "the time does not run meanwhile")
		end)

		T.it("only those who may come: stage, city, prestige and gear", function()
			local function kinds(w)
				local set, random = {}, dice(5)
				local state = afterFirst()
				for _ = 1, 6000 do
					state.clock = config.everySeconds
					local id = Encore.tick(state, 1, w, random)
					if id then
						set[id] = true
						set[bandById[id].grade] = true
					end
				end
				return set
			end
			local early = kinds(world({ stage = 2 }))
			T.truthy(early.rare)
			T.falsy(early.epic or early.legendary or early.mythical)
			local rock = kinds(world())
			T.truthy(rock.copper_howl)
			T.falsy(
				rock.lantern_quarter or rock.neon_abacus or rock.starling_avenue,
				"at home in another city"
			)
			T.falsy(rock.tidebell, "only after the first move")
			local moved = kinds(world({ prestiged = true, city = "jazz" }))
			T.truthy(moved.tidebell and moved.lantern_quarter)
			T.falsy(moved.copper_howl)
			local few = kinds(world({
				servable = function()
					return { willow_bench = true, juniper_ferry = true }
				end,
			}))
			T.truthy(few.willow_bench and few.juniper_ferry)
			T.falsy(few.tin_basilisk or few.ember_turbine)
		end)

		T.it("survives a save, and nonsense in one", function()
			local state = Encore.new()
			state.clock, state.met.brine_fins = 123, 2
			local back = Encore.restore(state)
			T.eq(back.clock, 123)
			T.eq(back.met.brine_fins, 2)
			for _, bad in { "x", 5, { clock = 0 / 0, met = 3 }, { clock = -5, met = { nope = 1, [3] = 2 } } } do
				local fresh = Encore.restore(bad)
				T.eq(fresh.clock, 0)
				T.eq(next(fresh.met), nil)
			end
		end)

		T.it("a save of version 4 keeps everything and starts the clock at 0", function()
			local old = Schema.template()
			old.version, old.cash, old.bands = 4, 777, nil
			local m = Schema.migrate(old)
			T.eq(m.version, Schema.CURRENT_VERSION)
			T.eq(m.cash, 777)
			T.eq(m.bands.clock, 0)
			m.bands.met.tin_basilisk = 1
			T.eq(Schema.migrate(m).bands.met.tin_basilisk, 1)
		end)
	end)

	T.describe("Special bands in the line", function()
		local function queue()
			return Queue.new(economy.queue, 0, 7)
		end

		T.it("find a place in a full line, and there is a sofa for it", function()
			local q = queue()
			Queue.tick(q, 1000, 0, archetypes)
			T.eq(#q.waiting, economy.queue.maxSize)
			local w = Queue.join(q, "tin_basilisk", 1000, config.patienceSeconds)
			T.eq(#q.waiting, economy.queue.maxSize + 1)
			T.truthy(w.special)
			T.truthy(#plot.lounge.places > economy.queue.maxSize)
		end)

		T.it("change nothing for the ordinary clients", function()
			local function run(withBand)
				local q, words = queue(), {}
				for now = 1, 400 do
					if withBand and now == 30 then
						Queue.join(q, "tin_basilisk", now, config.patienceSeconds)
					end
					for _, w in Queue.tick(q, now, 500, archetypes, { gap = 10 }).arrived do
						table.insert(words, w.archetypeId .. "@" .. now)
					end
				end
				return table.concat(words, " ")
			end
			T.eq(run(true), run(false))
		end)

		T.it("wait longer than others", function()
			local q = queue()
			Queue.join(q, "tin_basilisk", 0, config.patienceSeconds)
			T.eq(#Queue.tick(q, config.patienceSeconds - 1, 0, {}).left, 0)
			T.eq(#Queue.tick(q, config.patienceSeconds, 0, {}).left, 1)
			T.truthy(config.patienceSeconds > economy.queue.patienceSeconds)
		end)

		T.it("the receptionist leaves them to the player", function()
			local defIds = { "mic_dynamic", "guitar_acoustic", "mixer_2ch", "speaker_small", "power_strip_4" }
			local rooms = { { id = "garage_booth", defIds = defIds, busy = false } }
			local q = queue()
			Queue.join(q, "willow_bench", 0, config.patienceSeconds)
			T.eq(Assign.choose(rooms, Bands.directory.willow_bench, nil), "garage_booth")
			T.eq(Assign.best(q.waiting, rooms, Bands.directory), nil)
		end)
	end)
end
