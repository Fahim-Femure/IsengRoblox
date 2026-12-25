--!strict
-- Where a studio stands on its plot (D54). Players put their studios where they like: anywhere on the plot, turned
-- to any of the four sides, as long as they stay clear of the yard and the lobby, keep a little distance to each
-- other, and every door can still be reached from the street. The server decides with these rules; the client
-- colours its preview with the same ones.
--
-- Plot coordinates (config/plot): x from the left as seen from the street, z away from it. A spot is the middle of
-- the studio; `r` is the side its door is on, as for gear (studio/Layout): 0 = the street, 90 = right.
-- Studio coordinates: x from the left wall as seen from in front of its door, z from the front.
local FloorRoute = require("../studio/FloorRoute")
local Layout = require("../studio/Layout")
local Studios = require("../studio/Studios")
local Types = require("../types")
local plot = require("../config/plot")

export type Point = Layout.Point
export type Spot = { x: number, z: number, r: number }
export type Site = { id: string, x: number, z: number, r: number, w: number, d: number }
export type SiteError = "OFF_PLOT" | "KEEP_FREE" | "TOO_CLOSE" | "DOOR_BLOCKED" | "NO_WAY"

type Rect = { x0: number, z0: number, x1: number, z1: number }

local Site = {}

Site.GRID = 2 -- studs; studios stand on steps of this
Site.GAP = 2 -- between two studios
Site.DOORSTEP = 6 -- in front of a door that stays free
local OUTSIDE, INSIDE = 3.5, 1 -- where a client stands in front of a door, and just behind it
local EDGE = 2 -- between a studio and the edge of the plot
local PAD = 1.4 -- how far clients keep from walls
local CELL = 2 -- of the grid that finds out whether a door can be reached
local CLEAR = 1.7 -- a cell this far from every wall can be walked on; more than PAD, so FloorRoute finds a way too

local W, D = plot.size[1], plot.size[2]

local function boxOf(rect: { number }): Layout.Box
	local depth = (rect[4] - rect[2]) / 2
	return {
		x = (rect[1] + rect[3]) / 2,
		z = (rect[2] + rect[4]) / 2,
		r = 0,
		half = (rect[3] - rect[1]) / 2,
		front = depth,
		back = depth,
	}
end

local reserved: { Layout.Box } = {}
for _, rect in plot.reserved do
	table.insert(reserved, boxOf(rect))
end
local furniture: { Layout.Box } = {}
for _, rect in plot.walls do
	table.insert(furniture, boxOf(rect))
end

-- Making sites ---------------------------------------------------------------------

function Site.of(studioId: string, spot: Spot): Site?
	local def = Studios.def(studioId)
	if not def then
		return nil
	end
	return { id = studioId, x = spot.x, z = spot.z, r = spot.r, w = def.size[1], d = def.size[2] }
end

-- The studios of a save that stand somewhere, small ones first. `except`: leave this one out.
function Site.list(studios: { [string]: any }, except: string?): { Site }
	local result = {}
	for _, def in Studios.owned(studios) do
		local saved = studios[def.id]
		if saved.x and def.id ~= except then
			table.insert(result, Site.of(def.id, saved) :: Site)
		end
	end
	return result
end

function Site.find(sites: { Site }, studioId: string): Site?
	for _, site in sites do
		if site.id == studioId then
			return site
		end
	end
	return nil
end

-- The floor it covers, `grow` studs larger on every side.
function Site.box(site: Site, grow: number?): Layout.Box
	local g = grow or 0
	return {
		x = site.x,
		z = site.z,
		r = site.r,
		half = site.w / 2 + g,
		front = site.d / 2 + g,
		back = site.d / 2 + g,
	}
end

-- Coordinates ----------------------------------------------------------------------

function Site.toPlot(site: Site, p: Point): Point
	local a = math.rad(site.r)
	local s, c = math.sin(a), math.cos(a)
	local u, v = p.x - site.w / 2, p.z - site.d / 2
	return { x = site.x + c * u - s * v, z = site.z + s * u + c * v }
end

