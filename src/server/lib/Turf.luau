--!strict
-- Mown lawn (D58): stripes in two greens, side by side, so that nothing lies on top of anything and flickers. The
-- stripes follow the world's x, not the lawn's: lawns that touch look like one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local town = require(Shared:WaitForChild("config"):WaitForChild("town") :: ModuleScript) :: any

local SAGE, MOSS = Color3.fromHex(town.colors.sage), Color3.fromHex(town.colors.moss)
local THICK = 1

local Turf = {}

-- From x0 to x1 and from z0 to z1 in the world, with its surface at `top`. `width`: of a stripe.
function Turf.lay(
	parent: Instance,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	top: number,
	width: number?
)
	local w = width or town.stripe
	for i = math.floor(x0 / w), math.ceil(x1 / w) - 1 do
		local a, b = math.max(x0, i * w), math.min(x1, (i + 1) * w)
		if b - a > 1e-3 then
			local p = Instance.new("Part")
			p.Name = "Lawn"
			p.Anchored = true
			p.Size = Vector3.new(b - a, THICK, z1 - z0)
			p.CFrame = CFrame.new((a + b) / 2, top - THICK / 2, (z0 + z1) / 2)
			p.Color = if i % 2 == 0 then SAGE else MOSS
			p.Material = Enum.Material.SmoothPlastic
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.CastShadow = false
			p.Parent = parent
		end
	end
end

return Turf
