--!strict
-- The auras on the Encore Stages (D56). No two are alike: fire, lightning, falling snow, a fan of light, boulders,
-- planets, a ribbon of melody, a serpent, petals, feathers, waves of sound, a black sun. Their shapes come from
-- shared/cases/Art; here is how each kind of piece moves. Only on this screen, only near the camera. The server marks
-- a plinth ("EncoreSpot") with the attribute `Encore`.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("cases"):WaitForChild("Art") :: ModuleScript) :: any
local Cases = require(Shared:WaitForChild("cases"):WaitForChild("Cases") :: ModuleScript) :: any

local NEAR = 130 -- studs from the camera; further away nothing is drawn
local LOOK_SECONDS = 0.5
local GROW = 0.8 -- seconds until a new aura is there
local TAU = 2 * math.pi
local LOW, HIGH = 0.1, 6.4 -- studs over the plinth between which things rise and fall

-- A piece of an aura: its middle, its number among its kind (0 to 1), and the middle of all pieces of its kind.
type Piece = {
	kind: string,
	at: Vector3,
	bottom: number,
	turn: number,
	index: number,
	hub: Vector3,
	axis: Vector3,
}
-- Where a piece is at `t` seconds, from where it was made, and how much of it is gone (0 to 1).
type Motion = (p: Piece, t: number) -> (CFrame, number?)

-- `at`: where it stands from now on, if it moves; `scale`: how large; `gone`: how much of all of it is gone (0 to 1).
export type Drawn = {
	update: (t: number, at: CFrame?, scale: number?, gone: number?) -> (),
	remove: () -> (),
	pieces: number,
}
-- `still`: nothing moves (reduced motion). `light`: the colour of a lamp in the middle. `grow`: seconds until all is there.
export type Look = { still: boolean?, light: Color3?, grow: number? }

local CaseAura = {}

local sin, cos = math.sin, math.cos
local IDENTITY = CFrame.identity

-- Motions --------------------------------------------------------------------------

-- Turns a piece around a point.
local function around(at: Vector3, turn: CFrame): CFrame
	return CFrame.new(at) * turn * CFrame.new(-at)
end

-- Around the middle of the plinth.
local function orbit(speed: number, bob: number?): Motion
	return function(p, t)
		local up = if bob then bob * sin(t * 1.7 + p.turn * TAU) else 0
		return CFrame.new(0, up, 0) * CFrame.Angles(0, t * speed, 0)
	end
end

-- Like a wheel that looks at the street; with `swing` it only goes to and fro.
local function wheel(speed: number, swing: number?): Motion
	return function(p, t)
		return around(p.hub, CFrame.Angles(0, 0, if swing then swing * sin(t * speed) else t * speed))
	end
end

-- Up (or down, below 0) and again from the start, with a little drift. Fades at both ends.
local function rise(speed: number, drift: number, spin: number, around_: number?): Motion
	return function(p, t)
		local span = HIGH - LOW
		local share = ((p.at.Y - LOW) / span + t * speed / span + p.turn * 7) % 1
		local y = LOW + share * span
		local side = drift * sin(t * 1.3 + p.turn * 40)
		local move = CFrame.new(side, y - p.at.Y, drift * cos(t * 0.9 + p.turn * 23))
		local turn = CFrame.Angles(0, if around_ then t * around_ else 0, 0)
		local own = around(p.at, CFrame.Angles(t * spin, t * spin * 0.7 + p.turn * 9, t * spin * 0.4))
		local gone = math.max(0, 1 - math.min(share, 1 - share) * 8)
		return turn * move * own, gone
	end
end

-- On the spot, a little up and down, turning slowly.
local function float(bob: number, spin: number, circle: number): Motion
	return function(p, t)
		local move = CFrame.new(0, bob * sin(t * 1.4 + p.turn * TAU), 0)
		return CFrame.Angles(0, t * circle, 0)
			* move
			* around(p.at, CFrame.Angles(t * spin * 0.6, t * spin, 0))
	end
end

