--!strict
-- Reads the scenes of the Encore cases being opened (cases/scenes, D67) and says where everything is at a moment. They
-- were made in Blender: every movement, camera, lamp and colour in here is a keyframe of the film
-- (art/blender/encore/openings). Pure numbers; client/world/CaseScene puts them on the screen.
--
-- Three files make one scene: the stage, the case with everything up to the moment the lock decides, and the ending. A
-- "node" is a thing that moves and carries parts, colours of its own or other nodes. "S3" is node 3 of the stage, "C" the
-- case, "P" the ending. Time is in frames, 30 a second.
--
-- Numbers of keys are written in 64 digits. A key of a node: its frame (2 digits), then what changes: where it is
-- (3 x 3), how it is turned (7: which part of the quaternion is the largest, and the other three), how large it is.
local Reel = {}

Reel.FPS = 30

local DIGITS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local FAR = 64 -- studs, as in to_luau.py
local ROOT2 = math.sqrt(2)

local VALUE: { number } = table.create(256, 0)
for i = 1, 64 do
	VALUE[string.byte(DIGITS, i)] = i - 1
end

export type Node = { up: number, times: { number }, places: { CFrame }, sizes: { Vector3 } }
export type Shape = { kind: string, size: Vector3, cf: CFrame, paint: number }
export type Group = { node: number, times: { number }, shapes: { Shape } }
export type Paint = { clear: number, times: { number }, kinds: { string }, colors: { Color3 } }
export type Shine = { times: { number }, colors: { Color3 }, powers: { number } }
export type Glow = {
	node: number,
	times: { number },
	kind: string,
	a: number,
	b: number,
	from: Vector3,
	to: Vector3,
	shine: Shine,
}
export type Lamp = { kind: string, angle: number, range: number, shadow: boolean, node: Node, shine: Shine }
export type Vine = {
	node: number,
	times: { number },
	paint: number,
	flat: boolean,
	taper: boolean,
	points: { Vector3 },
	wide: { number },
	grown: Shine, -- its powers are two for each key: from, to
}
export type Cloth = {
	node: number,
	times: { number },
	paint: number,
	hem: number,
	across: number,
	down: number,
	frames: { number }, -- of a cloth that flies
	shapes: { { Vector3 } }, -- its corners at those frames; or how it lies, and then the ways in which it bulges
	amounts: { Shine },
}
export type Scene = {
	nodes: { Node },
	groups: { Group },
	paints: { Paint },
	glows: { Glow },
	lamps: { Lamp },
	vines: { Vine },
	cloths: { Cloth },
	events: { { string } },
	cuts: { number },
	cameras: { CFrame },
	views: { number }, -- degrees from top to bottom, on a screen of 16 to 9
	focus: { number }, -- studs, 0 for none
	flash: { number },
	marks: { [string]: number },
	hits: { { number } },
	last: number,
	own: number, -- colours before the first one of the ending: its events count from there
}

-- Reading --------------------------------------------------------------------------

local function int(s: string, at: number, width: number): number
	local n = 0
	for i = at, at + width - 1 do
		n = n * 64 + VALUE[string.byte(s, i)]
	end
	return n
end

local function share(s: string, at: number, width: number): number
	return int(s, at, width) / (64 ^ width - 1)
end

local function place(s: string, at: number): Vector3
	return Vector3.new(share(s, at, 3), share(s, at + 3, 3), share(s, at + 6, 3)) * (2 * FAR)
		- Vector3.one * FAR
end

-- A rotation, at a place.
local function turned(p: Vector3, s: string, at: number): CFrame
	local largest = VALUE[string.byte(s, at)]
	local q, k, sum = { 0, 0, 0, 0 }, at + 1, 0
	for i = 0, 3 do
		if i ~= largest then
			local v = (2 * share(s, k, 2) - 1) / ROOT2
			q[i + 1] = v
			sum += v * v
			k += 2
		end
	end
	q[largest + 1] = math.sqrt(math.max(0, 1 - sum))
	return CFrame.new(p.X, p.Y, p.Z, q[1], q[2], q[3], q[4])
