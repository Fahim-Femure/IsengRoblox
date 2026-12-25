--!strict
-- The colour icons (Figma, page "Ikon Game", D57) as small models made of plain parts, so nothing has to be uploaded to
-- Roblox. Made by art/blender/icons into the folder "stickers" beside this file. They all fit one camera; client/ui/Icons
-- shows them in a ViewportFrame. Behind the art lies the paper edge of a sticker, as wide all round as that camera sees
-- it, and behind the paper a dark line.
local Art = require(script.Parent.Parent:WaitForChild("cases"):WaitForChild("Art") :: ModuleScript) :: any
local folder = script.Parent:WaitForChild("stickers")

local Stickers = {}

-- The same numbers as in art/blender/icons/to_parts.py.
local TILT, FAR = 0.3, 95 / 18
local EYE = Vector3.new(0, FAR * math.sin(TILT), -FAR * math.cos(TILT))
Stickers.FOV = 2 * math.deg(math.atan(1 / FAR))
Stickers.CAMERA = CFrame.lookAt(EYE, Vector3.zero)

local known: { [string]: { [string]: { any } } } = {}

function Stickers.has(key: string): boolean
	return folder:FindFirstChild(key) ~= nil
end

local function get(key: string): { [string]: { any } }
	if not known[key] then
		local raw = Art.read(require(folder:WaitForChild(key) :: ModuleScript) :: any)
		known[key] = {}
		for _, layer in { "art", "paper", "line" } do
			known[key][layer] = Art.shapesIn(raw, layer)
		end
	end
	return known[key]
end

-- The model of a sticker, for a camera at Stickers.CAMERA. The dark line can only be seen on something bright.
function Stickers.model(key: string, line: boolean): Model
	local sticker = get(key)
	local m = Instance.new("Model")
	m.Name = key
	for _, layer in if line then { "line", "paper", "art" } else { "paper", "art" } do
		for _, s in sticker[layer] do
			Art.part(s, CFrame.identity, 1, m)
		end
	end
	return m
end

return Stickers