-- Comes and goes, everyone at their own time.
local function twinkle(speed: number): Motion
	return function(p, t)
		return IDENTITY, 0.5 - 0.5 * sin(t * speed + p.turn * 50)
	end
end

-- Glows and gets weaker, one after the other from the first to the last.
local function pulse(speed: number, least: number): Motion
	return function(p, t)
		return IDENTITY, least * (0.5 - 0.5 * sin(t * speed - p.turn * TAU))
	end
end

-- There for a blink, gone, there again.
local function strike(): Motion
	return function(p, t)
		local beat = math.floor(t * 9)
		local lot = (sin(beat * 12.9898 + p.index * 78.233) * 43758.5453) % 1
		return CFrame.new(0.06 * sin(t * 41 + p.index), 0, 0), if lot > 0.42 then 0 else 0.92
	end
end

local function flicker(p: Piece, t: number): (CFrame, number?)
	local foot = Vector3.new(p.at.X, p.bottom, p.at.Z)
	local a, b = t * 5.1 + p.index * 1.7, t * 7.7 + p.index * 2.9
	local lean = CFrame.Angles(0.07 * sin(b), 0, 0.12 * sin(a))
	return around(foot, lean) * CFrame.new(0, 0.16 * sin(a * 1.3) - 0.1, 0), 0.12 + 0.12 * sin(b)
end

-- Bars of a voice, a wave runs through them.
local function voice(p: Piece, t: number): (CFrame, number?)
	local a = math.atan2(p.at.X, p.at.Z)
	return CFrame.new(0, 0.34 * sin(a * 3 + t * 4) * sin(a + t * 1.1), 0)
end

-- From outside into the middle.
local function pulled(p: Piece, t: number): (CFrame, number?)
	local out = p.at - p.hub
	local share = (p.turn * 5 + t * 0.35) % 1
	local move = -out * share * 0.55
	return CFrame.new(move) * around(p.at, CFrame.Angles(0, 0, t * 1.4 + p.turn * 9)), share * share
end

-- A planet on its ring.
local function planet(p: Piece, t: number): (CFrame, number?)
	return around(p.hub, CFrame.fromAxisAngle(p.axis, t * (0.75 - 0.17 * p.index)))
end

local function sway(p: Piece, t: number): (CFrame, number?)
	local foot = Vector3.new(0, p.bottom, 0)
	return around(foot, CFrame.Angles(0, 0.12 * sin(t * 0.8), 0))
end

local STILL: Motion = function()
	return IDENTITY
end

-- By instrument, then by the kind of piece (art/blender/encore/auras.py).
local MOTIONS: { [string]: { [string]: Motion } } = {
	forgefire = { fl = flicker, em = rise(1.7, 0.3, 2.2) },
	stormsplit = { bolt = strike(), br = strike(), sp = twinkle(6) },
	frostkeys = { sp = pulse(1.3, 0.35), flake = rise(-0.42, 0.25, 0), dot = rise(-0.7, 0.3, 0) },
	prismatica = { beam = wheel(0.5, 0.09), t = float(0.2, 0.9, 0.22) },
	stonequake = { shock = pulse(2.6, 0.8), bo = float(0.22, 0.35, 0.12), ln = rise(1.1, 0, 0) },
	ringfall = { orb = STILL, o = planet, s = twinkle(2.4) },
	goldenhour = {
		sun = STILL,
		band = pulse(1.1, 0.4),
		rib = orbit(0.55),
		note = rise(0.6, 0.35, 0),
		d = rise(0.8, 0.3, 0),
	},
	jadeserpent = { spirit = orbit(0.4), sp = orbit(0.4), hd = orbit(0.4), sc = float(0.3, 1.1, -0.2) },
	thornrose = { petal = rise(0.62, 0.2, 1.3, 0.6), vn = STILL, th = STILL },
	halcyon = { halo = STILL, ray = wheel(0.12), feather = rise(-0.5, 0.5, 0.8), s = twinkle(2.2) },
	sirencall = { bar = voice, arc = pulse(4, 0.9), rp = pulse(2.2, 0.85), bub = rise(0.9, 0.3, 0) },
	eclipse = { moon = STILL, rim = STILL, co = wheel(0.1), sh = pulled },
}
CaseAura.MOTIONS = MOTIONS -- for the specs
-- Things that sway with whoever plays, if nothing else is said about them.
local OTHERS: Motion = sway