end

-- How something is turned, as the files write it.
function Reel.turned(text: string): CFrame
	return turned(Vector3.zero, text, 1)
end

local function vector(text: string): Vector3
	local n = string.split(text, ",")
	local x = tonumber(n[1]) or 0
	return if n[2] then Vector3.new(x, tonumber(n[2]) or 0, tonumber(n[3]) or 0) else Vector3.one * x
end

local function lines(text: string?): { string }
	return if text and text ~= "" then string.split(text, "\n") else {}
end

-- Where it is, how it is turned and how large, and the keys if any of that changes; added to what the node has.
local function track(node: Node, words: { string }, first: number)
	local where, turn, size, body = words[first], words[first + 1], words[first + 2], words[first + 3]
	local grows = string.sub(size, 1, 1) == "*"
	local most = vector(if grows then string.sub(size, 2) else size)
	local even = not string.find(size, ",", 1, true)
	local still = if where == "*" then Vector3.zero else vector(where)
	if not body then
		table.insert(node.times, 0)
		table.insert(node.places, turned(still, turn, 1))
		table.insert(node.sizes, most)
		return
	end
	local held = if turn == "*" then nil else turned(Vector3.zero, turn, 1)
	local i, stop = 1, #body
	while i <= stop do
		table.insert(node.times, int(body, i, 2))
		i += 2
		local p = still
		if where == "*" then
			p = place(body, i)
			i += 9
		end
		if held then
			table.insert(node.places, CFrame.new(p) * held)
		else
			table.insert(node.places, turned(p, body, i))
			i += 7
		end
		if not grows then
			table.insert(node.sizes, most)
		elseif even then
			table.insert(node.sizes, most * share(body, i, 2))
			i += 2
		else
			table.insert(
				node.sizes,
				most * Vector3.new(share(body, i, 2), share(body, i + 2, 2), share(body, i + 4, 2))
			)
			i += 6
		end
	end
end

local function newNode(up: number): Node
	return { up = up, times = {}, places = {}, sizes = {} }
end

-- "<colour or *> <most> <keys>"
local function shine(words: { string }, first: number, into: Shine)
	local color, most, keys = words[first], tonumber(words[first + 1]) or 0, words[first + 2] or ""
	local i, stop, same = 1, #keys, if color == "*" then nil else Color3.fromHex(color)
	while i <= stop do
		table.insert(into.times, int(keys, i, 2))
		i += 2
		if same then
			table.insert(into.colors, same)
		else
			table.insert(into.colors, Color3.fromHex(string.sub(keys, i, i + 5)))
			i += 6
		end
		table.insert(into.powers, most * share(keys, i, 2))
		i += 2
	end
end

-- "12:40,55:60": from frame 12 up to 40, and again. "-": all of the stretch.
local function when(text: string, from: number, to: number, into: { number })
	if text == "-" then
		table.insert(into, from)
		table.insert(into, to)
	elseif text ~= "" then
		for _, one in string.split(text, ",") do
			local pair = string.split(one, ":")
			table.insert(into, tonumber(pair[1]) or 0)
			table.insert(into, tonumber(pair[2]) or 0)
		end
	end
end

-- "B3 1.2 .4 1 0 2 0 0 0 0": the shape, its colour, its size, where it is and three quarters of a quaternion; as in
-- cases/Art. With `;` between them. The last quarter is there too where it is small: worked out from three rounded
-- numbers it would be off by two degrees, which is much for a floor.
function Reel.shapes(text: string, base: number): { Shape }
	local list = {}
	for one in string.gmatch(text, "[^;]+") do
		local n = string.split(string.sub(one, 2), " ")
		local x, y, z = tonumber(n[8]) or 0, tonumber(n[9]) or 0, tonumber(n[10]) or 0
		local w = tonumber(n[11]) or math.sqrt(math.max(0, 1 - x * x - y * y - z * z))
		local long = math.sqrt(x * x + y * y + z * z + w * w)
		table.insert(list, {
			kind = string.sub(one, 1, 1),
			size = Vector3.new(tonumber(n[2]) or 0, tonumber(n[3]) or 0, tonumber(n[4]) or 0),
			cf = CFrame.new(
				tonumber(n[5]) or 0,
				tonumber(n[6]) or 0,
				tonumber(n[7]) or 0,
				x / long,
				y / long,
				z / long,
				w / long
			),
			paint = base + (tonumber(n[1]) or 1),
		})
	end
	return list
