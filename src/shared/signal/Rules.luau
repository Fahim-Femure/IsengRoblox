--!strict
-- Connection rules (GDD 3.3, DECISIONS D1 and D3). Pure: reads the graph, never changes it.
local Graph = require("./Graph")
local Types = require("../types")

type Graph = Types.Graph
type PortRef = Types.PortRef
type CheckResult = Types.CheckResult
type ErrorCode = Types.ErrorCode

local Rules = {}

local function result(
	errors: { ErrorCode },
	warnings: { Types.WarningCode },
	levelFactor: number
): CheckResult
	return { ok = #errors == 0, errors = errors, warnings = warnings, levelFactor = levelFactor }
end

-- Players may tap the input first. Swap so `from` is the output when that makes sense.
function Rules.orient(graph: Graph, a: PortRef, b: PortRef): (PortRef, PortRef)
	local portA = Graph.getPort(graph, a)
	local portB = Graph.getPort(graph, b)
	if portA and portB and portA.direction == "in" and portB.direction == "out" then
		return b, a
	end
	return a, b
end

function Rules.check(graph: Graph, from: PortRef, to: PortRef, cableId: string): CheckResult
	local errors: { ErrorCode } = {}
	local warnings: { Types.WarningCode } = {}

	local fromDef = Graph.getDef(graph, from.deviceId)
	local toDef = Graph.getDef(graph, to.deviceId)
	if not fromDef or not toDef then
		return result({ "UNKNOWN_DEVICE" }, warnings, 0)
	end
	local fromPort = Graph.getPort(graph, from)
	local toPort = Graph.getPort(graph, to)
	if not fromPort or not toPort then
		return result({ "UNKNOWN_PORT" }, warnings, 0)
	end
	local cable = graph.catalog.cables[cableId]
	if not cable then
		return result({ "UNKNOWN_CABLE" }, warnings, 0)
	end

	if from.deviceId == to.deviceId then
		table.insert(errors, "SAME_DEVICE")
	end
	if fromPort.direction ~= "out" or toPort.direction ~= "in" then
		table.insert(errors, "DIRECTION_INVALID")
	end

	local straight = cable.connectorA == fromPort.connector and cable.connectorB == toPort.connector
	local flipped = cable.connectorB == fromPort.connector and cable.connectorA == toPort.connector
	if not (straight or flipped) then
		table.insert(errors, "CONNECTOR_MISMATCH")
	end

	if Graph.connectionAt(graph, from) or Graph.connectionAt(graph, to) then
		table.insert(errors, "PORT_OCCUPIED")
	end

	local levelFactor = 1
	local fromPower = fromPort.signalClass == "POWER"
	local toPower = toPort.signalClass == "POWER"

	if fromPower or toPower then
		if fromPower ~= toPower then
			table.insert(errors, "LEVEL_INCOMPATIBLE")
		elseif fromDef.kind == "power" and toDef.powerDraw > 0 then
			local capacity = fromDef.powerCapacity or 0
			if Graph.powerLoad(graph, from.deviceId) + toDef.powerDraw > capacity then
				table.insert(errors, "POWER_OVERLOAD")
			end
		end
	elseif fromPort.signalClass == "SPEAKER_LEVEL" and toPort.signalClass ~= "SPEAKER_LEVEL" then
		table.insert(errors, "SPEAKER_TO_NON_SPEAKER")
		levelFactor = 0
	else
		local row = graph.catalog.levelMatch[fromPort.signalClass]
		local factor = if row then row[toPort.signalClass] else nil
		if factor == nil or factor <= 0 then
			table.insert(errors, "LEVEL_INCOMPATIBLE")
			levelFactor = 0
		else
			levelFactor = factor
			if factor < 1 then
				table.insert(warnings, "LEVEL_MISMATCH")
			end
		end

		if from.deviceId ~= to.deviceId and Graph.reaches(graph, to.deviceId, from.deviceId) then
			table.insert(errors, "CYCLE")
		end
	end

	return result(errors, warnings, levelFactor)
end

return Rules
