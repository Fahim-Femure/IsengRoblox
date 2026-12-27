--!strict
-- The building of the Music Store (D73, the page "Music Store baru" in Figma): an open guitar case. The shop and the
-- Instrument Hall are in its lower half, with stickers from all four cities on the outside; the lid stands up over the
-- door, and in it hangs a guitar with a neon outline. The shapes are data (lib/MusicStoreParts, made by art/music-store);
-- this puts them up, writes on them and lights them. The rooms, the furniture and the goods are in lib/StoreBuilder.
--
-- Its frame: x runs to the left of somebody who looks at the front, y up from the lot, z away from the street.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("cases"):WaitForChild("Art") :: ModuleScript) :: any
local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local data = require(script.Parent:WaitForChild("MusicStoreParts") :: ModuleScript) :: any

type Text = {
	text: string,
	at: { number },
	u: { number },
	n: { number },
	high: number,
	wide: number,
	color: string,
}

-- The names of its parts, by group. What can be seen through is a "WindowGlass".
local NAMES: { [string]: string } = {
	Walls = "StoreWall",
	Inside = "StoreInside",
	Roof = "RoofRim",
	Front = "StoreFront",
	Lid = "StoreLid",
	Guitar = "SignGuitar",
	Glow = "SignGlow",
}
-- The light of the tubes on the plush behind them, and on the guitar from the front. Bright surfaces hurt the eyes in the
-- sun (D61, D62): only the tubes and the strings are Neon, and the lamps reach no further than the lid.
local LAMPS = {
	{ color = Color3.fromHex("#FFB45A"), brightness = 0.7, range = 9 },
	{ color = Color3.fromHex("#FFE3B0"), brightness = 0.08, range = 12 },
}
local TUBE = Color3.fromHex("#D27015") -- darker than the design: Neon makes it brighter, and yellow if it is lighter
local CAPITAL = 0.574 -- how high a capital of the sign font is, as a share of the text size
local FAR = 420 -- studs from which the writing is there
local PIXELS, NAME_PIXELS = 16, 25 -- per stud: on the sides, and for the name over the door

local StoreCase = {}
StoreCase.SIZE = data.size :: { number }

local function vector(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

-- An invisible sheet in front of a wall with all its writing on it: one part however many words.
local function sheet(
	at: CFrame,
	middle: Vector3,
	wide: number,
	high: number,
	texts: { Text },
	pixels: number,
	parent: Instance
): SurfaceGui
	local out = vector(texts[1].n)
	local right = Vector3.new(out.Z, 0, -out.X) -- of somebody who reads it
	local p = Instance.new("Part")
	p.Name = "StoreText"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(wide, high, 0.05)
	p.CFrame = at * CFrame.fromMatrix(middle, -right, Vector3.yAxis, -out)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Writing"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixels
	gui.MaxDistance = FAR
	for _, t in texts do
		local offset, along = vector(t.at) - middle, vector(t.u)
		local x, y = wide / 2 + offset:Dot(right), high / 2 - offset.Y
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromOffset(x * pixels, y * pixels)
		label.Size = UDim2.fromOffset(t.wide * pixels, t.high / CAPITAL * pixels)
		label.Rotation = -math.deg(math.atan2(along.Y, along:Dot(right)))
		label.FontFace = Blocks.SIGN_FONT
		label.TextScaled = true
		label.TextColor3 = Color3.fromHex(t.color)
		label.Text = t.text
		label.Parent = gui
	end
	gui.Parent = p
	p.Parent = parent
	return gui
end

-- How far out the outermost of these texts lies, along an axis with the building's middle at `middle`.
local function outermost(texts: { Text }, axis: number, middle: number): number
	local best = middle
	for _, t in texts do
		best = if math.abs(t.at[axis] - middle) > math.abs(best - middle) then t.at[axis] else best
	end
	return best
end

local function write(at: CFrame, parent: Instance)
	local w, d, h = data.size[1], data.size[2], data.size[3]
	local sides: { [string]: { Text } } = { x = {}, ["-x"] = {}, z = {}, ["-z"] = {} }
	for _, t in data.texts :: { Text } do
		local side = if t.n[1] > 0.5
			then "x"
			elseif t.n[1] < -0.5 then "-x"
			elseif t.n[3] > 0.5 then "z"
			else "-z"
		table.insert(sides[side], t)
	end
	for _, side in { "x", "-x" } do
		local texts = sides[side]
		local middle = Vector3.new(outermost(texts, 1, -w / 2), h / 2, d / 2)
		sheet(at, middle, d, h, texts, PIXELS, parent)
	end
	sheet(at, Vector3.new(-w / 2, h / 2, outermost(sides.z, 3, d / 2)), w, h, sides.z, PIXELS, parent)
	-- The name over the door shines a little as well.
	local name = sides["-z"][1]
	local gui = sheet(at, vector(name.at), name.wide + 1, name.high * 2, sides["-z"], NAME_PIXELS, parent)
	gui.LightInfluence = 0.1
end

-- `at`: the left end of the front as seen from the street, on the lot, in the frame described above.
function StoreCase.build(at: CFrame, parent: Instance)
	local drawn = Art.read(data)
	local front: BasePart? = nil
	for group, name in NAMES do
		for _, solid in { true, false } do
			local field = group .. (if solid then "Solid" else "")
			for _, s in if data[field] then Art.shapesIn(drawn, field) else {} do
				local p = Art.part(s, at, 1, parent)
				p.Name = if s.clear > 0 then "WindowGlass" else name
				p.CanCollide = solid
				p.CanQuery = solid
				p.CastShadow = solid and s.clear == 0
				if group == "Glow" and s.color.B < 0.5 then
					p.Color = TUBE
				end
				front = if solid and group == "Front" then p else front
			end
		end
	end
	write(at, parent)
	-- What every screen draws the light round the guitar on (client/world/StoreWorld): there is no picture to upload.
	local h = data.halo
	local halo = Instance.new("Part")
	halo.Name = "StoreHalo"
	halo.Anchored = true
	halo.CanCollide = false
	halo.CanQuery = false
	halo.CanTouch = false
	halo.CastShadow = false
	halo.Transparency = 1
	halo.Size = Vector3.new(h.wide, h.high, 0.05)
	halo.CFrame = at * CFrame.fromMatrix(vector(h.at), -vector(h.u), vector(h.v), -vector(h.n))
	halo:SetAttribute("Halo", h.line)
	halo.Parent = parent
	-- The lamps hang on points of one part, so they add no parts of their own.
	local holder = front :: BasePart
	for _, lamp in data.lamps do
		local kind = LAMPS[lamp[4]]
		local point = Instance.new("Attachment")
		point.Name = "SignLamp"
		point.CFrame = holder.CFrame:ToObjectSpace(at * CFrame.new(lamp[1], lamp[2], lamp[3]))
		local light = Instance.new("PointLight")
		light.Color = kind.color
		light.Brightness = kind.brightness
		light.Range = kind.range
		light.Shadows = false
		light.Parent = point
		point.Parent = holder
	end
end

return StoreCase
