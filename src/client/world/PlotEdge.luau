--!strict
-- The edge of the free plot in front of a player who is choosing one (D58): a level meter lies all the way round it and
-- lights up from cream to red, over and over. Only on this screen (controllers/PlotController).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local town = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config"):WaitForChild("town") :: ModuleScript
) :: any

local edge = town.edge
local METER = #edge.colors
local STEP = 0.16 -- seconds from one piece to the next
local HOLD = 5 -- steps the whole meter stays lit
local WIDE = 0.8
local DIM = 0.72 -- how much can be seen through a piece that is not lit

export type Piece = { x: number, z: number, long: number, along: boolean }

local PlotEdge = {}
PlotEdge.SECONDS = (METER + HOLD) * STEP -- until it starts again

function PlotEdge.colorOf(i: number): string
	return edge.colors[(i - 1) % METER + 1]
end

-- Whether piece `i` is lit `seconds` after the start. The first one always is.
function PlotEdge.lit(i: number, seconds: number): boolean
	return (i - 1) % METER <= math.floor(seconds % PlotEdge.SECONDS / STEP)
end

-- All pieces of a plot `w` wide and `d` deep, one after the other round it, from its middle. `along`: the ones
-- beside the street and at the back.
function PlotEdge.pieces(w: number, d: number): { Piece }
	local list: { Piece } = {}
	local function side(ax: number, az: number, bx: number, bz: number)
		local length = math.abs(bx - ax) + math.abs(bz - az)
		local n = math.round(length / edge.long)
		for i = 0, n - 1 do
			local share = (i + 0.5) / n
			table.insert(list, {
				x = ax + (bx - ax) * share,
				z = az + (bz - az) * share,
				long = length / n,
				along = az == bz,
			})
		end
	end
	side(-w / 2, -d / 2, w / 2, -d / 2)
	side(w / 2, -d / 2, w / 2, d / 2)
	side(w / 2, d / 2, -w / 2, d / 2)
	side(-w / 2, d / 2, -w / 2, -d / 2)
	return list
end

-- Draws it around `center` and keeps it going. Returns what takes it away again.
function PlotEdge.draw(center: CFrame, size: Vector3): () -> ()
	local folder = Instance.new("Folder")
	folder.Name = "PlotOutline"
	local function plain(name: string, s: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = material
		p.Color = color
		p.Size = s
		p.CFrame = center * cf
		p.Parent = folder
		return p
	end
	-- The dark rail it lies in.
	local dark, flat = Color3.fromHex(town.colors.charcoal), Enum.Material.SmoothPlastic
	for _, s in { -1, 1 } do
		plain("Rail", Vector3.new(size.X, 0.2, WIDE), CFrame.new(0, 0.1, s * size.Z / 2), dark, flat)
		plain("Rail", Vector3.new(WIDE, 0.2, size.Z), CFrame.new(s * size.X / 2, 0.1, 0), dark, flat)
	end
	local lights: { Part } = {}
	for i, piece in PlotEdge.pieces(size.X, size.Z) do
		local long = piece.long - edge.gap
		local s = if piece.along
			then Vector3.new(long, 0.2, WIDE - 0.2)
			else Vector3.new(WIDE - 0.2, 0.2, long)
		local cf = CFrame.new(piece.x, 0.22, piece.z)
		lights[i] = plain("Light", s, cf, Color3.fromHex(PlotEdge.colorOf(i)), Enum.Material.Neon)
	end
	folder.Parent = Workspace

	local connection: RBXScriptConnection? = nil
	if not GuiService.ReducedMotionEnabled then
		local began, shown = os.clock(), -1
		connection = RunService.Heartbeat:Connect(function()
			local seconds = os.clock() - began
			local step = math.floor(seconds % PlotEdge.SECONDS / STEP)
			if step ~= shown then
				shown = step
				for i, light in lights do
					light.Transparency = if PlotEdge.lit(i, seconds) then 0 else DIM
				end
			end
		end)
	end
	return function()
		if connection then
			connection:Disconnect()
		end
		folder:Destroy()
	end
end

return PlotEdge
