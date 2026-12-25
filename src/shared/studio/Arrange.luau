--!strict
-- Finds a place in a studio for a whole pile of gear at once (D63, "Place all"): players side by side in the room, amps
-- behind them, mixers and speakers near the front, or in the control room if there is one. With room between them, so
-- that a band can stand behind what it plays and walk there; closer together only when the room fills up. Pure; the
-- rules of the room are those of studio/Layout.
local Layout = require("./Layout")
local Types = require("../types")
local devices = require("../config/devices")

type Placed = Layout.Placed
type Spot = Layout.Spot
type Box = Layout.Box

local Arrange = {}

-- Where things go in a room, as shares of its width and depth; the first of a kind on the first spot.
Arrange.SPOTS = {
	source = {
		{ 0.5, 0.55 },
		{ 0.24, 0.6 },
		{ 0.76, 0.6 },
		{ 0.38, 0.74 },
		{ 0.62, 0.74 },
		{ 0.14, 0.76 },
		{ 0.86, 0.76 },
	},
	processor = { { 0.24, 0.86 }, { 0.76, 0.86 }, { 0.5, 0.9 } },
	mixer = { { 0.24, 0.2 } },
	output = { { 0.8, 0.2 } },
	power = { { 0.5, 0.86 }, { 0.12, 0.45 }, { 0.88, 0.45 } },
	rug = { { 0.5, 0.42 } },
	wall = { { 0, 0.35 }, { 1, 0.35 }, { 0, 0.7 }, { 1, 0.7 }, { 0.25, 1 }, { 0.75, 1 } },
	lamp = { { 0.93, 0.93 }, { 0.07, 0.93 }, { 0.93, 0.5 }, { 0.07, 0.5 } },
} :: { [string]: { { number } } }

local GAPS = { 2.2, 1, 0 } -- studs between two things; the next one when the room has no space like that left
local STEP = 1 -- studs between two spots that are tried

local kindOf: { [string]: string } = {}
for _, def in devices do
	kindOf[def.id] = def.kind
end

-- "source", "mixer", ...: a key of SPOTS.
function Arrange.kindOf(defId: string): string
	return kindOf[defId]
		or (if Layout.isFlat(defId) then "rug" elseif Layout.isWallItem(defId) then "wall" else "lamp")
end

-- Steps away from a spot, the nearest first. Worked out once, for the largest room.
local steps: { { x: number, z: number, away: number } }? = nil
local REACH_X, REACH_Z = 72, 52
local function stepsOut(): { { x: number, z: number, away: number } }
	local known = steps
	if known then
		return known
	end
	local list = {}
	for x = -REACH_X, REACH_X, STEP do
		for z = -REACH_Z, REACH_Z, STEP do
			table.insert(list, { x = x, z = z, away = x * x + z * z })
		end
	end
	table.sort(list, function(a, b)
		if a.away ~= b.away then
			return a.away < b.away
		end
		return if a.z ~= b.z then a.z < b.z else a.x < b.x
	end)
	steps = list
	return list
end

-- Whether a spot is on the side of the partition where things of this kind belong.
local function belongs(studio: Types.StudioDef, kind: string, spot: Spot): boolean
	local control = studio.control
	if not control or kind == "power" or kind == "wall" or kind == "lamp" or kind == "rug" then
		return true
	end
	return (spot.z < control) == (kind == "mixer" or kind == "output")
end

-- The floor something takes, along the walls. For what stands askew a little more than it really takes.
type Patch = { x0: number, x1: number, z0: number, z1: number }

local function patchOf(box: Box): Patch
	local patch = { x0 = math.huge, x1 = -math.huge, z0 = math.huge, z1 = -math.huge }
	for _, corner in Layout.corners(box) do
		patch.x0, patch.x1 = math.min(patch.x0, corner.x), math.max(patch.x1, corner.x)
		patch.z0, patch.z1 = math.min(patch.z0, corner.z), math.max(patch.z1, corner.z)
	end
	return patch
end

