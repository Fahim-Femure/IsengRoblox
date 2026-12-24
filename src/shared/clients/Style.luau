--!strict
-- What a studio's style (config/styles) does to a client. `apply` gives the client as they are in that
-- studio, so everything after it (pay, goal, length) needs to know nothing about styles.
local Types = require("../types")
local styles = require("../config/styles")

local Style = {}

local byId: { [string]: Types.StyleDef } = {}
for _, style in styles.list do
	byId[style.id] = style
end
local known: { [Types.Archetype]: { [string]: Types.Archetype } } = {}

function Style.get(styleId: string?): Types.StyleDef?
	return if styleId then byId[styleId] else nil
end

function Style.isLiked(styleId: string?, archetypeId: string): boolean
	local style = Style.get(styleId)
	return style ~= nil and table.find(style.likes, archetypeId) ~= nil
end

function Style.apply(archetype: Types.Archetype, styleId: string?): Types.Archetype
	local style = Style.get(styleId)
	if not style or not Style.isLiked(styleId, archetype.id) then
		return archetype
	end
	known[archetype] = known[archetype] or {}
	local done = known[archetype][style.id]
	if not done then
		done = table.clone(archetype)
		done.basePay = math.floor(archetype.basePay * style.pay + 0.5)
		done.targetSignal = math.max(1, archetype.targetSignal + (style.targetSignal or 0))
		done.environmentTarget = math.max(0, archetype.environmentTarget + (style.environmentTarget or 0))
		done.sessionSeconds = archetype.sessionSeconds * (style.sessionSeconds or 1)
		done.overshoot = style.overshoot
		known[archetype][style.id] = done
	end
	return done
end

-- The share a client pays on top for a signal above their goal.
function Style.overshoot(archetype: Types.Archetype, signalScore: number): number
	local more = archetype.overshoot
	if not more then
		return 0
	end
	return math.clamp((signalScore - archetype.targetSignal) * more.perPoint, 0, more.max)
end

-- Cash to give a studio of this price another style.
function Style.switchCost(studioPrice: number): number
	return math.max(styles.switchMin, math.floor(studioPrice * styles.switchShare + 0.5))
end

return Style
