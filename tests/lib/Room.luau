--!strict
-- Test fixture: the M0 room with the default catalog.
local Catalog = require("../../src/shared/signal/Catalog")
local Graph = require("../../src/shared/signal/Graph")
local Types = require("../../src/shared/types")

local Room = {}

-- Device ids used across specs.
Room.MIC = "mic"
Room.GUITAR = "guitar"
Room.AMP = "amp"
Room.MIXER = "mixer"
Room.STRIP = "strip"
Room.SPEAKER = "speaker"

function Room.port(deviceId: string, portId: string): Types.PortRef
	return { deviceId = deviceId, portId = portId }
end

-- Empty graph with the given devices, defaulting to the full M0 room.
function Room.new(only: { string }?): Types.Graph
	local graph = Graph.new(Catalog.default())
	local all = {
		{ Room.MIC, "mic_dynamic" },
		{ Room.GUITAR, "guitar_basic" },
		{ Room.AMP, "amp_basic" },
		{ Room.MIXER, "mixer_4ch" },
		{ Room.STRIP, "power_strip_4" },
		{ Room.SPEAKER, "speaker_small" },
	}
	for _, entry in all do
		if only == nil or table.find(only, entry[1]) then
			local ok, err = Graph.addDevice(graph, entry[1], entry[2])
			assert(ok, err)
		end
	end
	return graph
end

return Room
