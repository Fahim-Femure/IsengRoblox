--!strict
-- What lies on the floors of the five studios (D66, the page "Gedung Studio" in Figma, section 6): the cloth in front of a
-- loudspeaker, carpet tiles with a few pads, a drum head, two reels with their tape, and the channels of a mixing desk.
--
-- A carpet is only there to be looked at. Its highest layer lies exactly at the height of the floor (FLOOR), so people,
-- gear and cables stand on it; what carries them and what the client measures from is still "StudioFloor" (lib/Shells).
-- The layers lie STEP apart, or they would flicker (tests/Carpets).
--
-- Coordinates as in lib/Shells: x from the left wall as seen from the street, y from the ground, z from the front.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local town = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config"):WaitForChild("town") :: ModuleScript
) :: any

local M = Enum.Material
local C: { [string]: Color3 } = {}
for name, value in town.colors do
	C[name] = Color3.fromHex(value)
end
local OAK = Color3.fromHex("#B9844F")

local STEP = 0.025
local THICK = 0.06 -- of a layer; it ends inside the one below

type Room = { w: number, d: number, control: number? }
type Lay = {
	w: number,
	d: number,
	-- `layer`: 1 lies on the base.
	box: (layer: number, x0: number, x1: number, z0: number, z1: number, color: Color3) -> (),
	disc: (layer: number, x: number, z: number, r: number, color: Color3) -> (),
}

-- How many layers lie on the base, and what draws them.
type Carpet = { layers: number, draw: (c: Lay, control: number) -> () }

-- What stands between two rooms is 0.5 thick; the carpets end a little before it.
local HALF_WALL = 0.25
local BESIDE = 0.4

local carpets: { [string]: Carpet } = {
	-- Cloth with a tomato piping, on the concrete.
	garage_booth = {
		layers = 3,
		draw = function(c)
			c.box(1, 2, c.w - 2, 2, c.d - 2, C.tomato)
			c.box(2, 2.6, c.w - 2.6, 2.6, c.d - 2.6, C.linen)
			for i = 1, 7 do
				local x = c.w * i / 8
				c.box(3, x - 0.3, x + 0.3, 2.6, c.d - 2.6, C.linen:Lerp(C.seam, 0.75))
			end
		end,
	},
	-- Tiles in two shades, a few in the colours of the pads outside.
	practice_room = {
		layers = 2,
		draw = function(c)
			local edge, across, deep = 1.2, 8, 6
			c.box(1, edge, c.w - edge, edge, c.d - edge, C.teal:Lerp(C.linen, 0.58))
			local dark = C.teal:Lerp(C.linen, 0.47)
			local pads: { [number]: Color3 } = {
				[1 * 10 + 4] = C.mustard:Lerp(C.linen, 0.25),
				[6 * 10 + 1] = C.tomato:Lerp(C.linen, 0.35),
				[6 * 10 + 5] = C.cream,
				[2 * 10 + 1] = C.cream,
			}
			local w, d = (c.w - 2 * edge) / across, (c.d - 2 * edge) / deep
			for i = 0, across - 1 do
				for k = 0, deep - 1 do
					local color = pads[i * 10 + k] or (if (i + k) % 2 == 1 then dark else nil)
					if color then
						c.box(2, edge + i * w, edge + (i + 1) * w, edge + k * d, edge + (k + 1) * d, color)
					end
				end
			end
		end,
	},
	-- A drum head as large as the band.
	band_room = {
		layers = 4,
		draw = function(c)
			local x, z = c.w / 2, 23
			c.box(1, 1.4, c.w - 1.4, 1.4, c.d - 1.4, C.tomato:Lerp(OAK, 0.55):Lerp(C.linen, 0.22))
			c.disc(2, x, z, 14.6, C.walnut)
			c.disc(3, x, z, 13.9, C.cream)
			c.disc(4, x, z, 12.6, C.linen)
		end,
	},
	-- Two reels and the tape between them; plain linen in the control room.
	recording_studio = {
		layers = 4,
		draw = function(c, control)
			local line = control + HALF_WALL
			local sage, rim = C.sage:Lerp(C.linen, 0.25), C.walnut:Lerp(C.sage, 0.35)
			c.box(1, 1.4, c.w - 1.4, line + BESIDE, c.d - 1.4, sage)
			c.box(1, 1.4, c.w - 1.4, 1.4, line - BESIDE, C.linen)
			local z = 31
			for x, turn in { [15.5] = 0, [c.w - 15.5] = 38 } do
				c.disc(2, x, z, 8.2, rim)
				c.disc(3, x, z, 7.6, C.linen)
				for i = 0, 2 do
					local q = math.rad(120 * i + turn)
					c.disc(4, x + 4.4 * math.sin(q), z + 4.4 * math.cos(q), 2, sage)
				end
				c.disc(4, x, z, 1.5, C.walnut)
			end
			c.box(2, 15.5, c.w - 15.5, 38.6, 39.2, rim)
		end,
	},
	-- Seven channels with their faders; a plain control room.
	pro_studio = {
		layers = 4,
		draw = function(c, control)
			local line = control + HALF_WALL
			local warm = C.aluminium:Lerp(C.linen, 0.5)
			c.box(1, 1.4, c.w - 1.4, line + BESIDE, c.d - 1.4, C.amber)
			c.box(2, 1.9, c.w - 1.9, line + BESIDE + 0.5, c.d - 1.9, warm)
			c.box(2, 1.4, c.w - 1.4, 1.4, line - BESIDE, C.graphite:Lerp(C.linen, 0.78))
			local faders = { 28, 37, 31, 43, 34, 40, 29 }
			local caps = {
				C.cream,
				C.teal:Lerp(C.linen, 0.3),
				C.cream,
				C.amber,
				C.cream,
				C.tomato:Lerp(C.linen, 0.2),
				C.cream,
			}
			for i, z in faders do
				local x = c.w / 2 + (i - 4) * 8.6
				c.box(3, x - 0.3, x + 0.3, line + 4, c.d - 4.6, warm:Lerp(C.graphite, 0.45))
				c.box(4, x - 2.1, x + 2.1, z - 1.1, z + 1.1, caps[i])
			end
		end,
	},
}

local Carpets = {}

-- Lays the carpet of this kind of studio. `k`: a Kit in the frame of its shell; `floor`: how high the floor is; `base`,
-- `material`: what shows round the carpet, from wall to wall.
function Carpets.lay(k: any, typeId: string, room: Room, floor: number, base: Color3, material: Enum.Material)
	local carpet = carpets[typeId]
	local low = floor - carpet.layers * STEP
	local under = k.box(room.w / 2, 0, room.d / 2, room.w, low, room.d, base, material)
	under.CastShadow = false
	local function y(layer: number): number
		return low + layer * STEP - THICK
	end
	carpet.draw({
		w = room.w,
		d = room.d,
		box = function(layer, x0, x1, z0, z1, color)
			k.box((x0 + x1) / 2, y(layer), (z0 + z1) / 2, x1 - x0, THICK, z1 - z0, color, M.Carpet)
		end,
		disc = function(layer, x, z, r, color)
			k.drum(x, y(layer), z, r, THICK, color, M.Carpet)
		end,
	}, room.control or 0)
end

return Carpets