-- One aura --------------------------------------------------------------------------

-- `at`: the top of the plinth, looking the way the player looks. With `still` nothing moves (reduced motion).
function CaseAura.new(at: CFrame, itemId: string, parent: Instance, still: boolean?): Drawn
	return CaseAura.draw(
		Art.aura(itemId),
		MOTIONS[itemId] or {},
		at,
		parent,
		{ still = still, light = Color3.fromHex(Cases.item(itemId).color) }
	)
end

-- Any pieces with ways to move. Also draws the auras and the flames while a case is being opened (CaseEvents).
function CaseAura.draw(
	list: { any },
	motions: { [string]: Motion },
	at: CFrame,
	parent: Instance,
	look: Look
): Drawn
	local still, grow = look.still, look.grow or GROW
	local folder = Instance.new("Folder")
	folder.Name = "CaseAura"
	local count: { [string]: number }, sums: { [string]: Vector3 } = {}, {}
	local pieces: { Piece } = {}
	for _, raw in list do
		local sum, bottom = Vector3.zero, math.huge
		for _, s in raw.shapes do
			sum += s.cf.Position
			bottom = math.min(bottom, s.cf.Position.Y - s.size.Y / 2)
		end
		local middle = sum / #raw.shapes
		local axis = Vector3.yAxis
		if #raw.shapes >= 6 then -- of a ring: straight up from its plane
			local a, b = raw.shapes[1].cf.Position - middle, raw.shapes[3].cf.Position - middle
			local up = a:Cross(b)
			axis = if up.Magnitude > 0.01 then up.Unit else axis
		end
		count[raw.kind] = (count[raw.kind] or 0) + 1
		sums[raw.kind] = (sums[raw.kind] or Vector3.zero) + middle
		table.insert(pieces, {
			kind = raw.kind,
			at = middle,
			bottom = bottom,
			turn = 0,
			index = count[raw.kind],
			hub = Vector3.zero,
			axis = axis,
		})
	end
	local rings: { Piece } = {}
	for _, p in pieces do
		p.turn = p.index / count[p.kind]
		p.hub = sums[p.kind] / count[p.kind]
		if p.kind == "orb" then
			table.insert(rings, p)
		end
	end
	for _, p in pieces do
		if p.kind == "o" and rings[p.index] then -- its planets go round where the ring is
			p.hub, p.axis = rings[p.index].at, rings[p.index].axis
		end
	end

	local parts: { BasePart }, rest: { CFrame }, clear: { number }, owner: { number } = {}, {}, {}, {}
	local goals: { CFrame }, sizes: { Vector3 } = {}, {}
	-- What never moves is only looked at again when all of it is carried somewhere else.
	local fixed: { { part: BasePart, cf: CFrame, size: Vector3, clear: number } } = {}
	for i, raw in list do
		local moves = motions[raw.kind] ~= STILL
		for _, s in raw.shapes do
			local part = Art.part(s, at, 1, folder)
			if moves then
				table.insert(parts, part)
				table.insert(rest, s.cf)
				table.insert(goals, part.CFrame)
				table.insert(clear, s.clear)
				table.insert(owner, i)
				table.insert(sizes, s.size)
			else
				table.insert(fixed, { part = part, cf = s.cf, size = s.size, clear = s.clear })
			end
		end
	end
	local heart = Instance.new("Part")
	heart.Name = "Light"
	heart.Size = Vector3.one * 0.2
	heart.CFrame = at * CFrame.new(0, 3, -1.6)
	heart.Transparency = 1
	heart.Anchored = true
	heart.CanCollide = false
	heart.CanQuery = false
	heart.CanTouch = false
	heart.Parent = folder
	local lamp = Instance.new("PointLight")
	lamp.Color = look.light or Color3.new()
	lamp.Enabled = look.light ~= nil
	lamp.Range = 13
	lamp.Shadows = false
	lamp.Parent = heart
	folder.Parent = parent

	local began: number? = nil
	local shown: { number } = {}
	local scale, away, fixedAway = 1, 0, -1
	local function update(t: number, newAt: CFrame?, newScale: number?, newAway: number?)
		began = began or t
		local new = math.max(0, 1 - (t - (began :: number)) / grow)
		away = newAway or 0
		local grown = newScale ~= nil and math.abs(newScale - scale) > 0.004 * scale
		if newScale and grown then
			scale = newScale
			for i, part in parts do
				part.Size = sizes[i] * scale
			end
		end
		if newAt and (grown or newAt ~= at) then
			at = newAt
			heart.CFrame = at * CFrame.new(0, 3 * scale, -1.6 * scale)
			for _, f in fixed do
				f.part.Size = f.size * scale
				f.part.CFrame = at * (f.cf.Rotation + f.cf.Position * scale)
			end
		end
		local gone_ = math.max(new, away)
		if #fixed > 0 and math.abs(gone_ - fixedAway) > 0.04 then
			fixedAway = gone_
			for _, f in fixed do
				f.part.Transparency = 1 - (1 - f.clear) * (1 - gone_)
			end
		end
		local places: { CFrame }, gone: { number } = {}, {}
		for i, p in pieces do
			local move = motions[p.kind] or OTHERS
			if move ~= STILL then
				local cf, less = move(p, if still then p.turn * 3 else t)
				places[i], gone[i] = cf, math.clamp(math.max(less or 0, new, away), 0, 1)
			end
		end
		for i, part in parts do
			local cf = places[owner[i]] * rest[i]
			goals[i] = at * (if scale == 1 then cf else cf.Rotation + cf.Position * scale)
			local now = math.floor((1 - (1 - clear[i]) * (1 - gone[owner[i]])) * 20 + 0.5) / 20
			if shown[i] ~= now then
				shown[i] = now
				part.Transparency = now
			end
		end
		Workspace:BulkMoveTo(parts, goals, Enum.BulkMoveMode.FireCFrameChanged)
		lamp.Brightness = (1 - new) * (1 - away) * (1.3 + (if still then 0 else 0.35 * sin(t * 2.3)))
	end
	return {
		update = update,
		remove = function()
			folder:Destroy()
		end,
		pieces = #parts,
	}
