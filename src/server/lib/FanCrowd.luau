--!strict
-- The people with their phones up when a special band comes (D54). They walk ahead of it, line its way to the Green
-- Room, then its way to the studio, and go home when the music starts. They are no clients: they pay nothing, take
-- no place and block nobody. Where they stand is worked out in clients/Fans; every screen turns them towards the
-- band and lets them take pictures (NpcController).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local clients = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("clients")
local Fans = require(clients:WaitForChild("Fans") :: ModuleScript) :: any
local ClientFigures = require(script.Parent:WaitForChild("ClientFigures") :: ModuleScript) :: any

local FOLLOW = 0.18 -- seconds between two who set off

export type Crowd = { figures: { any }, count: number }

local FanCrowd = {}

-- Seconds a band waits before it sets off, so that they are there first.
FanCrowd.AHEAD = 5
FanCrowd.AHEAD_TO_STUDIO = 2.5

-- `npcs`: who comes, one figure each, at most as many as the grade brings. `star`: the figure of whoever speaks for
-- the band. `side`: the station they come from (1, 2), the band's own.
function FanCrowd.new(
	plotIndex: number,
	gradeId: string,
	npcs: { any },
	star: any,
	side: number,
	way: { any },
	blocks: { any }
): Crowd
	local spots = Fans.spots(way, math.min(#npcs, Fans.count(gradeId)), blocks)
	local crowd: Crowd = { figures = {}, count = #spots }
	for i, spot in spots do
		local figure = ClientFigures.fan(plotIndex, npcs[i], side, star)
		-- Whoever goes furthest leaves first.
		ClientFigures.toSpot(figure, spot, spot.look, blocks, (#spots - i) * FOLLOW)
		table.insert(crowd.figures, figure)
	end
	return crowd
end

-- Along another way of the band.
function FanCrowd.follow(crowd: Crowd, way: { any }, blocks: { any })
	local spots = Fans.spots(way, #crowd.figures, blocks)
	for i, figure in crowd.figures do
		local spot = spots[i]
		if spot then
			ClientFigures.toSpot(figure, spot, spot.look, blocks, (i - 1) * FOLLOW)
		end
	end
end

function FanCrowd.leave(crowd: Crowd, blocks: { any })
	for i, figure in crowd.figures do
		ClientFigures.leave(figure, blocks, nil, nil, (i - 1) * FOLLOW * 2)
	end
	table.clear(crowd.figures)
end

return FanCrowd
