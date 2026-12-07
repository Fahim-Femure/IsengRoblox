--!strict
-- Applies player intents to a graph after checking them with Rules.
local Graph = require("./Graph")
local Rules = require("./Rules")
local Types = require("../types")

type Graph = Types.Graph
type PortRef = Types.PortRef

local Wiring = {}

-- Connect two ports in either tap order. Changes the graph only when the check passes.
function Wiring.connect(graph: Graph, a: PortRef, b: PortRef, cableId: string): Types.CheckResult
	local from, to = Rules.orient(graph, a, b)
	local check = Rules.check(graph, from, to, cableId)
	if check.ok then
		Graph.addConnection(graph, {
			from = { deviceId = from.deviceId, portId = from.portId },
			to = { deviceId = to.deviceId, portId = to.portId },
			cableId = cableId,
			levelFactor = check.levelFactor,
		})
	end
	return check
end

-- Remove the connection on this port. Returns the removed connection, if any.
function Wiring.disconnect(graph: Graph, ref: PortRef): Types.Connection?
	return Graph.removeConnectionAt(graph, ref)
end

return Wiring
