local Catalog = require("../src/shared/signal/Catalog")
local Graph = require("../src/shared/signal/Graph")
local Room = require("./lib/Room")
local Rules = require("../src/shared/signal/Rules")
local Wiring = require("../src/shared/signal/Wiring")

local P = Room.port

return function(T)
	T.describe("Rules.check", function()
		T.it("accepts mic -> mixer mic input with XLR, no warnings", function()
			local g = Room.new()
			local r = Rules.check(g, P("mic", "out"), P("mixer", "in1"), "xlr_basic")
			T.truthy(r.ok)
			T.eq(#r.errors, 0)
			T.eq(#r.warnings, 0)
			T.eq(r.levelFactor, 1)
		end)

		T.it("UNKNOWN_DEVICE / UNKNOWN_PORT / UNKNOWN_CABLE", function()
			local g = Room.new()
			T.contains(
				Rules.check(g, P("nope", "out"), P("mixer", "in1"), "xlr_basic").errors,
				"UNKNOWN_DEVICE"
			)
			T.contains(
				Rules.check(g, P("mic", "nope"), P("mixer", "in1"), "xlr_basic").errors,
				"UNKNOWN_PORT"
			)
			T.contains(Rules.check(g, P("mic", "out"), P("mixer", "in1"), "nope").errors, "UNKNOWN_CABLE")
		end)

		T.it("SAME_DEVICE", function()
			local g = Room.new()
			local r = Rules.check(g, P("mixer", "main_out"), P("mixer", "in3"), "trs_basic")
			T.falsy(r.ok)
			T.contains(r.errors, "SAME_DEVICE")
		end)

		T.it("DIRECTION_INVALID for in -> in and out -> out", function()
			local g = Room.new()
			T.contains(
				Rules.check(g, P("mixer", "in1"), P("mixer", "in2"), "xlr_basic").errors,
				"DIRECTION_INVALID"
			)
			T.contains(
				Rules.check(g, P("amp", "line_out"), P("mixer", "main_out"), "trs_basic").errors,
				"DIRECTION_INVALID"
			)
		end)

		T.it("CONNECTOR_MISMATCH when cable ends do not fit", function()
			local g = Room.new()
			local r = Rules.check(g, P("mic", "out"), P("mixer", "in1"), "ts_basic")
			T.falsy(r.ok)
			T.contains(r.errors, "CONNECTOR_MISMATCH")
			-- XLR cable into a TRS jack
			T.contains(
				Rules.check(g, P("mic", "out"), P("mixer", "in3"), "xlr_basic").errors,
				"CONNECTOR_MISMATCH"
			)
		end)

		T.it("PORT_OCCUPIED on either end", function()
			local g = Room.new({ "mic", "mixer", "strip" })
			Graph.addDevice(g, "mic2", "mic_dynamic")
			T.truthy(Wiring.connect(g, P("mic", "out"), P("mixer", "in1"), "xlr_basic").ok)
			T.contains(
				Rules.check(g, P("mic2", "out"), P("mixer", "in1"), "xlr_basic").errors,
				"PORT_OCCUPIED"
			)
			T.contains(
				Rules.check(g, P("mic", "out"), P("mixer", "in2"), "xlr_basic").errors,
				"PORT_OCCUPIED"
			)
			T.truthy(Rules.check(g, P("mic2", "out"), P("mixer", "in2"), "xlr_basic").ok)
		end)

		T.it("LEVEL_MISMATCH is a warning that lowers levelFactor (D1)", function()
			-- Build a catalog where a TS instrument output can reach a TS line input.
			local catalog = Catalog.build({
				{
					id = "src",
					displayName = "Src",
					kind = "source",
					qualityFactor = 1,
					channelsProvided = 1,
					powerDraw = 0,
					ports = {
						{
							id = "out",
							direction = "out",
							connector = "TS_QUARTER",
							signalClass = "INSTRUMENT",
							label = "Out",
						},
					},
				},
				{
					id = "sink",
					displayName = "Sink",
					kind = "mixer",
					qualityFactor = 1,
					channelsProvided = 0,
					powerDraw = 0,
					isSink = true,
					ports = {
						{
							id = "line",
							direction = "in",
							connector = "TS_QUARTER",
							signalClass = "LINE",
							label = "Line",
						},
					},
				},
			}, Catalog.default().cables, Catalog.default().levelMatch)
			local g = Graph.new(catalog)
			Graph.addDevice(g, "a", "src")
			Graph.addDevice(g, "b", "sink")
			local r = Rules.check(g, P("a", "out"), P("b", "line"), "ts_basic")
			T.truthy(r.ok)
			T.contains(r.warnings, "LEVEL_MISMATCH")
			T.near(r.levelFactor, 0.6)
		end)

		T.it("SPEAKER_TO_NON_SPEAKER and LEVEL_INCOMPATIBLE are errors (D1)", function()
			local catalog = Catalog.build({
				{
					id = "poweramp",
					displayName = "Power Amp",
					kind = "processor",
					qualityFactor = 1,
					channelsProvided = 0,
					powerDraw = 0,
					ports = {
						{
							id = "spk",
							direction = "out",
							connector = "TRS_QUARTER",
							signalClass = "SPEAKER_LEVEL",
							label = "Spk",
						},
						{
							id = "line_out",
							direction = "out",
							connector = "TRS_QUARTER",
							signalClass = "LINE",
							label = "Line",
						},
					},
				},
				{
					id = "desk",
					displayName = "Desk",
					kind = "mixer",
					qualityFactor = 1,
					channelsProvided = 0,
					powerDraw = 0,
					isSink = true,
					ports = {
						{
							id = "line",
							direction = "in",
							connector = "TRS_QUARTER",
							signalClass = "LINE",
							label = "Line",
						},
						{
							id = "spk_in",
							direction = "in",
							connector = "TRS_QUARTER",
							signalClass = "SPEAKER_LEVEL",
							label = "Spk In",
						},
					},
				},
			}, Catalog.default().cables, Catalog.default().levelMatch)
			local g = Graph.new(catalog)
			Graph.addDevice(g, "a", "poweramp")
			Graph.addDevice(g, "b", "desk")
			local r = Rules.check(g, P("a", "spk"), P("b", "line"), "trs_basic")
			T.falsy(r.ok)
			T.contains(r.errors, "SPEAKER_TO_NON_SPEAKER")
			T.truthy(
				Rules.check(g, P("a", "spk"), P("b", "spk_in"), "trs_basic").ok,
				"speaker to speaker is fine"
			)
			T.contains(
				Rules.check(g, P("a", "line_out"), P("b", "spk_in"), "trs_basic").errors,
				"LEVEL_INCOMPATIBLE"
			)
		end)

		T.it("CYCLE when the target already feeds the source", function()
			local catalog = Catalog.build({
				{
					id = "box",
					displayName = "Box",
					kind = "processor",
					qualityFactor = 1,
					channelsProvided = 0,
					powerDraw = 0,
					passThrough = { ["in"] = "out" },
					ports = {
						{
							id = "in",
							direction = "in",
							connector = "TRS_QUARTER",
							signalClass = "LINE",
							label = "In",
						},
						{
							id = "out",
							direction = "out",
							connector = "TRS_QUARTER",
							signalClass = "LINE",
							label = "Out",
						},
					},
				},
			}, Catalog.default().cables, Catalog.default().levelMatch)
			local g = Graph.new(catalog)
			Graph.addDevice(g, "a", "box")
			Graph.addDevice(g, "b", "box")
			T.truthy(Wiring.connect(g, P("a", "out"), P("b", "in"), "trs_basic").ok)
			local r = Rules.check(g, P("b", "out"), P("a", "in"), "trs_basic")
			T.falsy(r.ok)
			T.contains(r.errors, "CYCLE")
		end)

		T.it("power cord: strip socket -> device power input", function()
			local g = Room.new()
			local r = Rules.check(g, P("strip", "s1"), P("amp", "power"), "power_cord")
			T.truthy(r.ok)
			T.eq(r.levelFactor, 1)
			T.contains(
				Rules.check(g, P("strip", "s1"), P("amp", "power"), "trs_basic").errors,
				"CONNECTOR_MISMATCH"
			)
		end)

		T.it("POWER_OVERLOAD when draw would exceed strip capacity", function()
			local g = Room.new({ "strip" })
			-- capacity 100, amp draws 30: three fit, the fourth overloads
			for i = 1, 4 do
				Graph.addDevice(g, "amp" .. i, "amp_basic")
			end
			for i = 1, 3 do
				T.truthy(
					Wiring.connect(g, P("strip", "s" .. i), P("amp" .. i, "power"), "power_cord").ok,
					"amp " .. i
				)
			end
			local r = Rules.check(g, P("strip", "s4"), P("amp4", "power"), "power_cord")
			T.falsy(r.ok)
			T.contains(r.errors, "POWER_OVERLOAD")
		end)
	end)

	T.describe("Wiring", function()
		T.it("connect accepts either tap order and stores out -> in", function()
			local g = Room.new()
			local r = Wiring.connect(g, P("mixer", "in1"), P("mic", "out"), "xlr_basic")
			T.truthy(r.ok)
			T.eq(#g.connections, 1)
			T.eq(g.connections[1].from.deviceId, "mic")
			T.eq(g.connections[1].to.deviceId, "mixer")
		end)

		T.it("failed connect leaves the graph unchanged", function()
			local g = Room.new()
			local r = Wiring.connect(g, P("mic", "out"), P("mixer", "in3"), "xlr_basic")
			T.falsy(r.ok)
			T.eq(#g.connections, 0)
		end)

		T.it("disconnect frees both ports", function()
			local g = Room.new()
			Wiring.connect(g, P("mic", "out"), P("mixer", "in1"), "xlr_basic")
			T.truthy(Wiring.disconnect(g, P("mixer", "in1")))
			T.eq(#g.connections, 0)
			T.falsy(Wiring.disconnect(g, P("mixer", "in1")), "nothing left to remove")
			T.truthy(Rules.check(g, P("mic", "out"), P("mixer", "in1"), "xlr_basic").ok)
		end)
	end)
end
