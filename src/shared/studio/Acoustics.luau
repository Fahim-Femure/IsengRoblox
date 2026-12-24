--!strict
-- What a room does for the signal (GDD 3.4 roomFactor, D44): acoustic treatment adds a little each, up to
-- a limit, and so does a control room that all mixers and speakers of the studio stand in, away from the
-- band. A bare room neither helps nor hurts.
local Layout = require("./Layout")
local Types = require("../types")
local decor = require("../config/decor")
local devices = require("../config/devices")
local economy = require("../config/economy")

local Acoustics = {}

local signalOf: { [string]: number } = {}
for _, d in decor do
	signalOf[d.id] = d.signal or 0
end
local kindOf: { [string]: string } = {}
for _, d in devices do
	kindOf[d.id] = d.kind
end

function Acoustics.treatment(items: { Layout.Placed }): number
	local total = 0
	for _, item in items do
		total += signalOf[item.defId] or 0
	end
	return math.min(total, economy.acoustics.maxTreatment)
end

-- Whether the control room is used as one. False in a studio without.
function Acoustics.controlled(studio: Types.StudioDef, items: { Layout.Placed }): boolean
	local control = studio.control
	if not control then
		return false
	end
	local mixer, output = false, false
	for _, item in items do
		local kind = kindOf[item.defId]
		if kind == "mixer" or kind == "output" then
			if item.spot.z > control then
				return false
			end
			mixer = mixer or kind == "mixer"
			output = output or kind == "output"
		end
	end
	return mixer and output
end

function Acoustics.factor(studio: Types.StudioDef, items: { Layout.Placed }): number
	local control = if Acoustics.controlled(studio, items) then economy.acoustics.controlRoom else 0
	return 1 + Acoustics.treatment(items) + control
end

return Acoustics