function Site.toStudio(site: Site, p: Point): Point
	local a = math.rad(site.r)
	local s, c = math.sin(a), math.cos(a)
	local dx, dz = p.x - site.x, p.z - site.z
	return { x = c * dx + s * dz + site.w / 2, z = -s * dx + c * dz + site.d / 2 }
end

function Site.contains(site: Site, p: Point): boolean
	local at = Site.toStudio(site, p)
	return at.x > 0 and at.x < site.w and at.z > 0 and at.z < site.d
end

-- The middle of its door, `out` studs in front of it (less than 0: inside).
function Site.door(site: Site, out: number): Point
	return Site.toPlot(site, { x = site.w / 2, z = -out })
end

function Site.outside(site: Site): Point
	return Site.door(site, OUTSIDE)
end

function Site.inside(site: Site): Point
	return Site.door(site, -INSIDE)
end

local function doorstep(site: Site): Layout.Box
	local at = Site.door(site, Site.DOORSTEP / 2)
	return {
		x = at.x,
		z = at.z,
		r = site.r,
		half = Layout.DOOR_WIDTH / 2,
		front = Site.DOORSTEP / 2 - 0.05,
		back = Site.DOORSTEP / 2 - 0.05,
	}
end

local function extent(box: Layout.Box): Rect
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for _, p in Layout.corners(box) do
		x0, z0 = math.min(x0, p.x), math.min(z0, p.z)
		x1, z1 = math.max(x1, p.x), math.max(z1, p.z)
	end
	return { x0 = x0, z0 = z0, x1 = x1, z1 = z1 }
end

-- Ways -----------------------------------------------------------------------------

-- What clients walk round on a plot: the studios, the lobby, the Green Room, the pedestals.
function Site.blocks(sites: { Site }): { Layout.Box }
	local list = table.clone(furniture)
	for _, site in sites do
		table.insert(list, Site.box(site))
	end
	return list
end

-- From one point outside the studios to another. Without the first point.
function Site.way(from: Point, to: Point, blocks: { Layout.Box }): { Point }
	local bounds = { x0 = 1, z0 = 1, x1 = W - 1, z1 = D - 1 }
	local list = FloorRoute.find(from, to, blocks, PAD, bounds)
	table.remove(list, 1)
	return list
end

-- The studios nobody can get to from the street, by id: somebody is walled in.
function Site.cutOff(sites: { Site }): { [string]: boolean }
	local rects: { Rect } = {}
	for _, box in Site.blocks(sites) do
		table.insert(rects, extent(box))
	end
	local cols, rows = math.floor(W / CELL), math.floor(D / CELL)
	-- 1 = can be walked on, 2 = reached
	local cells = table.create(cols * rows, 1)
	for _, r in rects do
		local c0 = math.max(0, math.floor((r.x0 - CLEAR) / CELL - 0.5) + 1)
		local c1 = math.min(cols - 1, math.ceil((r.x1 + CLEAR) / CELL - 0.5) - 1)
		local r0 = math.max(0, math.floor((r.z0 - CLEAR) / CELL - 0.5) + 1)
		local r1 = math.min(rows - 1, math.ceil((r.z1 + CLEAR) / CELL - 0.5) - 1)
		for row = r0, r1 do
			for col = c0, c1 do
				cells[row * cols + col + 1] = 0
			end
		end
	end
	local function cellOf(p: Point): number
		local col = math.clamp(math.floor(p.x / CELL), 0, cols - 1)
		local row = math.clamp(math.floor(p.z / CELL), 0, rows - 1)
		return row * cols + col + 1
	end
	local gate = cellOf({ x = plot.visitors.gates[1], z = plot.visitors.yard })
	cells[gate] = 2
	local open = { gate }
	while #open > 0 do
		local at = table.remove(open) :: number
		local col, row = (at - 1) % cols, (at - 1) // cols
		for _, step in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local c, r = col + step[1], row + step[2]
			if c >= 0 and c < cols and r >= 0 and r < rows then
				local next_ = r * cols + c + 1
				if cells[next_] == 1 then
					cells[next_] = 2
					table.insert(open, next_)
				end
			end
		end
	end
	local result = {}
	for _, site in sites do
		if cells[cellOf(Site.outside(site))] ~= 2 then
			result[site.id] = true
		end
	end
	return result
end

