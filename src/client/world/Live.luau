--!strict
-- What the parts of a special band do by themselves (D75): eyes blink, a hat hovers, the windows on a jacket go dark one
-- after the other. The server only writes it on a part, as the attribute "Live" (shared/ui/BandArt); every screen moves
-- it by itself. Several at once are separated by "|", the outer one first. Points are in the model at rest.
--
--   spin x y z  ax ay az  s        round an axis through a point, s degrees a second
--   swing x y z  ax ay az  a s p   to and fro round it, a degrees to each side, once in s seconds, from p on
--   bob x y z  s p                 to and fro, this far
--   hang x y z                     stays upright under this point, whatever the arm does that holds it
--   blink s                        gone for a moment every s seconds
--   glow s d                       up to d (0..1) fainter, in waves of about s seconds
--   window s a p                   lit for the share a of every s seconds, from p (a share) on
--   smoke n RRGGBB                 n puffs a second, grey without a colour
--   spark n RRGGBB                 n small lights a second, that rise from it
--
-- Pure apart from `start`, which makes the smoke and the sparks.
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local BLINK = 0.13 -- seconds the eyes are closed
local TAU = 2 * math.pi

type Move = (t: number) -> CFrame
type Look = (t: number) -> number
type Source = { rate: number, color: Color3? }
export type Live = {
	moves: { Move },
	looks: { Look }, -- how much of it cannot be seen, 0..1
	hang: Vector3?,
	smoke: Source?,
	spark: Source?,
}

local Live = {}

local known: { [string]: Live } = {}

local function numbers(text: string): { number }
	local list = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(list, tonumber(word) or 0)
	end
	return list
end

-- Round an axis through a point, by an angle that depends on the time.
local function around(n: { number }, angle: (t: number) -> number): Move
	local at = CFrame.new(n[1], n[2], n[3])
	local back = at:Inverse()
	local axis = Vector3.new(n[4], n[5], n[6]).Unit
	return function(t)
		return at * CFrame.fromAxisAngle(axis, angle(t)) * back
	end
end

