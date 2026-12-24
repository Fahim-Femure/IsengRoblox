--!strict
-- Can a studio host a client with the gear that stands in it (GDD 4.2)? Having every instrument is not
-- enough: each must find an input that takes its plug, and power (M2). An accepted client cannot be
-- sent away again, so nobody is offered a studio where they could never play.
local AutoPatch = require("../signal/AutoPatch")
local Catalog = require("../signal/Catalog")
local Graph = require("../signal/Graph")
local Satisfaction = require("./Satisfaction")
local Types = require("../types")
local economy = require("../config/economy")

-- GEAR: something the client plays is missing. INPUT: nothing takes the plug of a device. SPEAKER: the
-- same for the mixer. POWER: no socket is left for a device.
export type Verdict = "OK" | "GEAR" | "INPUT" | "SPEAKER" | "POWER"
type Answer = { verdict: Verdict, defId: string? }

local Fit = {}

local catalog = Catalog.default()
local known: { [string]: Answer } = {} -- asked over and over for the same few studios
local knownCount = 0
local MAX_KNOWN = 500

local function work(defIds: { string }, archetype: Types.Archetype): Answer
	if not Satisfaction.canServe(defIds, archetype.items) then
		return { verdict = "GEAR" }
	end
	local graph = Graph.new(catalog)
	for i, defId in defIds do
		if catalog.devices[defId] then
			Graph.addDevice(graph, "d" .. i, defId)
		end
	end
	local requirement = { id = archetype.id, displayName = archetype.displayName, items = archetype.items }
	-- Every other cable has the plugs of one of these.
	local last = AutoPatch.finish(graph, requirement, economy.starterCables)
	if last.kind == "DONE" then
		return { verdict = "OK" }
	end
	local device = if last.deviceId then graph.devices[last.deviceId] else nil
	local defId = if device then device.defId else nil
	if last.kind == "NO_POWER_SOCKET" then
		return { verdict = "POWER", defId = defId }
	elseif defId and catalog.devices[defId].kind == "mixer" then
		return { verdict = "SPEAKER" }
	end
	return { verdict = "INPUT", defId = defId }
end

-- `defIds`: everything placed in the studio. The second value names the device in question (INPUT, POWER).
function Fit.check(defIds: { string }, archetype: Types.Archetype): (Verdict, string?)
	local sorted = table.clone(defIds)
	table.sort(sorted)
	local key = archetype.id .. "|" .. table.concat(sorted, ",")
	local answer = known[key]
	if not answer then
		if knownCount >= MAX_KNOWN then
			known, knownCount = {}, 0
		end
		answer = work(sorted, archetype)
		known[key] = answer
		knownCount += 1
	end
	return answer.verdict, answer.defId
end

return Fit
