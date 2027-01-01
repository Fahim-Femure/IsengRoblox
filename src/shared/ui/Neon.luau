--!strict
-- Roblox shows Neon much brighter than the colour a part has: from about half bright on, an orange is pure yellow and a
-- warm white is a lamp. `Neon.color` is the colour to give a part, so that it is seen in the one wanted.
--
-- Measured in Studio on 2027-01-02 with 216 patches, in the light of the game (server/lib/Scenery: contrast 0.05,
-- saturation 0.12), once with the tone mapper "Default" and once with "Retro"; the curve lies between the two. For the
-- world only: a picture on a card (ui/ModelThumb) shows the colour as it is.
local SEEN = { 0, 46, 108, 184, 244, 255 } -- a grey patch on the screen, 0..255
local GIVEN = { 30, 64, 88, 112, 136, 150 } -- the grey it had
local SATURATION = 1.12

local Neon = {}

local function given(seen: number): number
	for i = 2, #SEEN do
		if seen <= SEEN[i] then
			local t = (seen - SEEN[i - 1]) / (SEEN[i] - SEEN[i - 1])
			return GIVEN[i - 1] + (GIVEN[i] - GIVEN[i - 1]) * t
		end
	end
	return GIVEN[#GIVEN]
end

function Neon.color(wanted: Color3): Color3
	local grey = 255 * (0.2126 * wanted.R + 0.7152 * wanted.G + 0.0722 * wanted.B)
	local function one(share: number): number
		return math.round(given(math.max(0, grey + (255 * share - grey) / SATURATION)))
	end
	return Color3.fromRGB(one(wanted.R), one(wanted.G), one(wanted.B))
end

return Neon