-- For things that lie flat or hang on a wall: they only keep clear of their own kind.
local function findFlat(
	studio: Types.StudioDef,
	defId: string,
	x0: number,
	z0: number,
	others: { Placed }
): Spot?
	local w, d = studio.size[1], studio.size[2]
	for _, by in stepsOut() do
		local x, z = x0 + by.x, z0 + by.z
		if x >= 0 and z >= 0 and x <= w and z <= d then
			local spot = Layout.fit(studio, defId, { x = x, z = z, r = 0 })
			if Layout.check(studio, defId, spot, others) then
				return spot
			end
		end
	end
	return nil
end

-- For things on the floor. `standing`: what is taken; `from`: the first of GAPS to try. Returns the gap that was left.
local function findFloor(
	studio: Types.StudioDef,
	defId: string,
	kind: string,
	x0: number,
	z0: number,
	others: { Placed },
	standing: { Patch },
	from: number
): (Spot?, number)
	local w, d = studio.size[1], studio.size[2]
	local low = Layout.fit(studio, defId, { x = 0, z = 0, r = 0 })
	local high = Layout.fit(studio, defId, { x = w, z = d, r = 0 })
	local own = patchOf(Layout.box(defId, { x = 0, z = 0, r = 0 }))
	for index = from, #GAPS do
		local gap = GAPS[index]
		for _, by in stepsOut() do
			local x, z = x0 + by.x, z0 + by.z
			if x < 0 or z < 0 or x > w or z > d then
				continue
			end
			x, z =
				math.clamp(x, low.x, math.max(low.x, high.x)), math.clamp(z, low.z, math.max(low.z, high.z))
			local left, right, front, back =
				x + own.x0 - gap, x + own.x1 + gap, z + own.z0 - gap, z + own.z1 + gap
			local free = true
			for _, other in standing do
				if left < other.x1 and right > other.x0 and front < other.z1 and back > other.z0 then
					free = false
					break
				end
			end
			if not free then
				continue
			end
			local spot = Layout.fit(studio, defId, { x = x, z = z, r = 0 })
			if (gap == 0 or belongs(studio, kind, spot)) and Layout.check(studio, defId, spot, others) then
				return spot, index
			end
		end
	end
	return nil, #GAPS
end

-- A spot for each of these things among the `others` that stand there, by its place in the list; none for what does not
-- fit. The large ones choose first.
function Arrange.spots(studio: Types.StudioDef, defIds: { string }, others: { Placed }): { [number]: Spot }
	local room = table.clone(others)
	local standing: { Patch } = {}
	for _, box in Layout.obstacles(others, studio) do
		table.insert(standing, patchOf(box))
	end
	local used: { [string]: number } = {}
	for _, other in others do
		local kind = Arrange.kindOf(other.defId)
		used[kind] = (used[kind] or 0) + 1
	end
	local order: { { index: number, size: number } } = {}
	for index, defId in defIds do
		local half, front, back = Layout.footprint(defId)
		table.insert(order, { index = index, size = half * (front + back) })
	end
	table.sort(order, function(a, b)
		return if a.size ~= b.size then a.size > b.size else a.index < b.index
	end)
	local spots: { [number]: Spot } = {}
	local full: { [string]: boolean } = {} -- there was no room for one of these, so there is none for the next
	local gaps: { [string]: number } = {} -- nor is there more room round the next one than round the last
	for _, entry in order do
		local defId = defIds[entry.index]
		if full[defId] then
			continue
		end
		local kind = Arrange.kindOf(defId)
		local wishes = Arrange.SPOTS[kind]
		local n = used[kind] or 0
		local wish = wishes[n % #wishes + 1]
		local x, z = wish[1] * studio.size[1], wish[2] * studio.size[2]
		local onFloor = kind ~= "rug" and kind ~= "wall"
		local spot: Spot?
		if onFloor then
			spot, gaps[defId] = findFloor(studio, defId, kind, x, z, room, standing, gaps[defId] or 1)
		else
			spot = findFlat(studio, defId, x, z, room)
		end
		if not spot then
			full[defId] = true
			continue
		end
		used[kind] = n + 1
		spots[entry.index] = spot
		table.insert(room, { defId = defId, spot = spot })
		if onFloor then
			table.insert(standing, patchOf(Layout.box(defId, spot)))
		end
	end
	return spots
end

return Arrange
