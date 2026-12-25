--!strict
-- Who may buy an Encore case, and what stands on the Encore Stage (D56). A case is a paid random item: Roblox says
-- for whom those are not allowed (PolicyService), and until it has said so, they are not. The purchase window is
-- opened from here, so a screen cannot ask for one it should not have. PurchaseService pays out.
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cases = require(Shared:WaitForChild("cases"):WaitForChild("Cases") :: ModuleScript) :: any
local Robux = require(Shared:WaitForChild("robux"):WaitForChild("Robux") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local TRIES, WAIT_SECONDS = 5, 4

-- "yes" and "no" as Roblox said, "unknown" until then.
export type Allowed = "yes" | "no" | "unknown"

local CaseService = {}

local allowed: { [Player]: Allowed } = {}

local function ask(player: Player)
	for i = 1, TRIES do
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if not player.Parent then
			return
		elseif
			ok
			and typeof(policy) == "table"
			and typeof(policy.ArePaidRandomItemsRestricted) == "boolean"
		then
			allowed[player] = if policy.ArePaidRandomItemsRestricted then "no" else "yes"
			EconomyService.push(player)
			return
		end
		task.wait(WAIT_SECONDS * i)
	end
	warn("[CaseService] Roblox did not say whether " .. player.UserId .. " may buy paid random items")
end

local function answer(player: Player, ok: boolean, err: string?)
	Net.remote("ActionResult"):FireClient(player, "case", ok, err, nil)
end

local function onBuy(player: Player, value: unknown)
	if not RateLimit.allow(player, "RequestCase", 1, 3) then
		return
	end
	local data = SaveService.get(player)
	local caseId = Guard.id(value)
	local case = if caseId then Cases.get(caseId) else nil
	local product = if case then Robux.get(case.key) else nil
	if not (data and case and product) or product.id == 0 then
		return
	elseif allowed[player] ~= "yes" then
		answer(player, false, if allowed[player] == "no" then "CASE_BLOCKED" else "CASE_LATER")
	elseif #Cases.odds(data.cases.owned, case) == 0 then
		answer(player, false, "CASE_EMPTY")
	else
		MarketplaceService:PromptProductPurchase(player, product.id)
	end
end

local function onShow(player: Player, value: unknown, on: unknown)
	if not RateLimit.allow(player, "RequestStage", 3, 6) then
		return
	end
	local data = SaveService.get(player)
	local itemId = Guard.id(value)
	if data and itemId and typeof(on) == "boolean" and Cases.show(data.cases, itemId, on) then
		PlotService.rebuild(player)
		EconomyService.push(player)
	end
end

function CaseService.init()
	SaveService.onLoaded(function(player)
		allowed[player] = "unknown"
		task.spawn(ask, player)
	end)
	SaveService.onRemoving(function(player)
		allowed[player] = nil
	end)
	EconomyService.onPushing(function(player, data)
		return {
			cases = {
				owned = data.cases.owned,
				stage = data.cases.stage,
				allowed = allowed[player] or "unknown",
			},
		}
	end)
end

function CaseService.start()
	Net.remote("RequestCase").OnServerEvent:Connect(onBuy)
	Net.remote("RequestStage").OnServerEvent:Connect(onShow)
end

return CaseService
