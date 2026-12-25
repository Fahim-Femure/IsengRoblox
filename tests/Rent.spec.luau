-- What the instruments in a studio add to the pay of a client (D57).
local Actions = require("../src/shared/game/Actions")
local Assign = require("../src/shared/clients/Assign")
local Graph = require("../src/shared/signal/Graph")
local Quote = require("../src/shared/clients/Quote")
local Rent = require("../src/shared/clients/Rent")
local Schema = require("../src/shared/save/Schema")
local Score = require("../src/shared/signal/Score")
local archetypes = require("../src/shared/config/archetypes")
local devices = require("../src/shared/config/devices")

local byId = {}
for _, archetype in archetypes do
	byId[archetype.id] = archetype
end
local SOLO = byId.solo_acoustic
local MIC, BROADCAST, ACOUSTIC = Rent.of("mic_dynamic"), Rent.of("mic_broadcast"), Rent.of("guitar_acoustic")

-- Everything a solo client needs plays through; `mic` is what they sing into.
local function played(mic, guitarWorks)
	local path = { complete = true, score = 100, cableIds = {} }
	local broken = { complete = false, score = 0, cableIds = {} }
	return {
		signalScore = 100,
		items = {
			{ defId = "mic_dynamic", weight = 2, deviceId = "i1", uses = mic, path = path },
			{
				defId = "guitar_acoustic",
				weight = 1,
				deviceId = "i2",
				uses = "guitar_acoustic",
				path = if guitarWorks == false then broken else path,
			},
		},
	}
end

return function(T)
	T.describe("Rent", function()
		T.it("every instrument has a share of its own, and nothing else has one", function()
			for _, def in devices do
				if def.kind == "source" then
					T.truthy(Rent.of(def.id) > 0, def.id)
					T.truthy(Rent.of(def.id) <= 0.5, def.id)
				else
					T.eq(Rent.of(def.id), 0, def.id)
				end
			end
			T.eq(Rent.of("nothing"), 0)
			T.truthy(BROADCAST > MIC, "a better mic brings more")
		end)

		T.it("counts what is played, not what only stands there", function()
			T.near(Rent.played(played("mic_dynamic")), MIC + ACOUSTIC)
			T.near(Rent.played(played("mic_broadcast")), BROADCAST + ACOUSTIC)
			T.near(Rent.played(played("mic_dynamic", false)), MIC, 1e-9)
			T.eq(Rent.played({ signalScore = 0, items = {} }), 0)
		end)

		T.it("Score says which instrument a client plays", function()
			local ctx = Actions.context()
			local graph = Graph.new(ctx.catalog)
			Graph.addDevice(graph, "i1", "mic_broadcast")
			Graph.addDevice(graph, "i2", "guitar_acoustic")
			local e = Score.evaluate(graph, { id = "x", displayName = "x", items = SOLO.items })
			T.eq(e.items[1].uses, "mic_broadcast")
			T.eq(e.items[2].uses, "guitar_acoustic")
			T.eq(Rent.played(e), 0, "no cables, no sound, no rent")
		end)

		T.it("before a session: the best of each kind that stands in the studio, each only once", function()
			local items = byId.podcast_duo.items
			T.near(Rent.best({ "mic_dynamic", "mic_dynamic", "mic_broadcast" }, items), MIC + BROADCAST)
			T.near(Rent.best({ "mic_broadcast", "mic_broadcast", "mic_dynamic" }, items), 2 * BROADCAST)
			T.near(Rent.best({ "mic_dynamic" }, items), MIC)
			T.eq(Rent.best({}, items), 0)
			-- Who asks for a condenser gets it, although the singer could use it too.
			local wants = { { defId = "mic_dynamic", weight = 1 }, { defId = "mic_condenser", weight = 1 } }
			T.near(Rent.best({ "mic_condenser", "mic_dynamic" }, wants), MIC + Rent.of("mic_condenser"), 1e-9)
		end)

		T.it("raises the pay of a session, and the list says so before", function()
			local ctx = Actions.context()
			local function pay(mic)
				return Actions.settle(Schema.template(), ctx, SOLO, played(mic), 10).pay
			end
			T.truthy(pay("mic_broadcast") > pay("mic_dynamic"))
			local data = Schema.template()
			local function quote(rent)
				return Quote.cash(SOLO, ctx.economy, data.city, {}, {}, rent)
			end
			T.truthy(quote(0.5) > quote(0))
			T.near(quote(0.5) / quote(0), 1.5, 0.02)
		end)

		T.it("a client goes where they pay most, instruments counted in", function()
			local rooms = {
				{ id = "garage_booth", defIds = { "mic_dynamic", "mic_dynamic" }, busy = false },
				{ id = "garage_booth_2", defIds = { "mic_broadcast", "mic_broadcast" }, busy = false },
			}
			local duo = byId.podcast_duo
			T.near(Assign.payIn(rooms, duo, "garage_booth"), duo.basePay * (1 + 2 * MIC), 1e-6)
			T.near(Assign.payIn(rooms, duo, "garage_booth_2"), duo.basePay * (1 + 2 * BROADCAST), 1e-6)
		end)
	end)
end
