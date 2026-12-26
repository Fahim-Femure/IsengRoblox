--!strict
-- What moves by itself in the scene of an Encore case being opened (D67): sparks and splinters, confetti and petals, the
-- people who jump, flames, and the aura of the instrument. Blender only says when, where and how many
-- (art/blender/encore/openings/game.py); the ways they move are those of the films. Time is in frames.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local cases = Shared:WaitForChild("cases")
local Art = require(cases:WaitForChild("Art") :: ModuleScript) :: any
local Cases = require(cases:WaitForChild("Cases") :: ModuleScript) :: any
local Reel = require(cases:WaitForChild("Reel") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("caseScenes") :: ModuleScript) :: any

local CaseAura = require(script.Parent:WaitForChild("CaseAura") :: ModuleScript) :: any

local CaseEvents = {}

local FPS = Reel.FPS
local TAU = 2 * math.pi
local AWAY = CFrame.new(0, 30000, 0)
local ONE = Vector3.one
local NEON = Enum.Material.Neon
local MATERIAL: { [string]: Enum.Material } = {
	n = NEON,
	g = Enum.Material.Glass,
	m = Enum.Material.Metal,
	s = Enum.Material.SmoothPlastic,
}
local FAR, DIGITS = 64, "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
-- Blender's axes to those of Roblox, for what hangs on a node (art/blender/encore/parts.py).
local TURN = CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, Vector3.zAxis, Vector3.yAxis)
local NEAR = 0.008 -- how wide a spark may be, for every stud to the camera
local AURA_AT, AURA_SIZE = Vector3.new(0, 2.8, 0.1), 2.75 / 1.875 -- of the auras in cases/Art (to_parts.py)

export type Stage = {
	folder: Folder,
	home: CFrame,
	last: number,
	paint: (n: number) -> (Enum.Material, Color3, number),
	node: (n: number) -> (CFrame, Vector3),
	lift: { number },
	send: (p: BasePart, cf: CFrame) -> (),
}
export type Event = {
	before: ((t: number) -> ())?,
	update: (t: number, camera: CFrame) -> (),
	remove: () -> (),
}

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function numbers(text: string): { number }
	local list = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(list, tonumber(word) or 0)
	end
	return list
end

local function vector(text: string): Vector3
	local n = numbers(text)
	return Vector3.new(n[1], n[2], n[3])
end

-- "nFF9A3D": the kind of material and the colour.
local function coat(code: string): (Enum.Material, Color3)
	return MATERIAL[string.sub(code, 1, 1)] or MATERIAL.s, Color3.fromHex(string.sub(code, 2, 7))
end

local function newPart(shape: any, material: Enum.Material, color: Color3, stage: Stage): BasePart
	return Art.part({
		kind = shape.kind,
		size = shape.size,
		cf = CFrame.identity,
		color = color,
		material = material,
		clear = 0,
		own = false,
	}, AWAY, 1, stage.folder)
end

