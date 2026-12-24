--!strict
-- The sky and the light of the player's own city (M3 K7). Only on their screen: a server holds players from
-- different cities, and everybody shares the street.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local hex = Color3.fromHex

local CitySky = {}

local function to(inst: Instance?, seconds: number, goal: { [string]: any })
	if not inst then
		return
	elseif seconds <= 0 then
		for key, value in goal do
			(inst :: any)[key] = value
		end
		return
	end
	TweenService:Create(inst, TweenInfo.new(seconds, Enum.EasingStyle.Sine), goal):Play()
end

-- `sky`: of a city in config/cities.
function CitySky.apply(sky: any, seconds: number)
	to(Lighting, seconds, {
		ClockTime = sky.clock,
		Brightness = sky.brightness,
		Ambient = hex(sky.ambient),
		OutdoorAmbient = hex(sky.outdoor),
	})
	to(Lighting:FindFirstChildOfClass("Atmosphere"), seconds, {
		Color = hex(sky.air),
		Decay = hex(sky.horizon),
		Haze = sky.haze,
	})
	to(Lighting:FindFirstChildOfClass("ColorCorrectionEffect"), seconds, { TintColor = hex(sky.tint) })
end

return CitySky
