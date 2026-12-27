--!strict
-- Client satisfaction (GDD 4.2):
--   satisfaction = w.signal * signalFit + w.equipment * equipmentFit + w.environment * environmentFit
-- Each fit is 0..1. Inputs are an Evaluation from signal/Score plus comfort points.
local Catalog = require("../signal/Catalog")
local Types = require("../types")

export type Fits = { signal: number, equipment: number, environment: number }
export type Tier = "bonus" | "normal" | "poor"
-- great: they liked it. The others say what held the studio back: not everything they played was heard, a weak signal,
-- a bare room.
export type Remark = "great" | "cables" | "signal" | "room"
export type Result = {
	signalFit: number,
	equipmentFit: number,
	environmentFit: number,
	satisfaction: number,
	tier: Tier,
}

local Satisfaction = {}

local catalog = Catalog.default()

local function ratio(value: number, target: number): number
	if value ~= value then
		return 0
	end
	if target <= 0 then
		return 1
	end
	return math.clamp(value / target, 0, 1)
end

-- Can this studio host the client at all? Every required device (counting repeats) must be placed, or one
-- that stands for it.
-- A client who can't be served leaves without paying and without a heavy penalty (GDD 4.2).
function Satisfaction.canServe(placedDefIds: { string }, items: { Types.RequirementItem }): boolean
	local left = table.clone(placedDefIds)
	local open: { string } = {}
	for _, item in items do
		local index = table.find(left, item.defId)
		if index then
			table.remove(left, index)
		else
			table.insert(open, item.defId)
		end
	end
	for _, wanted in open do
		local found: number? = nil
		for index, defId in left do
			local def = catalog.devices[defId]
			if def and Catalog.fills(def, wanted) then
				found = index
				break
			end
		end
		if not found then
			return false
		end
		table.remove(left, found)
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

-- What the client says about it, for the player to see what would bring more (audit B4). `weights`: config/economy.
function Satisfaction.remark(r: Result, weights: { signal: number, environment: number }): Remark
	if r.tier == "bonus" then
		return "great"
	elseif r.equipmentFit < 1 then
		return "cables"
	end
	local signal, room = weights.signal * (1 - r.signalFit), weights.environment * (1 - r.environmentFit)
	return if signal > room then "signal" else "room"
end

return Satisfaction