end

local function newShine(): Shine
	return { times = {}, colors = {}, powers = {} }
end

-- The keys of a cloth: "bulge <how it lies> [<a way it bulges> <how much>]..", or "fly <frame and corners> ..".
local function cloth(words: { string }, c: Cloth)
	local corners = (c.across + 1) * (c.down + 1)
	local function read(s: string, at: number): { Vector3 }
		local list = table.create(corners)
		for k = 0, corners - 1 do
			list[k + 1] = place(s, at + 9 * k)
		end
		return list
	end
	if words[7] == "fly" then
		for i = 8, #words do
			table.insert(c.frames, int(words[i], 1, 2))
			table.insert(c.shapes, read(words[i], 3))
		end
		return
	end
	table.insert(c.shapes, read(words[8], 1))
	for i = 9, #words, 2 do
		local s, list = words[i], table.create(corners)
		for k = 0, corners - 1 do
			local at = 1 + 6 * k
			list[k + 1] = Vector3.new(share(s, at, 2), share(s, at + 2, 2), share(s, at + 4, 2)) * 2
				- Vector3.one
		end
		table.insert(c.shapes, list)
		local keys, amount = words[i + 1], newShine()
		for at = 1, #keys, 4 do
			table.insert(amount.times, int(keys, at, 2))
			table.insert(amount.powers, 6 * share(keys, at + 2, 2) - 3)
		end
		table.insert(c.amounts, amount)
	end
end