-- Sparks, splinters, petals that fly off: "sparks|<frame>|<how many>|<way and spread>|<speed, life, thickness, length,
-- pull, drag>|<floor>|<colours>|<from where>|<shape of whole pieces>|<the camera>". What comes close to the camera gets
-- smaller, so that it never hides the picture.
local function sparks(e: { string }, stage: Stage): Event
	local from, many = tonumber(e[2]) :: number, tonumber(e[3]) :: number
	local way, how = numbers(e[4]), numbers(e[5])
	local axis, spread = Vector3.new(way[1], way[2], way[3]).Unit, math.rad(way[4])
	local floor = tonumber(e[6])
	local codes, places = string.split(e[7], " "), string.split(e[8], ";")
	local shapes = if e[9] ~= "" then Reel.shapes(e[9], 0) else nil
	local eye = if e[10] and e[10] ~= "" then vector(e[10]) else nil
	local pull, drag = Vector3.new(0, how[8], 0), math.max(how[9], 0.05)
	local rest = pull / drag -- how fast it falls in the end
	local rnd = Random.new(from * 7 + many)
	many = math.min(many, config.sparks)
	local side = if math.abs(axis.Y) < 0.9 then axis:Cross(Vector3.yAxis).Unit else Vector3.xAxis
	local up = axis:Cross(side)
	local list, longest = {}, 0
	for i = 1, many do
		local a, b = rnd:NextNumber(0, TAU), spread * math.sqrt(rnd:NextNumber())
		local v = (axis * math.cos(b) + (side * math.cos(a) + up * math.sin(a)) * math.sin(b))
			* rnd:NextNumber(how[1], how[2])
		local life = rnd:NextInteger(how[3], how[4])
		longest = math.max(longest, life + 2)
		table.insert(list, {
			at = vector(places[(i - 1) % #places + 1]),
			v = v,
			life = life,
			start = from + (if many > 6 then rnd:NextInteger(0, 2) else 0),
			thick = rnd:NextNumber(how[5], how[6]),
			angle = Vector3.new(rnd:NextNumber(0, 6), rnd:NextNumber(0, 6), rnd:NextNumber(0, 6)),
			spin = Vector3.new(rnd:NextNumber(-9, 9), rnd:NextNumber(-9, 9), rnd:NextNumber(-9, 9)),
			parts = nil :: { BasePart }?,
			size = -1,
		})
	end
	local shown = false
	-- They are made when they are needed, and gone afterwards.
	local function make(s: any, i: number)
		local material, color = coat(codes[(i - 1) % #codes + 1])
		s.parts = {}
		if shapes then
			for _, shape in shapes do
				table.insert(s.parts, newPart(shape, material, color, stage))
			end
		else
			table.insert(s.parts, newPart({ kind = "B", size = ONE * 0.1 }, material, color, stage))
		end
	end
	local function drop(s: any)
		if s.parts then
			for _, p in s.parts do
				p:Destroy()
			end
			s.parts = nil
		end
	end
	return {
		update = function(t: number, camera: CFrame)
			if t < from or t > from + longest then
				if shown then
					shown = false
					for _, s in list do
						drop(s)
					end
				end
				return
			end
			shown = true
			for i, s in list do
				local k = t - s.start
				if k < 0 or k >= s.life then
					drop(s)
					continue
				end
				if not s.parts then
					make(s, i)
					s.size = -1
				end
				local u, sec = k / s.life, k / FPS
				local slow = math.exp(-drag * sec)
				local v = (s.v - rest) * slow + rest
				local p = s.at + (s.v - rest) * ((1 - slow) / drag) + rest * sec
				if floor and p.Y < floor then
					p = Vector3.new(p.X, floor + (floor - p.Y) * 0.25 * math.exp(-3 * u), p.Z)
				end
				if shapes then
					local size = s.thick * (1 - smooth((u - 0.7) / 0.3))
					if eye then
						size = math.min(size, 0.042 * (p - eye).Magnitude)
					end
					local turn = s.angle + s.spin * sec
					local cf = stage.home * (CFrame.Angles(turn.X, turn.Y, turn.Z) + p)
					local anew = math.abs(size - s.size) > 0.08 * s.thick
					for n, part in s.parts :: { BasePart } do
						local shape = shapes[n]
						if anew then
							part.Size = shape.size * math.max(size, 0.002)
						end
						stage.send(part, cf * (shape.cf.Rotation + shape.cf.Position * size))
					end
					s.size = if anew then size else s.size
				else
					local size = (1 - u) ^ 0.6
					local part = (s.parts :: { BasePart })[1]
					if math.abs(size - s.size) > 0.1 then
						s.size = size
						local wide = s.thick * config.spark * math.max(size, 0.05)
						local far = (stage.home * p - camera.Position).Magnitude
						wide = math.min(wide, NEAR * far) -- a spark stays a spark right in front of the camera
						part.Size = Vector3.new(wide, wide, wide + how[7] * v.Magnitude * 0.3 * size)
					end
					if v.Magnitude > 0.01 then
						stage.send(
							part,
							stage.home
								* CFrame.lookAt(
									p,
									p + v,
									if math.abs(v.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
								)
						)
					end
				end
			end
		end,
		remove = function() end,
	}
end

local VALUE: { [string]: number } = {}
for i = 1, 64 do
	VALUE[string.sub(DIGITS, i, i)] = i - 1
end

-- Things that fall over the whole stage: "rain|<frame>|<sway, fade>|<colours>|<shapes>|<drops>". Once the scene is over
-- they go on, from the top again.
local function rain(e: { string }, stage: Stage): Event
	local from, set = tonumber(e[2]) :: number, numbers(e[3])
	local sway, fade = set[1], set[2]
	local codes, meshes = string.split(e[4], " "), {}
	for _, text in string.split(e[5], "/") do
		table.insert(meshes, Reel.shapes(text, 0))
	end
	local text = e[6]
	local function share(at: number, width: number): number
		local n = 0
		for i = at, at + width - 1 do
			n = n * 64 + VALUE[string.sub(text, i, i)]
		end
		return n / (64 ^ width - 1)
	end
	local drops = {}
	for at = 1, #text, 23 do
		table.insert(drops, {
			shapes = meshes[VALUE[string.sub(text, at, at)] + 1],
			code = codes[VALUE[string.sub(text, at + 1, at + 1)] + 1],
			at = Vector3.new(share(at + 2, 3), share(at + 5, 3), share(at + 8, 3)) * (2 * FAR) - ONE * FAR,
			late = share(at + 11, 2) * 4,
			speed = share(at + 13, 2) * 16 - 8,
			size = share(at + 15, 2) * 2,
			a = share(at + 17, 2) * 16 - 8,
			b = share(at + 19, 2) * 16 - 8,
			c = share(at + 21, 2) * 16 - 8,
			parts = nil :: { BasePart }?,
			grown = -1,
		})
	end
	local low = 0.6 -- studs over the floor of the hall: under the boards of the stage
	return {
		update = function(t: number)
			if t < from then
				return
			end
			local sec = (t - from) / FPS
			for _, d in drops do
				local k = sec - d.late
				if k < 0 then
					continue
				end
				if not d.parts then
					local list = {}
					local material, color = coat(d.code)
					for _, shape in d.shapes do
						table.insert(list, newPart(shape, material, color, stage))
					end
					d.parts = list
				end
				local fallen = d.speed * k
				local room = d.at.Y - low
				if d.speed > 0 and room > 0 then
					fallen %= room
				end
				local size = d.size * (if fade > 0 then math.min(1, (t - from) / fade) else 1)
				-- as in prizes.rain, where x points the other way and z is up
				local p = Vector3.new(
					d.at.X - sway * math.sin(k * 2 + d.a),
					d.at.Y - fallen,
					d.at.Z + 0.6 * sway * math.sin(k * 1.6 + d.b)
				)
				local cf = stage.home * (CFrame.Angles(d.a * k + d.b, d.c * k, d.b * k) + p)
				local anew = math.abs(size - d.grown) > 0.06 * d.size
				for n, part in d.parts :: { BasePart } do
					local shape = d.shapes[n]
					if anew then
						part.Size = shape.size * math.max(size, 0.01)
					end
					stage.send(part, cf * (shape.cf.Rotation + shape.cf.Position * size))
				end
				if anew then
					d.grown = size
				end
			end
		end,
		remove = function() end,
	}
end

-- The people in front of the stage jump to the beat: "cheer|<frame>|<node late high>;..".
local function cheer(e: { string }, stage: Stage): Event
	local from, fans = tonumber(e[2]) :: number, {}
	for _, one in string.split(e[3], ";") do
		local ref, late, high = string.match(one, "^#(%d+) (%S+) (%S+)$")
		table.insert(fans, {
			node = tonumber(ref) :: number,
			late = tonumber(late) :: number,
			high = tonumber(high) :: number,
		})
	end
	return {
		before = function(t: number)
			if t < from then
				return
			end
			for _, fan in fans do
				local jump = math.abs(math.sin(math.pi * (t - from - fan.late) / 15)) ^ 0.8
				stage.lift[fan.node] = fan.high * jump * smooth((t - from) / 6)
			end
		end,
		update = function() end,
		remove = function() end,
	}
end

-- Shapes as CaseAura wants them, with their colours.
local function painted(text: string, turn: CFrame, stage: Stage): { any }
	local list = {}
	for _, shape in Reel.shapes(text, 0) do
		local material, color, clear = stage.paint(shape.paint)
		table.insert(list, {
			kind = shape.kind,
			size = shape.size,
			cf = turn * shape.cf,
			color = color,
			material = material,
			clear = clear,
			own = false,
		})
	end
	return list
end

-- "#12", or "#12 x,y,z <turn> <size>" for something that stands still on a node; "-" for one on none.
local function standing(text: string, stage: Stage): () -> (CFrame, number)
	local words = string.split(text, " ")
	local n = tonumber(string.match(words[1], "^#(%d+)$") or "0") :: number
	local own, by = CFrame.identity, 1
	if words[2] then
		local p = string.split(words[2], ",")
		by = tonumber(string.split(words[4], ",")[1]) or 1
		local at = Vector3.new(tonumber(p[1]) or 0, tonumber(p[2]) or 0, tonumber(p[3]) or 0)
		own = Reel.turned(words[3]) + at
	end
	return function(): (CFrame, number)
		local base, size = stage.home, 1
		if n > 0 then
			local cf, large = stage.node(n)
			base, size = cf, large.X
		end
		return base * (own.Rotation + own.Position * size), size * by
	end
end

-- The aura of the instrument: "aura|<from>|<to>|<born>|<instrument>|<on what>|<kind>:<shapes>/..". Its pieces move as
-- those on the stage in the game do.
local function auraOf(e: { string }, stage: Stage): Event
	local from, to, born = tonumber(e[2]) :: number, tonumber(e[3]) :: number, tonumber(e[4]) :: number
	local itemId, where = e[5], standing(e[6], stage)
	local list = {}
	for _, text in string.split(e[7], "/") do
		local kind, shapes = string.match(text, "^(%w+):(.*)$")
		if kind then
			table.insert(list, { kind = kind, shapes = painted(shapes :: string, CFrame.identity, stage) })
		end
	end
	local lasts = to >= stage.last
	local drawn: any = nil
	return {
		update = function(t: number)
			local on = t >= math.max(from, born) and (t < to or lasts)
			if on and not drawn then
				drawn = CaseAura.draw(list, CaseAura.MOTIONS[itemId] or {}, stage.home, stage.folder, {
					light = Color3.fromHex(Cases.item(itemId).color),
				})
			elseif drawn and not on then
				drawn.remove()
				drawn = nil
			end
			if drawn then
				local cf, large = where()
				local k = large / AURA_SIZE
				drawn.update((t - born) / FPS, cf * TURN * CFrame.new(-AURA_AT * k), k)
			end
		end,
		remove = function()
			if drawn then
				drawn.remove()
				drawn = nil
			end
		end,
	}
end

-- Flames that stand somewhere: "flames|<from>|<to>|<born>|<gone>|<on what>|<shapes of a flame>/..".
local function flames(e: { string }, stage: Stage): Event
	local from, to, born = tonumber(e[2]) :: number, tonumber(e[3]) :: number, tonumber(e[4]) :: number
	local gone, where = tonumber(e[5]), standing(e[6], stage)
	local list = {}
	for _, text in string.split(e[7], "/") do
		local shapes = painted(text, TURN, stage) -- upright in Roblox's axes, as the ways to move want it
		if #shapes > 0 then
			table.insert(list, { kind = "fl", shapes = shapes })
		end
	end
	local lasts = to >= stage.last
	local drawn: any = nil
	return {
		update = function(t: number)
			local on = t >= from and (t < to or lasts)
			if on and not drawn then
				drawn =
					CaseAura.draw(list, CaseAura.MOTIONS.forgefire, stage.home, stage.folder, { grow = 0.35 })
			elseif drawn and not on then
				drawn.remove()
				drawn = nil
			end
			if drawn then
				local cf, large = where()
				local away = if gone then smooth((t - gone) / 7) else 0
				drawn.update((t - born) / FPS, cf * TURN, large, away)
			end
		end,
		remove = function()
			if drawn then
				drawn.remove()
				drawn = nil
			end
		end,
	}
end

local KINDS = { sparks = sparks, rain = rain, cheer = cheer, aura = auraOf, flames = flames }

-- `e`: the words of an event (cases/Reel). Nil for one this version does not know.
function CaseEvents.new(e: { string }, stage: Stage): Event?
	local make = (KINDS :: any)[e[1]]
	return if make then make(e, stage) else nil
end

return CaseEvents
