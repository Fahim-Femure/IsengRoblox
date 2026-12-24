local Graph = require("../src/shared/signal/Graph")
local Hints = require("../src/shared/signal/Hints")
local Room = require("./lib/Room")
local Score = require("../src/shared/signal/Score")
local Wiring = require("../src/shared/signal/Wiring")

local clients = require("../src/shared/config/clients")
local CLIENT = clients[1]

-- Apply hints until DONE (or a non-actionable hint). Returns the hints followed.
local function followHints(g, cables)
	local followed = {}
	for _ = 1, 20 do
		local hint = Hints.next(g, CLIENT, cables)
		table.insert(followed, hint)
		if hint.kind ~= "CONNECT" and hint.kind ~= "POWER" then
			return followed
		end
		local result = Wiring.connect(g, hint.from, hint.to, hint.cableId)
		assert(result.ok, "hint produced an invalid connection: " .. table.concat(result.errors, ","))
	end
	error("hints did not converge")
end

return function(T)
	T.describe("Hints.next", function()
		T.it("from an empty room, following hints reaches DONE with a full score", function()
			local g = Room.new()
			local followed = followHints(g)
			T.eq(followed[#followed].kind, "DONE")
			-- mic, mixer power, mixer->speaker, speaker power, guitar->amp, amp power, amp->mixer, then DONE
			T.eq(#followed, 8)
			local e = Score.evaluate(g, CLIENT)
			T.truthy(e.items[1].path.complete and e.items[2].path.complete)
			T.truthy(e.signalScore > 0)
		end)

		T.it("first hint is the vocal mic into a mixer mic input", function()
			local g = Room.new()
			local hint = Hints.next(g, CLIENT)
			T.eq(hint.kind, "CONNECT")
			T.eq(hint.from.deviceId, "mic")
			T.eq(hint.to.deviceId, "mixer")
			T.eq(hint.to.portId, "in1")
		end)

		T.it("prefers the lowest-noise cable the player owns", function()
			local g = Room.new()
			T.eq(Hints.next(g, CLIENT).cableId, "xlr_premium", "all cables available")
			T.eq(
				Hints.next(g, CLIENT, { "xlr_basic", "ts_basic", "trs_basic", "power_cord" }).cableId,
				"xlr_basic"
			)
		end)

		T.it("asks for power when the path reaches an unpowered device", function()
			local g = Room.new()
			assert(
				Wiring.connect(g, Room.port("mic", "out"), Room.port("mixer", "in1"), "xlr_basic").ok,
				"setup connect failed"
			)
			local hint = Hints.next(g, CLIENT)
			T.eq(hint.kind, "POWER")
			T.eq(hint.to.deviceId, "mixer")
			T.eq(hint.to.portId, "power")
			T.eq(hint.from.deviceId, "strip")
		end)

		T.it("MISSING_DEVICE when the studio lacks a required device", function()
			local g = Room.new({ "mixer", "strip" })
			local hint = Hints.next(g, CLIENT)
			T.eq(hint.kind, "MISSING_DEVICE")
			T.eq(hint.defId, "mic_dynamic")
		end)

		T.it("NO_TARGET when no free input fits", function()
			local g = Room.new({ "mic", "mixer", "strip", "speaker" })
			Graph.addDevice(g, "micA", "mic_dynamic")
			Graph.addDevice(g, "micB", "mic_dynamic")
			assert(
				Wiring.connect(g, Room.port("micA", "out"), Room.port("mixer", "in1"), "xlr_basic").ok,
				"setup connect failed"
			)
			assert(
				Wiring.connect(g, Room.port("micB", "out"), Room.port("mixer", "in2"), "xlr_basic").ok,
				"setup connect failed"
			)
			for _, w in
				{
					{ "strip", "s1", "mixer", "power", "power_cord" },
					{ "strip", "s2", "speaker", "power", "power_cord" },
					{ "mixer", "main_out", "speaker", "in", "trs_basic" },
				}
			do
				local ok = Wiring.connect(g, Room.port(w[1], w[2]), Room.port(w[3], w[4]), w[5]).ok
				assert(ok, "setup connect failed")
			end
			local one = { defId = "mic_dynamic", weight = 1 }
			local hint = Hints.next(g, { id = "x", displayName = "x", items = { one, one, one } })
			T.eq(hint.kind, "NO_TARGET")
			T.eq(hint.from.deviceId, "mic")
			T.eq(Hints.next(g, { id = "x", displayName = "x", items = { one, one } }).kind, "DONE")
		end)

		T.it("NO_POWER_SOCKET when there is no strip", function()
			local g = Room.new({ "mic", "mixer" })
			assert(
				Wiring.connect(g, Room.port("mic", "out"), Room.port("mixer", "in1"), "xlr_basic").ok,
				"setup connect failed"
			)
			local hint = Hints.next(g, CLIENT)
			T.eq(hint.kind, "NO_POWER_SOCKET")
			T.eq(hint.deviceId, "mixer")
		end)
	end)
end
