local Satisfaction = require("../src/shared/clients/Satisfaction")
local economy = require("../src/shared/config/economy")

local SOLO = {
	id = "solo",
	displayName = "Solo",
	items = { { defId = "mic_dynamic", weight = 2 }, { defId = "guitar_acoustic", weight = 1 } },
	targetSignal = 50,
	environmentTarget = 2,
	basePay = 40,
	sessionSeconds = 45,
	minReputation = 0,
}

local function evaluation(score: number, micDone: boolean, guitarDone: boolean)
	return {
		signalScore = score,
		items = {
			{ defId = "mic_dynamic", weight = 2, deviceId = "m", path = { complete = micDone } },
			{ defId = "guitar_acoustic", weight = 1, deviceId = "g", path = { complete = guitarDone } },
		},
	}
end

return function(T)
	T.describe("Satisfaction.canServe", function()
		T.it("needs every required device, counting repeats", function()
			local duo = { { defId = "mic_dynamic", weight = 1 }, { defId = "mic_dynamic", weight = 1 } }
			T.falsy(Satisfaction.canServe({ "mic_dynamic" }, duo), "one mic is not enough for a duo")
			T.truthy(Satisfaction.canServe({ "mic_dynamic", "mic_dynamic", "mixer_2ch" }, duo))
			T.falsy(Satisfaction.canServe({ "mic_dynamic", "mixer_2ch" }, SOLO.items))
		end)
	end)

	T.describe("Satisfaction fits", function()
		T.it("signalFit is score / target, clamped", function()
			T.near(Satisfaction.signalFit(25, 50), 0.5)
			T.near(Satisfaction.signalFit(80, 50), 1)
			T.near(Satisfaction.signalFit(0 / 0, 50), 0)
		end)
		T.it("equipmentFit weighs only devices that reach the output", function()
			T.near(Satisfaction.equipmentFit(evaluation(0, true, false)), 2 / 3)
			T.near(Satisfaction.equipmentFit(evaluation(0, false, true)), 1 / 3)
			T.near(Satisfaction.equipmentFit(evaluation(0, true, true)), 1)
		end)
		T.it("environmentFit with target 0 is a full fit", function()
			T.near(Satisfaction.environmentFit(0, 0), 1)
			T.near(Satisfaction.environmentFit(1, 2), 0.5)
		end)
	end)

	T.describe("Satisfaction.evaluate", function()
		T.it("hand-computed total and tier (GDD 4.2 weights)", function()
			-- 0.5 * (40/50) + 0.3 * 1 + 0.2 * (1/2) = 0.4 + 0.3 + 0.1 = 0.8 -> normal
			local r = Satisfaction.evaluate(evaluation(40, true, true), SOLO, 1, economy)
			T.near(r.satisfaction, 0.8)
			T.eq(r.tier, "normal")
		end)
		T.it("tier boundaries are inclusive at 0.85 and 0.60", function()
			T.eq(Satisfaction.tier(0.85, economy.thresholds), "bonus")
			T.eq(Satisfaction.tier(0.8499, economy.thresholds), "normal")
			T.eq(Satisfaction.tier(0.60, economy.thresholds), "normal")
			T.eq(Satisfaction.tier(0.5999, economy.thresholds), "poor")
		end)
		T.it("a perfect studio is a bonus", function()
			local r = Satisfaction.evaluate(evaluation(60, true, true), SOLO, 5, economy)
			T.near(r.satisfaction, 1)
			T.eq(r.tier, "bonus")
		end)
		T.it("nothing connected is poor", function()
			local r = Satisfaction.evaluate(evaluation(0, false, false), SOLO, 0, economy)
			T.near(r.satisfaction, 0)
			T.eq(r.tier, "poor")
		end)
	end)
end
