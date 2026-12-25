--!strict
-- Which part of the video belongs to an instrument out of an Encore case (config/caseFilms, D64). Pure.
local cases = require("../config/cases")
local config = require("../config/caseFilms")

-- Where a film starts and ends in the video, in seconds.
export type Film = { from: number, to: number }

local Films = {}

local films: { [string]: Film } = {}
for _, item in cases.items do
	local place = table.find(config.order, item.id)
	if place then
		local from = (place - 1) * config.slot
		films[item.id] = { from = from, to = from + config.seconds[item.rating] }
	end
end

-- Whether the video is on Roblox. Until then the cases open as they did before.
function Films.isReady(): boolean
	return config.id > 0
end

function Films.url(): string
	return string.format("rbxassetid://%.0f", config.id)
end

-- The film of an instrument, nil if there is none.
function Films.of(itemId: string): Film?
	return films[itemId]
end

return Films
