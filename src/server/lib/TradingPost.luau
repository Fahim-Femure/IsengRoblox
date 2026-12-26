--!strict
-- The Trading Post (GDD 16.3, MAP.md): where players meet to trade, in the park between the lanes beside the Encore Hall.
-- It is a record deck for giants: two turntables, side A and side B, and between them the mixer whose crossfader
-- goes from one to the other. The tone arms carry the lamps. Turned by half a turn it looks the same, so both rows of
-- plots see it from the front. "Press E" at the desk opens the list of players (client/controllers/TradeController).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any
local town = require(Shared:WaitForChild("config"):WaitForChild("town") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript) :: any

local C: { [string]: Color3 } = {}
for name, value in town.colors do
	C[name] = Color3.fromHex(value)
end
local NEON = Enum.Material.Neon

local X, HALF = plotConfig.street.post.x, plotConfig.street.post.half
local GROUND = Blocks.GROUND
local DEEP = 8.6 -- half as deep as it is, towards the lanes
local FLOOR = 0.4 -- over the ground
local DECK = 10.5 -- from the middle to the middle of a record
local R = 6.6 -- of a record
local TOP = 3.3 -- of the mixer
local ARM = 9.4 -- how high the tone arms are
local TAU = 2 * math.pi

local TradingPost = {}
TradingPost.NAME = "TradingPost"

-- Where the `n`-th visitor arrives: on one of the records, looking at the desk.
function TradingPost.arrival(n: number): CFrame
	local side = if n % 2 == 0 then 1 else -1
	local at = Vector3.new(X + side * DECK, GROUND + FLOOR + 3.4, side * 2.4)
	return CFrame.lookAt(at, Vector3.new(X, at.Y, 0))
end

function TradingPost.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = TradingPost.NAME
	local solid = Kit.solid

	-- One half. The other is the same, turned round.
	local function half(turn: number, label: Color3)
		local k = Kit.at(CFrame.new(X, GROUND, 0) * CFrame.Angles(0, turn, 0), folder, "Post")
		-- The body, with a cream line round its top.
		solid(k.box(HALF / 2 + 0.3, 0, 0, HALF + 0.6, 0.2, 2 * DEEP + 1.2, C.graphite))
		solid(k.box(HALF / 2, 0, 0, HALF, FLOOR, 2 * DEEP, C.walnut))
		k.box(HALF / 2, FLOOR - 0.03, -(DEEP - 0.35), HALF, 0.05, 0.3, C.cream)
		k.box(HALF / 2, FLOOR - 0.03, DEEP - 0.35, HALF, 0.05, 0.3, C.cream)
		k.box(HALF - 0.35, FLOOR - 0.03, 0, 0.3, 0.05, 2 * DEEP - 1, C.cream)
		-- The platter with its dots, and the record: grooves, label, spindle.
		solid(k.drum(DECK, FLOOR, 0, R + 0.7, 0.16, C.aluminium))
		for i = 1, 20 do
			local a = TAU * i / 20
			k.drum(
				DECK + (R + 0.38) * math.sin(a),
				FLOOR + 0.13,
				(R + 0.38) * math.cos(a),
				0.13,
				0.05,
				C.charcoal
			)
		end
		solid(k.drum(DECK, FLOOR, 0, R, 0.26, C.charcoal))
		for i, r in { 5.9, 5.75, 4.9, 4.75, 3.9, 3.75 } do
			k.drum(DECK, FLOOR + 0.2, 0, r, 0.06 + i * 0.008, if i % 2 == 1 then C.graphite else C.charcoal)
		end
		k.drum(DECK, FLOOR + 0.2, 0, 2.5, 0.12, label)
		k.drum(DECK, FLOOR + 0.2, 0, 1.15, 0.13, C.cream)
		k.drum(DECK, FLOOR + 0.2, 0, 0.22, 0.5, C.aluminium)
		-- The tone arm: a post in the corner, the arm over the record, and a lamp in its head.
		local px, pz = HALF - 1.7, DEEP - 1.9
		solid(k.drum(px, FLOOR, pz, 1.2, 0.5, C.charcoal))
		solid(k.drum(px, FLOOR, pz, 0.42, ARM, C.aluminium))
		k.drum(px, ARM - 0.5, pz, 0.8, 1.2, C.charcoal)
		local hx, hz = DECK - 0.9, 0.6
		k.bar({ px, ARM + 0.4, pz }, { hx, ARM - 0.5, hz }, 0.34, C.aluminium)
		local back = Vector3.new(px - hx, 0, pz - hz).Unit
		k.bar({ px, ARM + 0.4, pz }, { px + back.X * 1.5, ARM + 0.65, pz + back.Z * 1.5 }, 0.9, C.graphite)
		local head =
			k.box(hx, ARM - 1.35, hz, 1.5, 0.95, 2.1, label, nil, 0, math.deg(math.atan2(back.X, back.Z)))
		head.Name = "Head"
		local bulb = k.drum(hx, ARM - 1.6, hz, 0.5, 0.25, C.lamp, NEON)
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Left -- a drum lies on its side, so this looks down
		light.Range = 14
		light.Angle = 80
		light.Brightness = 0.8
		light.Color = C.lamp
		light.Shadows = false
		light.Parent = bulb
		-- Half of the mixer: a cheek, two knobs, a channel fader and its level meter, all towards this side's lane.
		k.box(2.75, FLOOR, 0, 0.4, TOP + 0.15, 6.4, C.walnut)
		for i = 0, 1 do
			local kx, kz = -1.3 + i * 1.3, 2.35
			k.drum(kx, FLOOR + TOP, kz, 0.44, 0.24, C.graphite)
			k.drum(kx, FLOOR + TOP + 0.2, kz, 0.3, 0.16, if i == 0 then C.amber else C.cream)
		end
		k.box(1.6, FLOOR + TOP, 2, 0.16, 0.03, 1.7, C.charcoal)
		k.box(1.6, FLOOR + TOP, 1.6, 0.62, 0.3, 0.36, C.cream)
		for i = 1, 8 do
			local color = if i <= 5 then C.cream elseif i <= 7 then C.amber else C.tomato
			k.box(1.75 - (i - 1) * 0.5, FLOOR + 1.1, 3.06, 0.36, 0.24 + i * 0.13, 0.1, color)
		end
		-- Its name to this side.
		solid(k.drum(2.05, FLOOR + TOP, 0, 0.16, 5, C.aluminium))
		local sign = k.box(0, 7, 0.06, 7.6, 1.9, 0.3, C.charcoal)
		sign.CFrame *= CFrame.Angles(0, math.pi, 0)
		Blocks.boardText(sign, "TRADING POST", C.cream)
		k.box(0, 6.86, 0.06, 7.6, 0.14, 0.34, label)
	end
	half(0, C.tomato)
	half(math.pi, C.teal)

	-- The rest of the mixer, with the crossfader in its middle.
	local k = Kit.at(CFrame.new(X, GROUND, 0), folder, "Post")
	local desk = solid(k.box(0, FLOOR, 0, 5.2, TOP, 6, C.charcoal))
	desk.Name = "TradeDesk"
	k.box(0, FLOOR + TOP - 0.02, 0, 4.9, 0.06, 1.5, C.graphite)
	k.box(0, FLOOR + TOP + 0.02, 0, 3.6, 0.04, 0.18, C.charcoal)
	k.box(0, FLOOR + TOP + 0.03, 0, 0.5, 0.36, 1, C.amber)
	folder.Parent = parent
end

return TradingPost
