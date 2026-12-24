--!strict
-- "Suggest connection" (GDD 3.5): the single next step toward meeting a client's needs.
local Graph = require("./Graph")
local Rules = require("./Rules")
local Score = require("./Score")
local Types = require("../types")

type Graph = Types.Graph
type PortRef = Types.PortRef
type Hint = Types.Hint

local Hints = {}

-- Cable ids the player may use, lowest noise first. Defaults to every cable in the catalog.
local function sortedCables(graph: Graph, available: { string }?): { string }
	local ids: { string } = {}
	if available then
		for _, id in available do
			if graph.catalog.cables[id] then
				table.insert(ids, id)
			end
		end
	else
		for id in graph.catalog.cables do
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local na, nb = graph.catalog.cables[a].noiseFactor, graph.catalog.cables[b].noiseFactor
		if na ~= nb then
			return na < nb
		end
		return a < b
	end)
	return ids
end

type Candidate = { to: PortRef, cableId: string, levelFactor: number, hops: number, quality: number }

local MAX_HOPS = 4 -- devices between a source and the speaker
local NOWHERE = math.huge

local function isMixer(graph: Graph, deviceId: string): boolean
	return (Graph.getDef(graph, deviceId) :: Types.DeviceDef).kind == "mixer"
end

local function hasMixer(graph: Graph): boolean
	for _, deviceId in graph.deviceOrder do
		if isMixer(graph, deviceId) then
			return true
		end
	end
	return false
end

-- How many devices a signal still passes after it goes in at `to`, by the cables there are or could be;
-- NOWHERE if it cannot arrive. `seen`: the devices it came through.
local function hopsFrom(graph: Graph, to: PortRef, cables: { string }, seen: { string }): number
	local def = Graph.getDef(graph, to.deviceId) :: Types.DeviceDef
	if def.isSink then
		-- The speaker has one input. It is the mixer's, if there is one: whoever took it would play alone.
		return if isMixer(graph, seen[#seen]) or not hasMixer(graph) then 0 else NOWHERE
	end
	local nextPort = if def.passThrough then def.passThrough[to.portId] else nil
	if not nextPort or #seen >= MAX_HOPS or table.find(seen, to.deviceId) then
		return NOWHERE
	end
	local through = table.clone(seen)
	table.insert(through, to.deviceId)
	local from = { deviceId = to.deviceId, portId = nextPort }
	local conn = Graph.outgoing(graph, from)
	if conn then
		return 1 + hopsFrom(graph, conn.to, cables, through)
	end
	local best = NOWHERE
	for _, deviceId in graph.deviceOrder do
		for _, port in (Graph.getDef(graph, deviceId) :: Types.DeviceDef).ports do
			if port.direction == "in" and port.signalClass ~= "POWER" then
				local target = { deviceId = deviceId, portId = port.id }
				for _, cableId in cables do
					if Rules.check(graph, from, target, cableId).ok then
						best = math.min(best, 1 + hopsFrom(graph, target, cables, through))
						break
					end
				end
			end
		end
	end
	return best
end

local function better(a: Candidate, b: Candidate): boolean
	if (a.hops == NOWHERE) ~= (b.hops == NOWHERE) then
		return b.hops == NOWHERE
	elseif a.levelFactor ~= b.levelFactor then
		return a.levelFactor > b.levelFactor
	elseif a.hops ~= b.hops then
		return a.hops < b.hops
	end
	return a.quality > b.quality
end

-- Best free input for an open output: one from where the signal can go on, then the highest level match,
-- the shortest way, the better device, the lowest noise, and device order.
local function bestTarget(graph: Graph, from: PortRef, cables: { string }): Candidate?
	local best: Candidate? = nil
	for _, deviceId in graph.deviceOrder do
		local def = Graph.getDef(graph, deviceId) :: Types.DeviceDef
		for _, port in def.ports do
			if port.direction == "in" then
				local to = { deviceId = deviceId, portId = port.id }
				for _, cableId in cables do
					local check = Rules.check(graph, from, to, cableId)
					if check.ok then
						local candidate = {
							to = to,
							cableId = cableId,
							levelFactor = check.levelFactor,
							hops = hopsFrom(graph, to, cables, { from.deviceId }),
							quality = def.qualityFactor,
						}
						if best == nil or better(candidate, best) then
							best = candidate
						end
						break -- cables are sorted; the first valid one is the best for this port
					end
				end
			end
		end
	end
	return best
end

local function powerHint(graph: Graph, deviceId: string, cables: { string }): Hint
	local def = Graph.getDef(graph, deviceId) :: Types.DeviceDef
	local powerPortId: string? = nil
	for _, port in def.ports do
		if port.signalClass == "POWER" and port.direction == "in" then
			powerPortId = port.id
			break
		end
	end
	if powerPortId then
		local to = { deviceId = deviceId, portId = powerPortId }
		for _, stripId in graph.deviceOrder do
			local stripDef = Graph.getDef(graph, stripId) :: Types.DeviceDef
			if stripDef.kind == "power" then
				for _, port in stripDef.ports do
					local from = { deviceId = stripId, portId = port.id }
					for _, cableId in cables do
						if Rules.check(graph, from, to, cableId).ok then
							return {
								kind = "POWER",
								from = from,
								to = to,
								cableId = cableId,
								deviceId = deviceId,
							}
						end
					end
				end
			end
		end
	end
	return { kind = "NO_POWER_SOCKET", deviceId = deviceId }
end

function Hints.next(graph: Graph, requirement: Types.ClientRequirement, availableCables: { string }?): Hint
	local cables = sortedCables(graph, availableCables)
	local evaluation = Score.evaluate(graph, requirement)

	for _, item in evaluation.items do
		if not item.deviceId then
			return { kind = "MISSING_DEVICE", defId = item.defId }
		end
		local path = item.path :: Types.PathResult
		if not path.complete then
			local at = path.breakAt :: PortRef
			if path.breakReason == "NO_POWER" then
				return powerHint(graph, at.deviceId, cables)
			elseif path.breakReason == "DISCONNECTED" then
				local target = bestTarget(graph, at, cables)
				if target then
					return { kind = "CONNECT", from = at, to = target.to, cableId = target.cableId }
				end
				return { kind = "NO_TARGET", from = at, deviceId = at.deviceId }
			else
				return { kind = "NO_TARGET", from = at, deviceId = at.deviceId }
			end
		end
	end

	return { kind = "DONE" }
end

return Hints
