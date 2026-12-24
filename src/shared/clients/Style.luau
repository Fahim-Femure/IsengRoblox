--!strict
-- What a studio and its style (config/studios `pay`, config/styles) do to a client. `apply` gives the client
-- as they are in that studio, so everything after it (pay, goal, length) needs to know nothing about styles.
local Types = require("../types")
local studios = require("../config/studios")
local styles = require("../config/styles")

local Style = {}

local byId: { [string]: Types.StyleDef } = {}
for _, style in styles.list do
	byId[style.id] = style
end
local payOf: { [string]: number } = {}
for _, studio in studios do
	payOf[studio.id] = studio.pay or 1
end
local known: { [Types.Archetype]: { [string]: Types.Archetype } } = {}

function Style.get(styleId: string?): Types.StyleDef?
	return if styleId then byId[styleId] else nil
end

function Style.isLiked(styleId: string?, archetypeId: string): boolean
	local style = Style.get(styleId)
	return style ~= nil and table.find(style.likes, archetypeId) ~= nil
end

-- `studioId`: where; without it only the style counts.
function Style.apply(archetype: Types.Archetype, styleId: string?, studioId: string?): Types.Archetype
	local style = if Style.isLiked(styleId, archetype.base or archetype.id) then Style.get(styleId) else nil
	local pay = if studioId then payOf[studioId] or 1 else 1
	if not style and pay == 1 then
		return archetype
	end
	local key = (if style then style.id else "") .. "/" .. pay
	known[archetype] = known[archetype] or {}
	local done = known[archetype][key]
	if not done then
		done = table.clone(archetype)
		done.basePay = math.floor(archetype.basePay * pay * (if style then style.pay else 1) + 0.5)
		if style then
			done.targetSignal = math.max(1, archetype.targetSignal + (style.targetSignal or 0))
			done.environmentTarget = math.max(0, archetype.environmentTarget + (style.environmentTarget or 0))
			done.sessionSeconds = archetype.sessionSeconds * (style.sessionSeconds or 1)
			done.overshoot = style.overshoot
		end
		known[archetype][key] = done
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
