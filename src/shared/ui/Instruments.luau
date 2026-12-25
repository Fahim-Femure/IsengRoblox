--!strict
-- Builds the instruments that are sold for Cash (config/instruments, D57) from plain parts, so nothing has to be
-- uploaded to Roblox. The shapes come from art/blender/instruments, written as text into the folder "instruments"
-- beside this file: one file for each kind, one field for each level. Pivot at the middle of the floor, front to -Z.
local Art = require(script.Parent.Parent:WaitForChild("cases"):WaitForChild("Art") :: ModuleScript) :: any
local folder = script.Parent:WaitForChild("instruments")

local Instruments = {}

local kinds: { [string]: any } = {}
local shapes: { [string]: { any } } = {}

-- "guitar_club" -> "guitar", "club".
local function split(id: string): (string, string)
	local kind, level = string.match(id, "^(%l+)_(%l+)$")
	return kind or "", level or ""
end

function Instruments.has(id: string): boolean
	local kind, level = split(id)
	local file = folder:FindFirstChild(kind)
	if not file then
		return false
	end
	kinds[kind] = kinds[kind] or Art.read(require(file :: ModuleScript) :: any)
	return typeof(kinds[kind][level]) == "string"
end

function Instruments.shapes(id: string): { any }
	if not shapes[id] then
		assert(Instruments.has(id), "no such instrument: " .. id)
		local kind, level = split(id)
		shapes[id] = Art.shapesIn(kinds[kind], level)
	end
	return shapes[id]
end

function Instruments.build(id: string, at: CFrame, scale: number, parent: Instance)
	for _, s in Instruments.shapes(id) do
		Art.part(s, at, scale, parent)
	end
end

function Instruments.model(id: string): Model
	local m = Instance.new("Model")
	m.Name = id
	Instruments.build(id, CFrame.identity, 1, m)
	m.WorldPivot = CFrame.identity
	return m
end

return Instruments
