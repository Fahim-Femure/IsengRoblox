--!strict
-- What the technician does (M2 K7): the steps from the wiring as it is to one that serves a client as
-- well as the gear allows. Cables in the way are unplugged, all others stay where the player put them.
local Graph = require("./Graph")
local Hints = require("./Hints")
local Score = require("./Score")
local Types = require("../types")
local Wiring = require("./Wiring")

type Graph = Types.Graph
type PortRef = Types.PortRef
type Requirement = Types.ClientRequirement

export type Step =
	{ kind: "plug", from: PortRef, to: PortRef, cableId: string }
	| { kind: "unplug", at: PortRef }

local MAX_STEPS = 100
local SAME_SCORE = 0.01

local AutoPatch = {}

local function copyOf(graph: Graph, withCables: boolean): Graph
	local copy = Graph.new(graph.catalog)
	for _, id in graph.deviceOrder do
		Graph.addDevice(copy, id, graph.devices[id].defId)
	end
	if withCables then
		for _, conn in graph.connections do
			Graph.addConnection(copy, conn)
		end
	end
	return copy
end

-- Plugs in what the hints say until nothing is left to do. Changes the graph. Returns the last hint: DONE,
-- or what is missing (gear, a free input, a socket).
function AutoPatch.finish(
	graph: Graph,
	requirement: Requirement,
	cables: { string },
	steps: { Step }?
): Types.Hint
	local hint = Hints.next(graph, requirement, cables)
	for _ = 1, MAX_STEPS do
		local from, to, cableId = hint.from, hint.to, hint.cableId
		if not (from and to and cableId) or not Wiring.connect(graph, from, to, cableId).ok then
			break
		end
		if steps then
			table.insert(steps, { kind = "plug", from = from, to = to, cableId = cableId })
		end
		hint = Hints.next(graph, requirement, cables)
	end
	return hint
end

local function scoreOf(graph: Graph, requirement: Requirement): number
	local evaluation = Score.evaluate(graph, requirement)
	for _, item in evaluation.items do
		if not (item.path and item.path.complete) then
			return -1
		end
	end
	return evaluation.signalScore
end

local function same(a: PortRef, b: PortRef): boolean
	return a.deviceId == b.deviceId and a.portId == b.portId
end

-- `cables`: the ones the player owns. No steps: it is fine as it is, or nothing can be done.
function AutoPatch.plan(graph: Graph, requirement: Requirement, cables: { string }): { Step }
	local ideal = copyOf(graph, false)
	local all: { Step } = {}
	if AutoPatch.finish(ideal, requirement, cables, all).kind ~= "DONE" then
		-- It cannot be finished. Plug in what is possible and leave the rest to the player.
		local partly: { Step } = {}
		AutoPatch.finish(copyOf(graph, true), requirement, cables, partly)
		return partly
	end
	local best = scoreOf(ideal, requirement) - SAME_SCORE
	if scoreOf(graph, requirement) >= best then
		return {}
	end
	local more, added = copyOf(graph, true), {} :: { Step }
	AutoPatch.finish(more, requirement, cables, added)
	if scoreOf(more, requirement) >= best then
		return added
	end

	-- Something is in the way or not good enough: keep only what fits the ideal wiring.
	local steps: { Step } = {}
	local kept = copyOf(graph, true)
	for _, conn in graph.connections do
		for _, want in ideal.connections do
			local touches = same(conn.from, want.from) or same(conn.to, want.to)
			local isIt = same(conn.from, want.from)
				and same(conn.to, want.to)
				and conn.cableId == want.cableId
			if touches and not isIt then
				Graph.removeConnectionAt(kept, conn.from)
				table.insert(steps, { kind = "unplug", at = conn.from })
				break
			end
		end
	end
	for _, want in ideal.connections do
		if not Graph.connectionAt(kept, want.from) then
			if not Wiring.connect(kept, want.from, want.to, want.cableId).ok then
				break
			end
			table.insert(steps, { kind = "plug", from = want.from, to = want.to, cableId = want.cableId })
		end
	end
	if scoreOf(kept, requirement) >= best then
		return steps
	end

	-- A cable that stayed gets in the way after all (an overloaded strip): start over.
	local fresh: { Step } = {}
	for _, conn in graph.connections do
		table.insert(fresh, { kind = "unplug", at = conn.from })
	end
	for _, step in all do
		table.insert(fresh, step)
	end
	return fresh
end

return AutoPatch