-- Rules ----------------------------------------------------------------------------

local function snap(value: number): number
	return math.floor(value / Site.GRID + 0.5) * Site.GRID
end

-- The nearest spot to `wish` that is on the plot, on the grid and square to it.
function Site.fit(studioId: string, wish: Spot): Spot
	local def = Studios.def(studioId) :: Types.StudioDef
	local r = (math.floor(wish.r / 90 + 0.5) * 90) % 360
	local w, d = def.size[1], def.size[2]
	if r % 180 == 90 then
		w, d = d, w
	end
	local function within(value: number, half: number, size: number): number
		local low = math.ceil((half + EDGE) / Site.GRID) * Site.GRID
		local high = math.floor((size - half - EDGE) / Site.GRID) * Site.GRID
		return math.clamp(snap(value), low, math.max(low, high))
	end
	return { x = within(wish.x, w / 2, W), z = within(wish.z, d / 2, D), r = r }
end

-- Whether a studio may stand there among `others`.
function Site.check(studioId: string, spot: Spot, others: { Site }): (boolean, SiteError?)
	local fitted = Site.fit(studioId, spot)
	if fitted.x ~= spot.x or fitted.z ~= spot.z or fitted.r ~= spot.r then
		return false, "OFF_PLOT"
	end
	local site = Site.of(studioId, spot) :: Site
	local box = Site.box(site)
	for _, area in reserved do
		if Layout.overlaps(box, area) then
			return false, "KEEP_FREE"
		end
	end
	local wide = Site.box(site, Site.GAP)
	for _, other in others do
		if Layout.overlaps(wide, Site.box(other)) then
			return false, "TOO_CLOSE"
		end
	end
	local step = doorstep(site)
	local room = extent(step)
	if room.x0 < 0 or room.z0 < 0 or room.x1 > W or room.z1 > D then
		return false, "DOOR_BLOCKED"
	end
	for _, wall in furniture do
		if Layout.overlaps(step, wall) then
			return false, "DOOR_BLOCKED"
		end
	end
	for _, other in others do
		if Layout.overlaps(step, Site.box(other)) or Layout.overlaps(doorstep(other), box) then
			return false, "DOOR_BLOCKED"
		end
	end
	local all = table.clone(others)
	table.insert(all, site)
	if next(Site.cutOff(all)) ~= nil then
		return false, "NO_WAY"
	end
	return true, nil
end

-- The free spot nearest to `wish`, turned as wished if it can be, or nil if the plot is full.
function Site.nearest(studioId: string, wish: Spot, others: { Site }): Spot?
	local first = Site.fit(studioId, wish)
	if Site.check(studioId, first, others) then
		return first
	end
	local STEP = 4
	for _, turn in { 0, 90, 270, 180 } do
		local tries = {}
		for x = 0, W, STEP do
			for z = 0, D, STEP do
				local spot = Site.fit(studioId, { x = x, z = z, r = first.r + turn })
				local dx, dz = spot.x - first.x, spot.z - first.z
				table.insert(tries, { spot = spot, distance = dx * dx + dz * dz })
			end
		end
		table.sort(tries, function(a, b)
			if a.distance ~= b.distance then
				return a.distance < b.distance
			end
			return a.spot.x * 1000 + a.spot.z < b.spot.x * 1000 + b.spot.z
		end)
		local seen = ""
		for _, try in tries do
			local key = try.spot.x .. "," .. try.spot.z
			if key ~= seen and Site.check(studioId, try.spot, others) then
				return try.spot
			end
			seen = key
		end
	end
	return nil
end

-- What a save says about a spot, if it can be one.
function Site.read(studioId: string, raw: any): Spot?
	if typeof(raw) ~= "table" or not Studios.def(studioId) then
		return nil
	end
	local x, z, r = raw.x, raw.z, raw.r
	if typeof(x) ~= "number" or typeof(z) ~= "number" or typeof(r) ~= "number" then
		return nil
	elseif x ~= x or z ~= z or r ~= r or math.abs(x) > 1e4 or math.abs(z) > 1e4 or math.abs(r) > 1e4 then
		return nil
	end
	return Site.fit(studioId, { x = x, z = z, r = r })
end

return Site
