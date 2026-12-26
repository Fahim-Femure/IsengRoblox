--!strict
-- What Roblox allows a player where they live (PolicyService): paid random items (CaseService), trading (TradeService).
-- Asked once per player, however many want to know. As long as there is no answer, nothing is allowed.
local PolicyService = game:GetService("PolicyService")

local TRIES, WAIT_SECONDS = 5, 4

type Question = { over: boolean, answer: { [string]: any }? }

local Policy = {}

local questions: { [Player]: Question } = setmetatable({}, { __mode = "k" }) :: any

local function ask(player: Player): { [string]: any }?
	for i = 1, TRIES do
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and typeof(policy) == "table" then
			return policy
		elseif not player.Parent then
			return nil
		end
		task.wait(WAIT_SECONDS * i)
	end
	return nil
end

-- The answer, or nil if Roblox gave none; asking again later is fine then. Yields.
function Policy.of(player: Player): { [string]: any }?
	local question = questions[player]
	if not question then
		local new: Question = { over = false, answer = nil }
		questions[player] = new
		new.answer = ask(player)
		new.over = true
		if not new.answer then
			questions[player] = nil
		end
		return new.answer
	end
	while not question.over do
		task.wait(0.2)
	end
	return question.answer
end

-- "yes" or "no" for a field of the answer, "unknown" without one. `good`: the value that means yes. Yields.
function Policy.verdict(player: Player, field: string, good: boolean): "yes" | "no" | "unknown"
	local policy = Policy.of(player)
	local value = if policy then policy[field] else nil
	if typeof(value) ~= "boolean" then
		return "unknown"
	end
	return if value == good then "yes" else "no"
end

return Policy
