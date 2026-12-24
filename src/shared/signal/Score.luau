--!strict
-- Signal quality (GDD 3.4):
--   pathScore = 100 * product(device quality) * product(1 - cable noise) * product(levelFactor) * roomFactor
-- An incomplete path (disconnected, unpowered device, dead end) scores 0.
local Graph = require("./Graph")
local Types = require("../types")

type Graph = Types.Graph
type PortRef = Types.PortRef
type PathResult = Types.PathResult

local MAX_HOPS = 32

export type Options = { roomFactor: number? }

local Score = {}

local function broken(
	reason: Types.PathBreak,
	at: PortRef,
	deviceIds: { string },
	cableIds: { string }
): PathResult
	return {
		complete = false,
		breakReason = reason,
		breakAt = at,
		score = 0,
		deviceIds = deviceIds,
		cableIds = cableIds,
	}
end

-- Follow the signal from an output port to a sink.
function Score.traceFrom(graph: Graph, start: PortRef, options: Options?): PathResult
	local roomFactor = if options and options.roomFactor then options.roomFactor else 1
	local startDef = Graph.getDef(graph, start.deviceId)
	assert(startDef, "traceFrom: unknown device " .. start.deviceId)

	local deviceIds = { start.deviceId }
	local cableIds: { string } = {}
	local factor = startDef.qualityFactor

	if not Graph.isPowered(graph, start.deviceId) then
		return broken("NO_POWER", start, deviceIds, cableIds)
	end

	local current = start
	for _ = 1, MAX_HOPS do
		local conn = Graph.outgoing(graph, current)
		if not conn then
			return broken("DISCONNECTED", current, deviceIds, cableIds)
		end
		local cable = graph.catalog.cables[conn.cableId]
		table.insert(cableIds, conn.cableId)
		factor *= (1 - cable.noiseFactor) * conn.levelFactor

		local deviceId = conn.to.deviceId
		local def = Graph.getDef(graph, deviceId) :: Types.DeviceDef
		table.insert(deviceIds, deviceId)
		factor *= def.qualityFactor

		if not Graph.isPowered(graph, deviceId) then
			return broken("NO_POWER", conn.to, deviceIds, cableIds)
		end
		if def.isSink then
			return {
				complete = true,
				breakReason = nil,
				breakAt = nil,
				score = 100 * factor * roomFactor,
				deviceIds = deviceIds,
				cableIds = cableIds,
			}
		end
		local nextPortId = if def.passThrough then def.passThrough[conn.to.portId] else nil
		if not nextPortId then
			return broken("DEAD_END", conn.to, deviceIds, cableIds)
		end
		current = { deviceId = deviceId, portId = nextPortId }
	end
	return broken("DEAD_END", current, deviceIds, cableIds)
end

-- Trace a device by all its signal outputs. It is complete when every one arrives (a drum kit has three);
-- its score is their average, so each cable counts. The break is that of the first open output.
function Score.traceDevice(graph: Graph, deviceId: string, options: Options?): PathResult
	local def = Graph.getDef(graph, deviceId)
	assert(def, "traceDevice: unknown device " .. deviceId)
	local paths: { PathResult } = {}
	for _, port in def.ports do
		if port.direction == "out" and port.signalClass ~= "POWER" then
			table.insert(paths, Score.traceFrom(graph, { deviceId = deviceId, portId = port.id }, options))
		end
	end
	local first = paths[1]
	assert(first, "traceDevice: device has no signal output " .. deviceId)

	local whole = table.clone(first)
	local live, total = 0, 0
	local deviceIds: { string }, cableIds: { string } = {}, {}
	for _, path in paths do
		total += path.score
		if path.complete then
			live += 1
		elseif whole.complete then
			whole = table.clone(path)
		end
		for _, id in path.deviceIds do
			if not table.find(deviceIds, id) then
				table.insert(deviceIds, id)
			end
		end
		table.move(path.cableIds, 1, #path.cableIds, #cableIds + 1, cableIds)
	end
	whole.score = total / #paths
	whole.deviceIds, whole.cableIds = deviceIds, cableIds
	whole.live, whole.outputs = live, #paths
	return whole
end

-- Weighted average of path scores for what a client needs. Missing devices score 0.
function Score.evaluate(
	graph: Graph,
	requirement: Types.ClientRequirement,
	options: Options?
): Types.Evaluation
	local used: { [string]: boolean } = {}
	local items: { Types.ItemEvaluation } = {}
	local weighted, totalWeight = 0, 0

	for _, item in requirement.items do
		local deviceId: string? = nil
		for _, candidate in Graph.devicesOfDef(graph, item.defId) do
			if not used[candidate] then
				deviceId = candidate
				break
			end
		end

		local path: PathResult? = nil
		if deviceId then
			used[deviceId] = true
			path = Score.traceDevice(graph, deviceId, options)
			weighted += item.weight * (path :: PathResult).score
		end
		totalWeight += item.weight
		table.insert(items, { defId = item.defId, weight = item.weight, deviceId = deviceId, path = path })
	end

	return {
		signalScore = if totalWeight > 0 then weighted / totalWeight else 0,
		items = items,
	}
end

return Score
