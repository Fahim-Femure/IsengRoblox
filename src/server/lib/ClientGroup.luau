--!strict
-- The people behind one client (D42): somebody who comes alone, or a band of two to four who share one
-- place in the line, walk in single file and each play their own instrument. ClientService only knows the
-- group; ClientFigures moves each of them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stage = require(Shared:WaitForChild("clients"):WaitForChild("Stage") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local ClientFigures = require(script.Parent:WaitForChild("ClientFigures") :: ModuleScript) :: any

local BEHIND = plotConfig.visitors.file / plotConfig.visitors.speed -- seconds between two in a file
local ALONE = "mic_dynamic" -- what somebody who comes alone stands at

export type Person = { npc: any, at: string? } -- at: the device they play (config/archetypes members)
export type Group = { figures: { any }, plays: { string }, ids: { string } } -- ids: of the NPCs

local ClientGroup = {}

-- They come out of the station on this side of the plot, the first of `people` in front. `show`: they are a
-- special band, and look it (ClientFigures.Show).
function ClientGroup.new(plotIndex: number, people: { Person }, side: number, show: any?): Group
	local group: Group = { figures = {}, plays = {}, ids = {} }
	for i, person in people do
		table.insert(group.figures, ClientFigures.new(plotIndex, person.npc, side, person.at, show, i == 1))
		table.insert(group.plays, person.at or ALONE)
		table.insert(group.ids, person.npc.id)
	end
	return group
end

-- `blocks`: what stands on the plot (plot/Site.blocks). Called again when that changed on their way.
-- `head`: seconds they wait first.
function ClientGroup.toQueue(group: Group, place: number, blocks: { any }, again: boolean?, head: number?)
	for i, figure in group.figures do
		if not again then
			ClientFigures.toQueue(figure, place, blocks, i, (head or 0) + (i - 1) * BEHIND)
		elseif ClientFigures.isWalking(figure) then
			ClientFigures.toQueue(figure, place, blocks, i)
		end
	end
end

-- Each to their instrument, in the studio that stands at `site`. `items`: the gear in it. Called again when
-- the gear moved.
function ClientGroup.toStudio(
	group: Group,
	studio: any,
	site: any,
	blocks: { any },
	items: { any },
	head: number?
)
	for i, spot in Stage.spots(studio, items, group.plays) do
		local delay = (head or 0) + (i - 1) * BEHIND
		ClientFigures.toStudio(group.figures[i], studio, site, blocks, items, spot, delay)
	end
end

function ClientGroup.setPlaying(group: Group, playing: boolean)
	for _, figure in group.figures do
		ClientFigures.setPlaying(figure, playing)
	end
end

-- What they play while their session runs, and how good their signal is (0 to 1). The first one carries it for all.
function ClientGroup.setSong(group: Group, id: string, share: number)
	ClientFigures.setSong(group.figures[1], id, share)
end

-- The one who speaks for them pays. `remark`: what they say about it (clients/Satisfaction).
function ClientGroup.paid(group: Group, userId: number, cash: number, reputation: number, remark: string)
	ClientFigures.paid(group.figures[1], userId, cash, reputation, remark)
end

function ClientGroup.leave(group: Group, blocks: { any }, studio: any?, items: { any }?)
	for i, figure in group.figures do
		ClientFigures.leave(figure, blocks, studio, items, (i - 1) * BEHIND)
	end
end

-- Server time at which the last of them is where they are going.
function ClientGroup.arrivesAt(group: Group): number
	local last = 0
	for _, figure in group.figures do
		last = math.max(last, ClientFigures.arrivesAt(figure))
	end
	return last
end

return ClientGroup