end

-- On all plots ------------------------------------------------------------------------

function CaseAura.start()
	local spots: { [BasePart]: string } = {}
	local drawn: { [BasePart]: Drawn } = {}
	local function look(inst: Instance)
		local itemId = inst:GetAttribute("Encore")
		if
			inst.Name == "EncoreSpot"
			and inst:IsA("BasePart")
			and typeof(itemId) == "string"
			and Cases.item(itemId)
		then
			spots[inst] = itemId
		end
	end
	local plots = Workspace:WaitForChild("Plots")
	plots.DescendantAdded:Connect(look)
	for _, inst in plots:GetDescendants() do
		look(inst)
	end
	local lastLook, still = 0, false
	RunService.PreRender:Connect(function()
		local now, camera = os.clock(), Workspace.CurrentCamera
		if now - lastLook > LOOK_SECONDS and camera then
			lastLook = now
			still = GuiService.ReducedMotionEnabled
			for spot, itemId in spots do
				local here = spot:IsDescendantOf(Workspace)
				local near = here and (spot.CFrame.Position - camera.CFrame.Position).Magnitude < NEAR
				if not near and drawn[spot] then
					drawn[spot].remove()
					drawn[spot] = nil
				elseif near and not drawn[spot] then
					local top = spot.CFrame * CFrame.new(0, spot.Size.Y / 2, 0)
					drawn[spot] = CaseAura.new(top, itemId, Workspace, still)
				end
				if not here then
					spots[spot] = nil
				end
			end
		end
		for _, aura in drawn do
			aura.update(now)
		end
	end)
end

return CaseAura
