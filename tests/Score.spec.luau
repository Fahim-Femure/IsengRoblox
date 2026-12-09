local Room = require("./lib/Room")
local Score = require("../src/shared/signal/Score")
local Wiring = require("../src/shared/signal/Wiring")

local P = Room.port

local function wireMic(g, cable)
	assert(
		Wiring.connect(g, P("mic", "out"), P("mixer", "in1"), cable or "xlr_basic").ok,
		"setup connect failed"
	)
end

-- Powers the mixer and completes the output stage (D11.5): mixer main_out -> powered speaker.
local function powerMixer(g)
	assert(Wiring.connect(g, P("strip", "s1"), P("mixer", "power"), "power_cord").ok, "setup connect failed")
	assert(
		Wiring.connect(g, P("mixer", "main_out"), P("speaker", "in"), "trs_basic").ok,
		"setup connect failed"
	)
	assert(
		Wiring.connect(g, P("strip", "s3"), P("speaker", "power"), "power_cord").ok,
		"setup connect failed"
	)
end

local function wireGuitar(g)
	assert(Wiring.connect(g, P("guitar", "out"), P("amp", "in"), "ts_basic").ok, "setup connect failed")
	assert(Wiring.connect(g, P("amp", "line_out"), P("mixer", "in3"), "trs_basic").ok, "setup connect failed")
	assert(Wiring.connect(g, P("strip", "s2"), P("amp", "power"), "power_cord").ok, "setup connect failed")
end

-- Output stage shared by every path: (1 - 0.10) trs_basic * speaker 0.95
local OUT = 0.9 * 0.95
-- Hand-computed: 100 * mic 0.85 * (1 - 0.15) * mixer 0.95 * OUT
local MIC_BASIC = 100 * 0.85 * 0.85 * 0.95 * OUT -- 58.6851
-- 100 * guitar 0.8 * (1 - 0.12) * amp 0.9 * (1 - 0.10) * mixer 0.95 * OUT
local GUITAR_BASIC = 100 * 0.8 * 0.88 * 0.9 * 0.9 * 0.95 * OUT -- 46.3178

