--!strict
-- Client satisfaction (GDD 4.2):
--   satisfaction = w.signal * signalFit + w.equipment * equipmentFit + w.environment * environmentFit
-- Each fit is 0..1. Inputs are an Evaluation from signal/Score plus comfort points.
local Types = require("../types")

export type Fits = { signal: number, equipment: number, environment: number }
export type Tier = "bonus" | "normal" | "poor"
export type Result = {
	signalFit: number,
	equipmentFit: number,
	environmentFit: number,
	satisfaction: number,
	tier: Tier,
}

local Satisfaction = {}

local function ratio(value: number, target: number): number
	if value ~= value then
		return 0
	end
	if target <= 0 then
		return 1
	end
	return math.clamp(value / target, 0, 1)
end

-- Can this studio host the client at all? Every required device (counting repeats) must be placed.
-- A client who can't be served leaves without paying and without a heavy penalty (GDD 4.2).
function Satisfaction.canServe(placedDefIds: { string }, items: { Types.RequirementItem }): boolean
	local available: { [string]: number } = {}
	for _, defId in placedDefIds do
		available[defId] = (available[defId] or 0) + 1
	end
	for _, item in items do
		local left = available[item.defId] or 0
		if left <= 0 then
			return false
		end
		available[item.defId] = left - 1
	end
	return true
end

function Satisfaction.signalFit(signalScore: number, targetSignal: number): number
	return ratio(signalScore, targetSignal)
end

-- Weighted share of required devices whose signal actually reaches the output.
function Satisfaction.equipmentFit(evaluation: Types.Evaluation): number
	local total, ready = 0, 0
	for _, item in evaluation.items do
		total += item.weight
		if item.path and item.path.complete then
			ready += item.weight
		end
	end
	return if total > 0 then ready / total else 0
end

function Satisfaction.environmentFit(comfort: number, environmentTarget: number): number
	return ratio(comfort, environmentTarget)
end

function Satisfaction.tier(satisfaction: number, thresholds: { bonus: number, normal: number }): Tier
	if satisfaction >= thresholds.bonus then
		return "bonus"
	elseif satisfaction >= thresholds.normal then
		return "normal"
	end
	return "poor"
end

function Satisfaction.evaluate(
	evaluation: Types.Evaluation,
	archetype: Types.Archetype,
	comfort: number,
	economy: any
): Result
	local signalFit = Satisfaction.signalFit(evaluation.signalScore, archetype.targetSignal)
	local equipmentFit = Satisfaction.equipmentFit(evaluation)
	local environmentFit = Satisfaction.environmentFit(comfort, archetype.environmentTarget)
	local w = economy.weights
	local satisfaction =
		math.clamp(w.signal * signalFit + w.equipment * equipmentFit + w.environment * environmentFit, 0, 1)
	return {
		signalFit = signalFit,
		equipmentFit = equipmentFit,
		environmentFit = environmentFit,
		satisfaction = satisfaction,
		tier = Satisfaction.tier(satisfaction, economy.thresholds),
	}
end

return Satisfaction
