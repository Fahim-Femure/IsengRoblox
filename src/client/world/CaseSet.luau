--!strict
-- The set on which an Encore case is opened (D67): builds everything a scene has (cases/Reel) from plain parts, lamps and
-- glows, and puts it where it is at a moment. Only on this screen, far above the town. Knows nothing about the camera,
-- the keys or the player: that is client/world/CaseScene.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local cases = Shared:WaitForChild("cases")
local Art = require(cases:WaitForChild("Art") :: ModuleScript) :: any
local Reel = require(cases:WaitForChild("Reel") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("caseScenes") :: ModuleScript) :: any

local CaseEvents = require(script.Parent:WaitForChild("CaseEvents") :: ModuleScript) :: any

local CaseSet = {}

local AWAY = CFrame.new(0, 30000, 0) -- where a part waits that is not there now
local ONE = Vector3.one
local MATERIAL: { [string]: Enum.Material } = {
	n = Enum.Material.Neon,
	g = Enum.Material.Glass,
	m = Enum.Material.Metal,
	s = Enum.Material.SmoothPlastic,
}
local GLOW = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- a soft ball of light
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local RING = 400 -- pixels of the sheet a ring is drawn on
local ROUND = 0.72 -- of that sheet, inside the lines
local LINES = { { 8, 0 }, { 18, 0.6 }, { 34, 0.8 }, { 58, 0.91 } } -- of a ring: how thick, and how clear
local THIN = 0.05 -- studs of cloth
local RAY = 1.8 -- the picture of a glow is dark at its sides, so a ray is wider than its light

-- What stands on a node: parts in the space of that node.
type Piece = {
	node: number,
	times: { number },
	parts: { BasePart },
	rest: { CFrame },
	size: { Vector3 },
	shown: boolean,
	grown: Vector3,
}
export type GlowNow = {
	kind: string,
	power: number,
	color: Color3,
	from: Vector3,
	to: Vector3,
	a: number,
	b: number,
}
export type Set = {
	update: (t: number, eye: CFrame) -> (),
	remove: () -> (),
	folder: Folder,
	origin: Vector3,
	parts: number, -- how many there are
	glows: { GlowNow }, -- as they are now, for tools/openings and the specs
	lamps: { { part: BasePart, light: Light, power: number } },
}