return function(T)
	T.describe("Score.traceDevice", function()
		T.it("complete mic path matches the hand-computed score", function()
			local g = Room.new()
			wireMic(g)
			powerMixer(g)
			local path = Score.traceDevice(g, "mic")
			T.truthy(path.complete)
			T.near(path.score, MIC_BASIC, 1e-9)
			T.near(path.score, 58.6850625, 1e-6)
			T.eq(table.concat(path.deviceIds, ","), "mic,mixer,speaker")
			T.eq(path.cableIds[1], "xlr_basic")
		end)

		T.it("premium cable scores higher", function()
			local g = Room.new()
			wireMic(g, "xlr_premium")
			powerMixer(g)
			T.near(Score.traceDevice(g, "mic").score, 100 * 0.85 * 0.95 * 0.95 * OUT, 1e-9)
		end)

		T.it("mixer main out left open: DISCONNECTED at mixer main_out (D11.5)", function()
			local g = Room.new()
			wireMic(g)
			assert(Wiring.connect(g, P("strip", "s1"), P("mixer", "power"), "power_cord").ok, "setup")
			local path = Score.traceDevice(g, "mic")
			T.eq(path.breakReason, "DISCONNECTED")
			T.eq(path.breakAt.deviceId, "mixer")
			T.eq(path.breakAt.portId, "main_out")
		end)

		T.it("unpowered speaker: NO_POWER at the speaker", function()
			local g = Room.new()
			wireMic(g)
			assert(Wiring.connect(g, P("strip", "s1"), P("mixer", "power"), "power_cord").ok, "setup")
			assert(Wiring.connect(g, P("mixer", "main_out"), P("speaker", "in"), "trs_basic").ok, "setup")
			local path = Score.traceDevice(g, "mic")
			T.eq(path.breakReason, "NO_POWER")
			T.eq(path.breakAt.deviceId, "speaker")
		end)

		T.it("two sources share the single mixer output", function()
			local g = Room.new()
			wireMic(g)
			wireGuitar(g)
			powerMixer(g)
			T.truthy(Score.traceDevice(g, "mic").complete)
			T.truthy(Score.traceDevice(g, "guitar").complete)
		end)

		T.it("guitar goes through the amp line out (D2)", function()
			local g = Room.new()
			wireGuitar(g)
			powerMixer(g)
			local path = Score.traceDevice(g, "guitar")
			T.truthy(path.complete)
			T.near(path.score, GUITAR_BASIC, 1e-9)
			T.eq(table.concat(path.deviceIds, ","), "guitar,amp,mixer,speaker")
		end)

		T.it("open output: DISCONNECTED at that port, score 0", function()
			local g = Room.new()
			local path = Score.traceDevice(g, "mic")
			T.falsy(path.complete)
			T.eq(path.breakReason, "DISCONNECTED")
			T.eq(path.breakAt.deviceId, "mic")
			T.eq(path.score, 0)
		end)

		T.it("unpowered mixer: NO_POWER, score 0", function()
			local g = Room.new()
			wireMic(g)
			local path = Score.traceDevice(g, "mic")
			T.eq(path.breakReason, "NO_POWER")
			T.eq(path.breakAt.deviceId, "mixer")
			T.eq(path.score, 0)
		end)

		T.it("unpowered amp breaks the guitar path at the amp", function()
			local g = Room.new()
			assert(
				Wiring.connect(g, P("guitar", "out"), P("amp", "in"), "ts_basic").ok,
				"setup connect failed"
			)
			assert(
				Wiring.connect(g, P("amp", "line_out"), P("mixer", "in3"), "trs_basic").ok,
				"setup connect failed"
			)
			powerMixer(g)
			local path = Score.traceDevice(g, "guitar")
			T.eq(path.breakReason, "NO_POWER")
			T.eq(path.breakAt.deviceId, "amp")
		end)

		T.it("amp line out left open: DISCONNECTED at amp line_out", function()
			local g = Room.new()
			assert(
				Wiring.connect(g, P("guitar", "out"), P("amp", "in"), "ts_basic").ok,
				"setup connect failed"
			)
			assert(
				Wiring.connect(g, P("strip", "s2"), P("amp", "power"), "power_cord").ok,
				"setup connect failed"
			)
			local path = Score.traceDevice(g, "guitar")
			T.eq(path.breakReason, "DISCONNECTED")
			T.eq(path.breakAt.deviceId, "amp")
			T.eq(path.breakAt.portId, "line_out")
		end)

		T.it("roomFactor scales the score", function()
			local g = Room.new()
			wireMic(g)
			powerMixer(g)
			T.near(Score.traceDevice(g, "mic", { roomFactor = 0.5 }).score, MIC_BASIC * 0.5, 1e-9)
		end)
	end)

	T.describe("Score.evaluate", function()
		local client = {
			id = "test",
			displayName = "Test",
			items = { { defId = "mic_dynamic", weight = 2 }, { defId = "guitar_basic", weight = 1 } },
		}

		T.it("weighted average of both paths", function()
			local g = Room.new()
			wireMic(g)
			wireGuitar(g)
			powerMixer(g)
			local e = Score.evaluate(g, client)
			T.near(e.signalScore, (2 * MIC_BASIC + GUITAR_BASIC) / 3, 1e-9)
			T.eq(e.items[1].deviceId, "mic")
			T.eq(e.items[2].deviceId, "guitar")
		end)

		T.it("vocal weight: a broken mic costs more than a broken guitar", function()
			local micOnly = Room.new()
			wireMic(micOnly)
			powerMixer(micOnly)
			local guitarOnly = Room.new()
			wireGuitar(guitarOnly)
			powerMixer(guitarOnly)
			T.truthy(
				Score.evaluate(micOnly, client).signalScore > Score.evaluate(guitarOnly, client).signalScore
			)
		end)

		T.it("missing device scores 0 and has no deviceId", function()
			local g = Room.new({ "mic", "mixer", "strip", "speaker" })
			wireMic(g)
			powerMixer(g)
			local e = Score.evaluate(g, client)
			T.eq(e.items[2].deviceId, nil)
			T.near(e.signalScore, 2 * MIC_BASIC / 3, 1e-9)
		end)

		T.it("two items of the same type use two different devices", function()
			local g = Room.new({ "mic", "mixer", "strip", "speaker" })
			local Graph = require("../src/shared/signal/Graph")
			Graph.addDevice(g, "mic2", "mic_dynamic")
			local twoMics = {
				id = "duo",
				displayName = "Duo",
				items = { { defId = "mic_dynamic", weight = 1 }, { defId = "mic_dynamic", weight = 1 } },
			}
			local e = Score.evaluate(g, twoMics)
			T.eq(e.items[1].deviceId, "mic")
			T.eq(e.items[2].deviceId, "mic2")
		end)
	end)
end
