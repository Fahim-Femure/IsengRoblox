--!strict
-- The trees of the town (D58): shakers, level meters and mixer knobs on a trunk, out of a few plain parts.
-- Decoration: no collisions, no taps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local town = require(Shared:WaitForChild("config"):WaitForChild("town") :: ModuleScript) :: any

local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any

local C: { [string]: Color3 } = {}
for name, value in town.colors do
	C[name] = Color3.fromHex(value)
end
local LEVELS = { C.fern, C.fern, C.teal, C.mustard, C.tomato }
local SHRUBS = { C.fern, C.moss, C.sage }

local Trees = {}

local function trunk(at: CFrame, height: number, scale: number, parent: Instance)
	Kit.at(at, parent, "Trunk").drum(0, 0, 0, 0.46 * scale, height, C.walnut)
end

local function turned(at: Vector3, random: Random): CFrame
	return CFrame.new(at) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
end

-- A ball with a band round it; about 11 studs high at scale 1, like the others.
function Trees.shaker(at: Vector3, scale: number, random: Random, parent: Instance)
	local base = turned(at, random)
	local k = Kit.at(base, parent, "Leaves")
	local height = random:NextNumber(3.7, 5) * scale
	trunk(base, height, scale, parent)
	k.drum(0, height - 0.1, 0, 0.82 * scale, 0.9 * scale, C.amber)
	local r = 3.1 * scale
	local middle = height + 0.6 * scale + r
	k.ball(0, middle, 0, r, if random:NextNumber() < 0.6 then C.fern else C.teal)
	local band = k.drum(0, middle - 0.4 * scale, 0, r * 1.02, 0.8 * scale, C.cream)
	band.CastShadow = false
end

-- Five discs on a stick, from green to red like a level meter.
function Trees.level(at: Vector3, scale: number, random: Random, parent: Instance)
	local base = turned(at, random)
	local k = Kit.at(base, parent, "Leaves")
	local foot = random:NextNumber(1.1, 1.9)
	trunk(base, (foot + 8.2) * scale, scale * 0.9, parent)
	for i, color in LEVELS do
		local r = 3.95 - i * 0.6
		local disc = k.drum(0, (foot + (i - 1) * 1.85) * scale, 0, r * scale, 1.45 * scale, color)
		disc.CastShadow = i < 4
	end
end

-- The knob of a mixer, with the line that shows where it is set.
function Trees.knob(at: Vector3, scale: number, random: Random, parent: Instance)
	local base = turned(at, random)
	local k = Kit.at(base, parent, "Leaves")
	local height = random:NextNumber(4, 5.2) * scale
	trunk(base, height + 0.3, scale, parent)
	local color = ({ C.teal, C.fern, C.mustard })[random:NextInteger(1, 3)]
	-- Five squares turned against each other have twenty ridges.
	for i = 0, 4 do
		local ridge = k.box(0, height, 0, 5.2 * scale, 3.4 * scale, 5.2 * scale, color, nil, 0, i * 18)
		ridge.CastShadow = i < 2
	end
	k.drum(0, height + 3.4 * scale, 0, 2.5 * scale, 0.75 * scale, color)
	k.box(0, height + 4.15 * scale, -1.3 * scale, 0.5 * scale, 0.1, 1.7 * scale, C.cream)
end

function Trees.any(at: Vector3, scale: number, random: Random, parent: Instance)
	local kind = random:NextInteger(1, 3)
	if kind == 1 then
		Trees.shaker(at, scale, random, parent)
	elseif kind == 2 then
		Trees.level(at, scale, random, parent)
	else
		Trees.knob(at, scale, random, parent)
	end
end

function Trees.bush(at: Vector3, scale: number, random: Random, parent: Instance)
	local k = Kit.at(CFrame.new(at), parent, "Bush")
	local color = SHRUBS[random:NextInteger(1, #SHRUBS)]
	for i = 1, 2 do
		local r = random:NextNumber(1.1, 1.6) * scale
		k.ball((1.5 - i) * 1.6 * scale, r * 0.4, random:NextNumber(-0.4, 0.4), r, color).CastShadow = false
	end
end

return Trees
