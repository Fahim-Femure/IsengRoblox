--!strict
-- Achievements (collection/Achievements): written down as soon as they are reached, sent along with PlayerState, and
-- given as Roblox badges once those have a number (config/achievements). Without numbers Roblox is never asked.
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Achievements =
	require(Shared:WaitForChild("collection"):WaitForChild("Achievements") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local AchievementService = {}

local given: { [Player]: { [number]: boolean } } = {} -- badges asked for on this visit

-- Every badge the player should have and was not asked about yet. One that could not be given is tried again on the next
-- visit.
local function award(player: Player, data: any)
	local asked = given[player]
	for _, badge in if asked then Achievements.badges(data.achieved) else {} do
		if not asked[badge] then
			asked[badge] = true
			task.spawn(function()
				local ok, err = pcall(function()
					if not BadgeService:UserHasBadgeAsync(player.UserId, badge) then
						BadgeService:AwardBadgeAsync(player.UserId, badge)
					end
				end)
				if not ok then
					warn("[AchievementService] badge " .. badge .. ": " .. tostring(err))
				end
			end)
		end
	end
end

function AchievementService.init()
	SaveService.onLoaded(function(player, data)
		given[player] = {}
		award(player, data)
	end)
	SaveService.onRemoving(function(player)
		given[player] = nil
	end)
	EconomyService.onPushing(function(player, data)
		if #Achievements.check(data) > 0 then
			award(player, data)
		end
		return { achievements = Achievements.view(data) }
	end)
end

return AchievementService