function Live.read(text: string): Live
	if known[text] then
		return known[text]
	end
	local live: Live = { moves = {}, looks = {}, hang = nil, smoke = nil, spark = nil }
	for one in string.gmatch(text, "[^|]+") do
		local kind, rest = string.match(one, "^%s*(%a+)%s*(.-)%s*$")
		local n = numbers(rest or "")
		if kind == "spin" then
			local speed = math.rad(n[7])
			table.insert(
				live.moves,
				around(n, function(t)
					return t * speed % TAU
				end)
			)
		elseif kind == "swing" then
			local far, beat, from = math.rad(n[7]), TAU / n[8], n[9] or 0
			table.insert(
				live.moves,
				around(n, function(t)
					return math.sin(t * beat + from) * far
				end)
			)
		elseif kind == "bob" then
			local way, beat, from = Vector3.new(n[1], n[2], n[3]), TAU / n[4], n[5] or 0
			table.insert(live.moves, function(t)
				return CFrame.new(way * math.sin(t * beat + from))
			end)
		elseif kind == "hang" then
			live.hang = Vector3.new(n[1], n[2], n[3])
		elseif kind == "blink" then
			table.insert(live.looks, function(t)
				return if t % n[1] < BLINK then 1 else 0
			end)
		elseif kind == "glow" then
			local beat = TAU / n[1]
			table.insert(live.looks, function(t) -- two waves that never meet, like a fire
				return n[2] * (0.5 - 0.3 * math.sin(t * beat) - 0.2 * math.sin(t * beat * 2.7))
			end)
		elseif kind == "window" then
			table.insert(live.looks, function(t)
				return if (t / n[1] + n[3]) % 1 < n[2] then 0 else 1
			end)
		elseif kind == "smoke" or kind == "spark" then
			local rate, hex = string.match(rest or "", "^(%S+)%s*(%x*)$")
			local source: Source =
				{ rate = tonumber(rate) or 0, color = if hex and #hex == 6 then Color3.fromHex(hex) else nil }
			if kind == "smoke" then
				live.smoke = source
			else
				live.spark = source
			end
		end
	end
	known[text] = live
	return live
end

-- How far it is from where it stands at rest, at the moment `t`; nil if it does not move.
function Live.move(live: Live, t: number): CFrame?
	local at: CFrame? = nil
	for _, move in live.moves do
		at = if at then at * move(t) else move(t)
	end
	return at
end

-- Where the limb is for a part that does something. `limb`: where it is for the other parts; `upright`: the way the
-- figure looks; `still`: for players who want less movement.
function Live.limb(live: Live, limb: CFrame, upright: CFrame, t: number, still: boolean): CFrame
	local hang = live.hang
	if hang then
		limb = CFrame.new(limb * hang) * upright * CFrame.new(-hang)
	end
	if not still then
		limb *= Live.move(live, t) or CFrame.identity
	end
	return limb
end

-- How much of it cannot be seen, 0..1.
function Live.clear(live: Live, t: number): number
	local most = 0
	for _, look in live.looks do
		most = math.max(most, look(t))
	end
	return most
end

-- The side of it that looks up: a pipe is a cylinder, which lies along X.
local function upper(part: BasePart): Enum.NormalId
	local cf = part.CFrame
	local x, y, z = cf.XVector.Y, cf.YVector.Y, cf.ZVector.Y
	if math.abs(x) > math.max(math.abs(y), math.abs(z)) then
		return if x > 0 then Enum.NormalId.Right else Enum.NormalId.Left
	elseif math.abs(z) > math.abs(y) then
		return if z > 0 then Enum.NormalId.Back else Enum.NormalId.Front
	end
	return if y > 0 then Enum.NormalId.Top else Enum.NormalId.Bottom
end

local function sparks(part: BasePart, source: Source)
	local color = source.color or Color3.new(1, 1, 1)
	local spark = Instance.new("ParticleEmitter")
	spark.Texture = SPARK
	spark.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color)
	spark.LightEmission = 0.5
	spark.LightInfluence = 0
	spark.Rate = source.rate
	spark.Lifetime = NumberRange.new(1.3, 2.3)
	spark.Speed = NumberRange.new(0.9, 1.8)
	spark.SpreadAngle = Vector2.new(24, 24)
	spark.EmissionDirection = upper(part)
	spark.Rotation = NumberRange.new(0, 360)
	spark.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.26),
		NumberSequenceKeypoint.new(1, 0),
	})
	spark.Parent = part
end

-- What has to be made once: the smoke out of a pipe, and sparks.
function Live.start(part: BasePart, live: Live)
	if part:FindFirstChildOfClass("ParticleEmitter") then
		return
	end
	if live.spark then
		sparks(part, live.spark)
	end
	if live.smoke then
		local color = live.smoke.color
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = SMOKE
		smoke.Color = if color
			then ColorSequence.new(color)
			else ColorSequence.new(Color3.fromRGB(104, 98, 106), Color3.fromRGB(184, 178, 182))
		smoke.LightInfluence = 1
		smoke.Rate = live.smoke.rate -- below about 5 Roblox shows next to nothing
		smoke.Lifetime = NumberRange.new(1.4, 2.2)
		smoke.Speed = NumberRange.new(1.2, 1.8)
		smoke.SpreadAngle = Vector2.new(10, 10)
		smoke.Acceleration = Vector3.new(0, 0.6, 0)
		smoke.EmissionDirection = upper(part)
		smoke.Rotation = NumberRange.new(0, 360)
		smoke.RotSpeed = NumberRange.new(-20, 20)
		smoke.Size = NumberSequence.new(0.35, 1.5)
		smoke.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.4),
			NumberSequenceKeypoint.new(1, 1),
		})
		smoke.Parent = part
	end
end

return Live