-- One scene out of its three files. `breathe` is called now and then, for a caller who does not want to do all of it in
-- one frame.
function Reel.read(stage: any, case: any, ending: any, breathe: (() -> ())?): Scene
	local scene: Scene = {
		nodes = {},
		groups = {},
		paints = {},
		glows = {},
		lamps = {},
		vines = {},
		cloths = {},
		events = {},
		cuts = {},
		cameras = {},
		views = {},
		focus = {},
		flash = {},
		marks = ending.marks,
		hits = {},
		last = ending.to - 1,
		own = 0,
	}
	local files = { { "S", stage }, { "C", case }, { "P", ending } }
	-- By letter: how many there are before the first one of this file.
	local nodes: { [string]: number }, paints: { [string]: number } = {}, {}
	local glows: { [string]: number }, lamps: { [string]: number } = {}, {}
	local times: { [string]: { { number } } } = { S = {}, C = {}, P = {} }

	local function number(base: { [string]: number }, ref: string): number
		return base[string.sub(ref, 1, 1)] + (tonumber(string.sub(ref, 2)) or 0)
	end
	local function nodeOf(ref: string): number
		return if ref == "-" then 0 else number(nodes, ref)
	end
	local function rest()
		if breathe then
			breathe()
		end
	end

	-- When things are there, by their number.
	for _, letter in { "S", "C", "P" } do
		for _, play in { case, ending } do
			local text = play["times" .. letter]
			if text then
				for i, one in string.split(text, " ") do
					times[letter][i] = times[letter][i] or {}
					when(one, play.from, play.to, times[letter][i])
				end
			end
		end
	end
	for _, entry in files do
		local letter, file = entry[1] :: string, entry[2] :: any
		nodes[letter], paints[letter] = #scene.nodes, #scene.paints
		glows[letter], lamps[letter] = #scene.glows, #scene.lamps
		for _, up in lines(file.nodes) do
			table.insert(scene.nodes, newNode(nodeOf(up)))
		end
		for _, clear in string.split(file.clear, " ") do
			table.insert(
				scene.paints,
				{ clear = (tonumber(clear) or 0) / 100, times = {}, kinds = {}, colors = {} }
			)
		end
		local known: { { Shape } } = {}
		for i, line in lines(file.parts) do
			local node, class, text = string.match(line, "^(%S+) (%d+) (.*)$")
			local again = string.match(text :: string, "^=(%d+)$")
			known[i] = if again
				then known[tonumber(again) :: number]
				else Reel.shapes(text :: string, paints[letter])
			table.insert(scene.groups, {
				node = nodeOf(node :: string),
				times = times[letter][tonumber(class) :: number] or {},
				shapes = known[i],
			})
			if i % 40 == 0 then
				rest()
			end
		end
		for _, line in lines(file.glows) do
			local w = string.split(line, " ")
			local function at(i: number): Vector3
				return Vector3.new(tonumber(w[i]) or 0, tonumber(w[i + 1]) or 0, tonumber(w[i + 2]) or 0)
			end
			table.insert(scene.glows, {
				node = nodeOf(w[1]),
				times = times[letter][tonumber(w[2]) :: number] or {},
				kind = w[3],
				a = tonumber(w[4]) or 0,
				b = tonumber(w[5]) or 0,
				from = at(6),
				to = at(9),
				shine = newShine(),
			})
		end
		for _, line in lines(file.lamps) do
			local w = string.split(line, " ")
			table.insert(scene.lamps, {
				kind = w[1],
				angle = tonumber(w[2]) or 0,
				range = tonumber(w[3]) or 0,
				shadow = w[4] == "1",
				node = newNode(0),
				shine = newShine(),
			})
		end
		for _, line in lines(file.vines) do
			local w = string.split(line, " ")
			local points, wide, grown = {}, {}, newShine()
			for at = 1, #w[5], 6 do
				table.insert(grown.times, int(w[5], at, 2))
				table.insert(grown.powers, share(w[5], at + 2, 2))
				table.insert(grown.powers, share(w[5], at + 4, 2))
			end
			local head = #w[1] + #w[2] + #w[3] + #w[4] + #w[5] + 6
			for one in string.gmatch(string.sub(line, head), "[^;]+") do
				local n = string.split(one, " ")
				table.insert(
					points,
					Vector3.new(tonumber(n[1]) or 0, tonumber(n[2]) or 0, tonumber(n[3]) or 0)
				)
				table.insert(wide, tonumber(n[4]) or 0)
			end
			table.insert(scene.vines, {
				node = nodeOf(w[1]),
				times = times[letter][tonumber(w[2]) :: number] or {},
				paint = paints[letter] + (tonumber(w[3]) or 1),
				flat = string.sub(w[4], 1, 1) == "1",
				taper = string.sub(w[4], 2, 2) == "1",
				points = points,
				wide = wide,
				grown = grown,
			})
		end
		for _, line in lines(file.cloths) do
			local w = string.split(line, " ")
			local c: Cloth = {
				node = nodeOf(w[1]),
				times = times[letter][tonumber(w[2]) :: number] or {},
				paint = paints[letter] + (tonumber(w[3]) or 1),
				hem = paints[letter] + (tonumber(w[4]) or 1),
				across = tonumber(w[5]) or 1,
				down = tonumber(w[6]) or 1,
				frames = {},
				shapes = {},
				amounts = {},
			}
			cloth(w, c)
			table.insert(scene.cloths, c)
			rest()
		end
		rest()
	end

	scene.own = paints.P

	-- What the stretch before said is true up to the last frame before this one: without a key there, things would be on
	-- their way to where they are next all the time, and one could see what is coming.
	local function hold(keys: { number }, from: number, ...: { any })
		local n = #keys
		if n > 0 and keys[n] < from - 1 then
			keys[n + 1] = from - 1
			for _, values in { ... } do
				values[n + 1] = values[n]
			end
		end
	end

	-- How it all moves: as the stage stands, then the two stretches of the film one after the other.
	for _, play in { stage, case, ending } do
		local from = play.from or 0
		for i, line in lines(play.moves) do
			local w = string.split(line, " ")
			local node = scene.nodes[number(nodes, w[1])]
			hold(node.times, from, node.places, node.sizes)
			track(node, w, 2)
			if #w == 4 then -- it is there from now on, not from the beginning
				node.times[#node.times] = from
			end
			if i % 60 == 0 then
				rest()
			end
		end
		for _, line in lines(play.colours) do
			local w = string.split(line, " ")
			local paint, keys = scene.paints[number(paints, w[1])], w[2]
			hold(paint.times, from, paint.kinds, paint.colors)
			for at = 1, #keys, 9 do
				table.insert(paint.times, if play == stage then 0 else int(keys, at, 2))
				table.insert(paint.kinds, string.sub(keys, at + 2, at + 2))
				table.insert(paint.colors, Color3.fromHex(string.sub(keys, at + 3, at + 8)))
			end
		end
		for _, line in lines(play.shines) do
			local w = string.split(line, " ")
			local into = scene.glows[number(glows, w[1])].shine
			hold(into.times, from, into.colors, into.powers)
			shine(w, 2, into)
		end
		for _, line in lines(play.beams) do
			local head, move = string.match(line, "^(.-)|(.*)$")
			local w = string.split(head :: string, " ")
			local lamp = scene.lamps[number(lamps, w[1])]
			hold(lamp.shine.times, from, lamp.shine.colors, lamp.shine.powers)
			shine(w, 2, lamp.shine)
			local words = string.split(move :: string, " ")
			hold(lamp.node.times, from, lamp.node.places, lamp.node.sizes)
			track(lamp.node, words, 1)
			if #words == 3 then
				lamp.node.times[#lamp.node.times] = from
			end
		end
		rest()
	end

	for _, play in { case, ending } do
		for _, line in lines(play.events) do
			table.insert(scene.events, string.split(line, "|"))
		end
		for _, frame in string.split(play.cuts, " ") do
			table.insert(scene.cuts, tonumber(frame) or 0)
		end
		for at = 1, #play.camera, 20 do
			table.insert(scene.cameras, turned(place(play.camera, at), play.camera, at + 9))
			table.insert(scene.views, 120 * share(play.camera, at + 16, 2))
			table.insert(scene.focus, 64 * share(play.camera, at + 18, 2))
		end
		for frame = play.from, play.to - 1 do
			local at = 1 + 2 * (frame - play.from)
			table.insert(scene.flash, if play.flash == "" then 0 else 4 * share(play.flash, at, 2))
		end
	end
	for one in string.gmatch(ending.hits or "", "%S+") do
		local pair = string.split(one, ":")
		table.insert(scene.hits, { tonumber(pair[1]) or 0, tonumber(pair[2]) or 0 })
	end
	-- Names of nodes in the events become their numbers.
	for _, e in scene.events do
		for i, word in e do
			if string.match(word, "^[SCP]%d+$") or string.match(word, "^[SCP]%d+ %S+ %S+ %S+$") then
				local ref, more = string.match(word, "^(%S+)(.*)$")
				e[i] = "#" .. number(nodes, ref :: string) .. more :: string
			elseif e[1] == "cheer" and i == 3 then
				e[i] = string.gsub(word, "[SCP]%d+", function(ref)
					return "#" .. number(nodes, ref)
				end)
			end
		end
	end
	return scene
end

-- At a moment -----------------------------------------------------------------------

-- The frame everything is drawn at. Right before the camera jumps nothing is mixed with the frame after that: things
-- jump there too.
function Reel.moment(scene: Scene, t: number): number
	local frame = math.floor(math.min(t, scene.last))
	return if t >= scene.last or table.find(scene.cuts, frame + 1) then frame else t
end

-- Whether something with these times is there.
function Reel.isThere(times: { number }, t: number): boolean
	local frame = math.floor(t)
	for i = 1, #times, 2 do
		if frame >= times[i] and frame < times[i + 1] then
			return true
		end
	end
	return false
end

-- The last key that is not after `t`, looking on from `from`. 1 if all are.
function Reel.key(times: { number }, t: number, from: number): number
	local k = if times[from] and times[from] <= t then from else 1
	while times[k + 1] and times[k + 1] <= t do
		k += 1
	end
	return k
end

-- How far it is from key `k` to the next.
local function between(times: { number }, k: number, t: number): number
	local after = times[k + 1]
	return if after then math.clamp((t - times[k]) / (after - times[k]), 0, 1) else 0
end

-- Where a node is against what it hangs on, and how large. `k`: its last key.
function Reel.at(node: Node, k: number, t: number): (CFrame, Vector3)
	local u = between(node.times, k, t)
	if u <= 0 then
		return node.places[k], node.sizes[k]
	end
	return node.places[k]:Lerp(node.places[k + 1], u), node.sizes[k]:Lerp(node.sizes[k + 1], u)
end

-- A colour, and of what kind of material. Between two kinds nothing is mixed.
function Reel.paint(paint: Paint, k: number, t: number): (string, Color3)
	local kind, color = paint.kinds[k], paint.colors[k]
	local u = between(paint.times, k, t)
	if u > 0 and paint.kinds[k + 1] == kind then
		color = color:Lerp(paint.colors[k + 1], u)
	end
	return kind, color
end

-- How strongly something shines, and in which colour. Nothing before its first key.
function Reel.shine(s: Shine, k: number, t: number): (number, Color3)
	if not s.times[1] or t < s.times[1] then
		return 0, Color3.new()
	end
	local u, power, color = between(s.times, k, t), s.powers[k], s.colors[k]
	if u > 0 then
		return power + (s.powers[k + 1] - power) * u, color:Lerp(s.colors[k + 1], u)
	end
	return power, color
end

-- From where to where a vine has grown, 0 to 1.
function Reel.grown(vine: Vine, k: number, t: number): (number, number)
	local p, u = vine.grown.powers, between(vine.grown.times, k, t)
	local from, to = p[2 * k - 1], p[2 * k]
	if u > 0 then
		return from + (p[2 * k + 1] - from) * u, to + (p[2 * k + 2] - to) * u
	end
	return from, to
end

-- The corners of a cloth, row by row, put into `into`.
function Reel.corners(c: Cloth, t: number, into: { Vector3 })
	if #c.frames > 0 then
		local k = Reel.key(c.frames, t, 1)
		local u, a, b = between(c.frames, k, t), c.shapes[k], c.shapes[k + 1]
		for i, p in a do
			into[i] = if u > 0 then p:Lerp(b[i], u) else p
		end
		return
	end
	local rest = c.shapes[1]
	for i, p in rest do
		into[i] = p
	end
	for way, amount in c.amounts do
		local k = Reel.key(amount.times, t, 1)
		local u, much = between(amount.times, k, t), amount.powers[k] or 0
		if u > 0 then
			much += (amount.powers[k + 1] - much) * u
		end
		if math.abs(much) > 0.01 then
			for i, p in c.shapes[way + 1] do
				into[i] += p * much
			end
		end
	end
end

-- The camera: where it is, how much it sees from top to bottom, and the distance that is sharp (0: all). `shape`: how
-- much wider than high the screen is. On one that is narrower than the film it sees more above and below, so that
-- nothing at the sides is lost.
function Reel.camera(scene: Scene, t: number, shape: number): (CFrame, number, number)
	local moment = Reel.moment(scene, t)
	local i = math.floor(moment) + 1
	local u, cf, view, focus = moment % 1, scene.cameras[i], scene.views[i], scene.focus[i]
	if u > 0 then
		cf = cf:Lerp(scene.cameras[i + 1], u)
		view += (scene.views[i + 1] - view) * u
		focus += (scene.focus[i + 1] - focus) * u
	end
	local film = 16 / 9
	if shape < film then
		view = math.deg(2 * math.atan(math.tan(math.rad(view) / 2) * film / shape))
	end
	return cf, view, focus
end

return Reel