local function hidden(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

-- Something that carries lights or sheets and cannot be seen itself.
local function anchor(name: string, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = ONE * 0.1
	p.Transparency = 1
	hidden(p)
	p.Parent = parent
	return p
end

-- How large a part is that turns with a node of which each axis has its own size.
local function stretched(size: Vector3, rest: CFrame, by: Vector3): Vector3
	if by.X == by.Y and by.Y == by.Z then
		return size * by.X
	end
	return Vector3.new(
		size.X * (rest.RightVector * by).Magnitude,
		size.Y * (rest.UpVector * by).Magnitude,
		size.Z * (rest.LookVector * by).Magnitude
	)
end

-- Glows --------------------------------------------------------------------------------

type GlowPart = { set: (now: GlowNow, on: boolean, eye: CFrame) -> () }

-- A picture that always looks at the camera, or a ray between two points. It only adds light, but for smoke.
local function sheet(kind: string, hub: BasePart): GlowPart
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = hub, hub
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera = true
	beam.Segments = 1
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Texture = if kind == "smoke" then SMOKE else GLOW
	beam.LightEmission = if kind == "smoke" then 0.15 else 1
	beam.LightInfluence = if kind == "smoke" then 0.5 else 0
	beam.Enabled = false
	beam.Parent = hub
	if kind == "cone" then -- brightest at the lamp: half of the picture, from its middle to its edge
		beam.TextureLength = 0.5
	end
	local shownClear, shownColor, shownPower = -1, Color3.new(), -1
	local function set(now: GlowNow, on: boolean, eye: CFrame)
		if beam.Enabled ~= on then
			beam.Enabled = on
		end
		if not on then
			return
		end
		local power = now.power
			* (if kind == "smoke" then config.smoke elseif kind == "cone" then config.ray else config.glow)
		if kind == "cone" then
			a.Position, b.Position = now.to - hub.CFrame.Position, now.from - hub.CFrame.Position
			beam.Width0, beam.Width1 = 2 * now.b * RAY, 2 * now.a * RAY
		else
			local wide = if kind == "smoke" then 1.25 else 1.5
			local up = eye.UpVector * now.b * wide
			a.Position, b.Position = now.from - up - hub.CFrame.Position, now.from + up - hub.CFrame.Position
			beam.Width0, beam.Width1 = 2 * now.a * wide, 2 * now.a * wide
		end
		local clear = math.floor((1 - math.clamp(power, 0, 1)) * 100 + 0.5) / 100
		if clear ~= shownClear then
			shownClear = clear
			beam.Transparency = NumberSequence.new(clear)
		end
		if now.color ~= shownColor then
			shownColor = now.color
			beam.Color = ColorSequence.new(now.color)
		end
		local more = math.clamp(power, 1, 4)
		if math.abs(more - shownPower) > 0.05 then
			shownPower = more
			beam.Brightness = more
		end
	end
	return { set = set }
end

-- A ring of light that lies flat, on the floor or upright. There are many in a scene, but few at once: the sheets they
-- are drawn on are used again (`spare`).
type Plate = { part: BasePart, gui: SurfaceGui, lines: { UIStroke } }
local function newPlate(folder: Instance): Plate
	local part = anchor("Ring", folder)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(RING, RING)
	gui.LightInfluence = 0
	local function circle(): Frame
		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.BorderSizePixel = 0
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = UDim2.fromOffset(RING * ROUND, RING * ROUND)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = frame
		frame.Parent = gui
		return frame
	end
	local strokes = {}
	for _, line in LINES do
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = line[1]
		stroke.Parent = circle()
		table.insert(strokes, stroke)
	end
	gui.Parent = part
	return { part = part, gui = gui, lines = strokes }
end

local function ring(folder: Instance, spare: { Plate }): GlowPart
	local plate: Plate? = nil
	local function set(now: GlowNow, on: boolean, eye: CFrame)
		if not on then
			if plate then
				plate.gui.Enabled = false
				table.insert(spare, plate)
				plate = nil
			end
			return
		end
		local p = plate
		if not p then
			p = table.remove(spare) or newPlate(folder)
			plate = p
			p.gui.Enabled = true
		end
		local n = now.to
		if n:Dot(eye.Position - now.from) < 0 then
			n = -n -- only its upper side is drawn on
		end
		local side = if math.abs(n.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
		p.part.CFrame = CFrame.fromMatrix(now.from, n:Cross(side).Unit, n)
		local wide = 2 * now.a * 0.88 / ROUND -- in the film the line is at 0.88 of a ring
		p.part.Size = Vector3.new(wide, 0.02, wide)
		local power = now.power * config.ring
		local there = math.clamp(power, 0, 1)
		for i, stroke in p.lines do
			stroke.Color = now.color
			stroke.Transparency = 1 - there * (1 - LINES[i][2])
		end
		p.gui.Brightness = math.clamp(power, 1, 4)
	end
	return { set = set }
end

-- The set ------------------------------------------------------------------------------

-- `breathe`: called now and then while this builds, for a caller who does not want it all in one frame.
function CaseSet.new(scene: any, origin: Vector3, parent: Instance, breathe: (() -> ())?): Set
	local folder = Instance.new("Folder")
	folder.Name = "CaseSet"
	local home = CFrame.new(origin)
	local made = 0
	local function rest()
		if breathe then
			breathe()
		end
	end

	-- Colours: by number, and which parts have them.
	local coated: { { BasePart } } = {}
	local kinds: { string }, colors: { Color3 }, coats: { number } = {}, {}, {}
	for i, paint in scene.paints do
		coated[i] = {}
		kinds[i], colors[i], coats[i] = paint.kinds[1] or "s", paint.colors[1] or Color3.new(0.5, 0.5, 0.5), 1
	end
	local function newPart(shape: any, paint: number): BasePart
		local p = Art.part({
			kind = shape.kind,
			size = shape.size,
			cf = CFrame.identity,
			color = colors[paint],
			material = MATERIAL[kinds[paint]] or MATERIAL.s,
			clear = scene.paints[paint].clear,
			own = false,
		}, AWAY, 1, folder)
		table.insert(coated[paint], p)
		made += 1
		if made % 80 == 0 then
			rest()
		end
		return p
	end

	local pieces: { Piece } = {}
	for _, group in scene.groups do
		if #group.times == 0 then
			continue -- a part of the case that is only seen with its other instrument
		end
		local piece: Piece = {
			node = group.node,
			times = group.times,
			parts = {},
			rest = {},
			size = {},
			shown = false,
			grown = ONE,
		}
		for _, shape in group.shapes do
			table.insert(piece.parts, newPart(shape, shape.paint))
			table.insert(piece.rest, shape.cf)
			table.insert(piece.size, shape.size)
		end
		table.insert(pieces, piece)
	end

	-- What grows: a row of parts along a line.
	local vines = {}
	for _, vine in scene.vines do
		local long, total, parts, last = {}, 0, {}, #vine.points - 1
		for i = 1, last do
			local d = (vine.points[i + 1] - vine.points[i]).Magnitude
			table.insert(long, d)
			total += d
			table.insert(
				parts,
				newPart({ kind = if vine.flat then "B" else "C", size = ONE * 0.1 }, vine.paint)
			)
		end
		table.insert(vines, {
			vine = vine,
			long = long,
			total = total,
			parts = parts,
			key = 1,
			shown = false,
			from = -1,
			to = -1,
		})
	end

	-- Cloth: two triangles between four corners, each of two wedges, and a hem around it.
	local cloths = {}
	for _, cloth in scene.cloths do
		local tiles, hem = {}, {}
		for _ = 1, 4 * cloth.across * cloth.down do
			table.insert(tiles, newPart({ kind = "W", size = ONE * 0.1 }, cloth.paint))
		end
		for _ = 1, 2 * (cloth.across + cloth.down) do
			table.insert(hem, newPart({ kind = "C", size = ONE * 0.1 }, cloth.hem))
		end
		table.insert(
			cloths,
			{ cloth = cloth, tiles = tiles, hem = hem, corners = {}, frame = -1, shown = false }
		)
	end

	-- Lamps.
	local lamps = {}
	for _, lamp in scene.lamps do
		local stand = anchor("Lamp", folder)
		local light: any = Instance.new(if lamp.kind == "P" then "PointLight" else "SpotLight")
		if lamp.kind ~= "P" then
			light.Face = Enum.NormalId.Front
			light.Angle = lamp.angle
		end
		light.Range = lamp.range
		light.Shadows = lamp.shadow
		light.Brightness = 0
		light.Enabled = false
		light.Parent = stand
		table.insert(lamps, { part = stand, light = light, lamp = lamp, move = 1, shine = 1, power = 0 })
	end

	-- Glows.
	local hub = anchor("Glows", folder)
	hub.CFrame = home
	local glowParts, glowKeys, glowsNow: { GlowNow } = {}, {}, {}
	local spare: { Plate } = {}
	for i, glow in scene.glows do
		glowParts[i] = if glow.kind == "ring" then ring(folder, spare) else sheet(glow.kind, hub)
		glowKeys[i] = 1
		glowsNow[i] = {
			kind = glow.kind,
			power = 0,
			color = Color3.new(),
			from = origin,
			to = origin,
			a = 0,
			b = 0,
		}
	end

	-- Black all around: nobody looks at the sky from here.
	for _, wall in config.walls do
		local p = Instance.new("Part")
		p.Name = "Wall"
		p.Size = wall.size
		p.CFrame = home * CFrame.new(wall.at)
		p.Color = Color3.fromHex(config.dark)
		p.Material = Enum.Material.Neon -- takes no light
		hidden(p)
		p.Parent = folder
	end

	-- Where every node is now, and how large.
	local count = #scene.nodes
	local world: { CFrame }, large: { Vector3 }, keys: { number }, moved: { boolean } =
		table.create(count), table.create(count), table.create(count, 1), table.create(count, false)
	local lift: { number } = {} -- somebody jumps: studs, by node
	local started = false
	for i = 1, count do
		world[i], large[i] = home, ONE
	end
	world[0], large[0], moved[0] = home, ONE, false

	local moving: { BasePart }, goals: { CFrame } = {}, {}
	local function send(p: BasePart, cf: CFrame)
		table.insert(moving, p)
		table.insert(goals, cf)
	end

	local function placeNodes(t: number)
		for i, node in scene.nodes do
			local times, up = node.times, node.up
			if times[1] then
				local k = Reel.key(times, t, keys[i])
				local own = not started or k ~= keys[i] or (times[k + 1] ~= nil and times[k] <= t)
				keys[i] = k
				if own or moved[up] or lift[i] then
					local cf, size = Reel.at(node, k, t)
					if up > 0 and large[up] ~= ONE then
						local by = large[up]
						world[i] = world[up] * (cf.Rotation + cf.Position * by)
						large[i] = by * size
					else
						world[i], large[i] = world[up] * cf, size
					end
					if lift[i] then
						world[i] += Vector3.yAxis * lift[i]
					end
					moved[i] = true
				else
					moved[i] = false
				end
			end
		end
	end

	local function placePieces(t: number)
		for _, piece in pieces do
			local there = Reel.isThere(piece.times, t)
			if there and (moved[piece.node] or not piece.shown) then
				local at, by = world[piece.node], large[piece.node]
				local same = by == ONE
				if (by - piece.grown).Magnitude > 0.004 * by.Magnitude then
					piece.grown = by
					for i, p in piece.parts do
						p.Size = stretched(piece.size[i], piece.rest[i], by)
					end
				end
				for i, p in piece.parts do
					local cf = piece.rest[i]
					send(p, at * (if same then cf else cf.Rotation + cf.Position * by))
				end
			elseif piece.shown and not there then
				for _, p in piece.parts do
					send(p, AWAY)
				end
			end
			piece.shown = there
		end
	end

	local function placeVines(t: number)
		for _, v in vines do
			local vine = v.vine
			local there = Reel.isThere(vine.times, t)
			if there then
				v.key = Reel.key(vine.grown.times, t, v.key)
				local from, to = Reel.grown(vine, v.key, t)
				if from ~= v.from or to ~= v.to or not v.shown or moved[vine.node] then
					v.from, v.to = from, to
					local at, by, share = world[vine.node], large[vine.node].X, 0
					for i, p in v.parts do
						local a, b = share, share + v.long[i] / v.total
						share = b
						local lo, hi = math.max(a, from), math.min(b, to)
						if hi - lo < 1e-4 then
							send(p, AWAY)
							continue
						end
						local p0, p1 = vine.points[i], vine.points[i + 1]
						local q0, q1 = p0:Lerp(p1, (lo - a) / (b - a)), p0:Lerp(p1, (hi - a) / (b - a))
						local wide = (vine.wide[i] + vine.wide[i + 1]) / 2
						if vine.taper then
							local along = math.clamp(((lo + hi) / 2 - from) / math.max(to - from, 1e-4), 0, 1)
							wide *= 1 - (1 - along) ^ 1.9
						end
						local d = (q1 - q0) * by
						local size = Vector3.new(
							d.Magnitude + wide * by * (if vine.flat then 0.3 else 0.7),
							2 * wide * by,
							if vine.flat then 0.04 else 2 * wide * by
						)
						if (p.Size - size).Magnitude > 0.02 then
							p.Size = size
						end
						local x = d.Unit
						local high = if math.abs(x.Y) > 0.97 then Vector3.zAxis else Vector3.yAxis
						local z = x:Cross(high).Unit
						send(p, at * CFrame.fromMatrix((q0 + q1) / 2 * by, x, z:Cross(x)))
					end
				end
			elseif v.shown then
				for _, p in v.parts do
					send(p, AWAY)
				end
			end
			v.shown = there
		end
	end

	-- A bar from one point to another.
	local function bar(p: BasePart, at: CFrame, a: Vector3, b: Vector3, thick: number)
		local d = b - a
		if d.Magnitude < 0.01 then
			send(p, AWAY)
			return
		end
		p.Size = Vector3.new(d.Magnitude + thick / 2, thick, thick)
		local x = d.Unit
		local y = (if math.abs(x.Y) > 0.97 then Vector3.xAxis else Vector3.yAxis):Cross(x).Unit
		send(p, at * CFrame.fromMatrix((a + b) / 2, x, y))
	end

	-- A triangle out of two wedges, which meet at the foot of the height over its longest side.
	local function triangle(p: BasePart, q: BasePart, at: CFrame, a: Vector3, b: Vector3, c: Vector3)
		local ab, ac, bc = (b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude
		if ab > ac and ab > bc then
			a, c = c, a
		elseif ac > bc then
			a, b = b, a
		end
		local long = c - b
		local normal = (c - a):Cross(b - a)
		if normal.Magnitude < 1e-5 then
			send(p, AWAY)
			send(q, AWAY)
			return
		end
		local x, z = normal.Unit, long.Unit
		local y = z:Cross(x)
		local high = math.abs((b - a):Dot(y))
		p.Size = Vector3.new(THIN, high, math.abs((b - a):Dot(z)))
		q.Size = Vector3.new(THIN, high, math.abs((c - a):Dot(z)))
		send(p, at * CFrame.fromMatrix((a + b) / 2, x, y, z))
		send(q, at * CFrame.fromMatrix((a + c) / 2, -x, y, -z))
	end

	local function placeCloths(t: number)
		for _, c in cloths do
			local cloth = c.cloth
			local there = Reel.isThere(cloth.times, t)
			local frame = math.floor(t)
			if there and (frame ~= c.frame or not c.shown) then -- as often as the film has pictures
				c.frame = frame
				Reel.corners(cloth, frame, c.corners)
				local q, w, at = c.corners, cloth.across + 1, world[cloth.node]
				local tile = 1
				for j = 0, cloth.down - 1 do
					for i = 0, cloth.across - 1 do
						local k = j * w + i + 1
						local a, b, d, e = q[k], q[k + 1], q[k + w], q[k + w + 1]
						triangle(c.tiles[tile], c.tiles[tile + 1], at, a, b, e)
						triangle(c.tiles[tile + 2], c.tiles[tile + 3], at, a, e, d)
						tile += 4
					end
				end
				local n, below = 0, cloth.down * w
				for i = 1, cloth.across do
					bar(c.hem[n + 1], at, q[i], q[i + 1], 0.1)
					bar(c.hem[n + 2], at, q[below + i], q[below + i + 1], 0.1)
					n += 2
				end
				for j = 0, cloth.down - 1 do
					bar(c.hem[n + 1], at, q[j * w + 1], q[(j + 1) * w + 1], 0.1)
					bar(c.hem[n + 2], at, q[(j + 1) * w], q[(j + 2) * w], 0.1)
					n += 2
				end
			elseif c.shown and not there then
				for _, list in { c.tiles, c.hem } do
					for _, p in list do
						send(p, AWAY)
					end
				end
			end
			c.shown = there
		end
	end

	local function paint(t: number)
		for i, p in scene.paints do
			if p.times[1] and (p.times[2] or not started) then
				local k = Reel.key(p.times, t, coats[i])
				if started and k == coats[i] and not p.times[k + 1] then
					continue -- its last colour is on already
				end
				coats[i] = k
				local kind, color = Reel.paint(p, k, t)
				if kind ~= kinds[i] then
					kinds[i] = kind
					for _, one in coated[i] do
						one.Material = MATERIAL[kind] or MATERIAL.s
					end
				end
				local was = colors[i]
				if
					math.abs(was.R - color.R) + math.abs(was.G - color.G) + math.abs(was.B - color.B) > 0.012
				then
					colors[i] = color
					for _, one in coated[i] do
						one.Color = color
					end
				end
			end
		end
	end

	local function shineLamps(t: number)
		for _, l in lamps do
			local lamp = l.lamp
			l.shine = Reel.key(lamp.shine.times, t, l.shine)
			local power, color = Reel.shine(lamp.shine, l.shine, t)
			power *= config.lamp
			local on = power > 0.01
			if l.light.Enabled ~= on then
				l.light.Enabled = on
			end
			l.power = if on then power else 0
			if on then
				if math.abs(l.light.Brightness - power) > 0.01 * power then
					l.light.Brightness = power
				end
				if l.light.Color ~= color then
					l.light.Color = color
				end
				if lamp.node.times[1] then
					l.move = Reel.key(lamp.node.times, t, l.move)
					send(l.part, home * (Reel.at(lamp.node, l.move, t)))
				end
			end
		end
	end

	local function shineGlows(t: number, eye: CFrame)
		for i, glow in scene.glows do
			local now = glowsNow[i]
			local on = Reel.isThere(glow.times, t)
			if on then
				glowKeys[i] = Reel.key(glow.shine.times, t, glowKeys[i])
				now.power, now.color = Reel.shine(glow.shine, glowKeys[i], t)
				on = now.power > 0.004
			end
			if on then
				local at, by = world[glow.node], large[glow.node]
				now.from = at * (glow.from * by)
				if glow.kind == "cone" then
					now.to = at * (glow.to * by)
					now.a, now.b = glow.a * by.X, glow.b * by.X
				else
					now.to = (at.Rotation * glow.to).Unit
					now.a, now.b = glow.a * by.X, glow.b * by.Z
				end
			else
				now.power = 0
			end
			glowParts[i].set(now, on, eye)
		end
	end

	-- What the game moves by itself: sparks, confetti, the people, flames and auras.
	local events = {}
	for _, e in scene.events do
		local event = CaseEvents.new(e, {
			folder = folder,
			home = home,
			last = scene.last,
			paint = function(n: number): (Enum.Material, Color3, number)
				local p = scene.paints[scene.own + n]
				return MATERIAL[p.kinds[1] or "s"] or MATERIAL.s, p.colors[1] or Color3.new(1, 1, 1), p.clear
			end,
			node = function(n: number): (CFrame, Vector3)
				return world[n], large[n]
			end,
			lift = lift,
			send = send,
		})
		if event then
			table.insert(events, event)
		end
		rest()
	end
	folder.Parent = parent

	-- `t`: in frames; it may go on after the last one. `eye`: the camera.
	local function update(t: number, eye: CFrame)
		local moment = Reel.moment(scene, t)
		table.clear(moving)
		table.clear(goals)
		for _, event in events do
			if event.before then
				event.before(t)
			end
		end
		placeNodes(moment)
		placePieces(moment)
		placeVines(moment)
		placeCloths(moment)
		paint(moment)
		shineLamps(moment)
		shineGlows(moment, eye)
		for _, event in events do
			event.update(t, eye)
		end
		if #moving > 0 then
			Workspace:BulkMoveTo(moving, goals, Enum.BulkMoveMode.FireCFrameChanged)
		end
		started = true
	end

	return {
		update = update,
		remove = function()
			for _, event in events do
				event.remove()
			end
			folder:Destroy()
		end,
		folder = folder,
		origin = origin,
		parts = made,
		glows = glowsNow,
		lamps = lamps,
	} :: any
end

return CaseSet
