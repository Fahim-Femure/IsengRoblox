--!strict
-- Basic telemetry (ROADMAP M1, D27 K5) through AnalyticsService: tutorial funnel steps, time from
-- getting a plot to the first purchase, and where players stop (session length + tutorial step when they leave).
-- Every call is wrapped so analytics can never break gameplay.
local AnalyticsService = game:GetService("AnalyticsService")

local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local TelemetryService = {}

local joinedAt: { [Player]: number } = {}
local claimedAt: { [Player]: number } = {}
local tutorialStepOf: { [Player]: number } = {}

local function safe(fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn("[TelemetryService] " .. tostring(err))
	end
end

-- A tutorial step was completed (1-based index, step id).
function TelemetryService.tutorialStep(player: Player, index: number, stepId: string)
	tutorialStepOf[player] = index
	safe(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, index, stepId)
	end)
end

function TelemetryService.purchase(player: Player, totalPurchases: number)
	if totalPurchases ~= 1 then
		return
	end
	local started = claimedAt[player]
	if started then
		local seconds = math.floor(os.clock() - started)
		print(string.format("[Playtest] %s first purchase %d s after getting the plot", player.Name, seconds))
		safe(function()
			AnalyticsService:LogCustomEvent(player, "FirstPurchaseSeconds", seconds)
		end)
	end
end

function TelemetryService.init()
	SaveService.onLoaded(function(player)
		joinedAt[player] = os.clock()
	end)
	PlotService.onClaimed(function(player)
		claimedAt[player] = os.clock()
	end)
	SaveService.onRemoving(function(player)
		local started = joinedAt[player]
		joinedAt[player] = nil
		claimedAt[player] = nil
		local step = tutorialStepOf[player] or 0
		tutorialStepOf[player] = nil
		if started then
			local minutes = math.floor((os.clock() - started) / 60 * 10) / 10
			safe(function()
				AnalyticsService:LogCustomEvent(player, "SessionMinutes", minutes)
				AnalyticsService:LogCustomEvent(player, "LeftAfterTutorialStep", step)
			end)
		end
	end)
end

return TelemetryService
