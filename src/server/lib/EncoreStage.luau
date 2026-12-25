--!strict
-- The Encore Stage on a plot (D56): what came out of the Encore cases stands here with whoever plays it, on an open
-- stage with a curtain and lights, away from the pedestals for band gear. Built from the parts of shared/cases/Art.
-- The auras are up to every screen (client/world/CaseAura): the plinths say which one with the attribute `Encore`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local cases = Shared:WaitForChild("cases")
local Art = require(cases:WaitForChild("Art") :: ModuleScript) :: any
local Cases = require(cases:WaitForChild("Cases") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("cases") :: ModuleScript) :: any
local plotConfig = require(Shared:WaitForChild("config"):WaitForChild("plot") :: ModuleScript) :: any

local Blocks = require(script.Parent:WaitForChild("Blocks") :: ModuleScript) :: any
local GradeTag = require(script.Parent:WaitForChild("GradeTag") :: ModuleScript) :: any

local DECK = 1.08 -- studs over the lawn
local HEIGHT = { legend = 0.92, mythic = 1.31 } -- of a plinth
local EMPTY = Color3.fromHex("#FFE3B0")
local W, D, BOW = 19.6, 7.6, 1.5 -- of the deck; it is bowed at the front

local EncoreStage = {}

-- Something to stand on that nobody sees.
local function solid(name: string, size: Vector3, at: CFrame, parent: Instance): Part
	local p = Blocks.part(name, size, at, Color3.new(), parent)
	p.Transparency = 1
	p.CastShadow = false
	p.CanTouch = false
	return p
end

-- What a stage shows, as text: it is built again when that changes.
function EncoreStage.sign(state: any): string
	local list = {}
	for _, slot in config.slots do
		table.insert(list, state.stage[slot.id] or "-")
	end
	return table.concat(list, " ")
end

-- The middle of the stage on a plot, on the lawn. It looks at the street.
function EncoreStage.frame(plotFrame: CFrame): CFrame
	local at = plotConfig.stage
	return Blocks.plotPoint(plotFrame, at.x, Blocks.GROUND, at.z)
end

function EncoreStage.build(plotFrame: CFrame, state: any, folder: Instance)
	local at = EncoreStage.frame(plotFrame)
	Art.build("stage", "still", at, 1, folder)
	solid("Deck", Vector3.new(W, DECK, D + BOW * 0.6), at * CFrame.new(0, DECK / 2, -BOW * 0.3), folder)
	solid("Back", Vector3.new(W + 1.4, 9, 1), at * CFrame.new(0, 5.4, D / 2 - 1), folder)
	for _, side in { -1, 1 } do
		for k = 0, 2 do
			local high = DECK - 0.3 * (k + 1)
			local x = side * (W / 2 + 0.35 + 0.45 * k)
			solid(
				"Step",
				Vector3.new(0.55, high, 2.2),
				at * CFrame.new(x, high / 2, 1.2 - D / 2 + 2.6),
				folder
			)
		end
	end
	for _, slot in config.slots do
		local itemId = state.stage[slot.id]
		local item = if itemId then Cases.item(itemId) else nil
		local tint = if item then Color3.fromHex(item.color) else EMPTY
		local plinth = at * CFrame.new(-slot.x, DECK, slot.z)
		local high = (HEIGHT :: any)[slot.rating]
		local top = plinth * CFrame.new(0, high, 0)
		Art.build("stage", slot.rating, plinth, 1, folder, tint)
		local block =
			solid("EncoreSpot", Vector3.new(4.6, high, 4), plinth * CFrame.new(0, high / 2, 0), folder)
		if item then
			block:SetAttribute("Encore", item.id)
			Art.build(item.id, "player", top, 1, folder)
			local rating = Cases.rating(item.rating)
			GradeTag.add(
				block,
				{ displayName = rating.name, color = rating.color, ink = rating.ink },
				item.name,
				item.player,
				high / 2 + 7.6,
				110
			)
		else
			Art.build("stage", "empty", top, 1, folder)
		end
		-- The spotlight over it.
		local lamp =
			solid("Spot", Vector3.new(0.4, 0.4, 0.4), at * CFrame.new(-slot.x * 1.1, 9.6, -0.6), folder)
		lamp.CFrame = CFrame.lookAt(lamp.CFrame.Position, top.Position)
		lamp.CanCollide = false
		lamp.CanQuery = false
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Angle = 44
		light.Range = 16
		light.Brightness = 2.4
		light.Color = tint:Lerp(Color3.new(1, 1, 1), 0.55)
		light.Shadows = false
		light.Parent = lamp
	end
end

return EncoreStage
