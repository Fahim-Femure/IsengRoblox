--!strict
-- The quests on screen (M2 K9): the key with the number to claim, the list, and a message when one is
-- finished. Under the quests, the achievements (config/achievements). Display only: the server counts and pays
-- (RequestClaimQuest).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Achievements =
	require(Shared:WaitForChild("collection"):WaitForChild("Achievements") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local HudView = require(ui:WaitForChild("HudView") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local TITLE, PROUD_TITLE = "Quests", "Achievements"
local SPAN = { daily = "Today", weekly = "This week" }

local QuestController = {}

local isOpen = false
local known: { [string]: boolean }? = nil -- finished ones, to tell a new one; nil before the first state
local reached: { [string]: boolean }? = nil -- the same for achievements

local function isDone(quest: any): boolean
	return quest.progress >= quest.goal
end

local function timeLeft(seconds: number): string
	local hours = math.floor(seconds / 3600)
	if hours >= 24 then
		return string.format("%d d %d h", hours // 24, hours % 24)
	elseif hours > 0 then
		return hours .. " h"
	end
	return math.max(1, math.floor(seconds / 60)) .. " min"
end

-- What the player has and what is left, the next ones first.
local function showAchievements()
	local state = StateController.get()
	local rows, done = {}, {}
	for _, entry in if state then state.achievements or {} else {} do
		local a = Achievements.get(entry.id)
		if a then
			table.insert(if entry.done then done else rows, {
				text = a.name,
				icon = a.icon,
				sub = a.about,
				progress = if entry.done or a.goal == 1 then nil else entry.have / a.goal,
				button = if entry.done
					then "Done"
					elseif a.goal == 1 then nil
					else entry.have .. " / " .. a.goal,
				enabled = false,
			})
		end
	end
	table.move(done, 1, #done, #rows + 1, rows)
	Panel.open(PROUD_TITLE, rows)
end

local ICONS = { sessions = "session", great = "great", earn = "cash", client = "clients" } -- by kind of quest

local function render()
	local state = StateController.get()
	if not state then
		return
	end
	local rows = {}
	for _, quest in state.quests do
		local done = isDone(quest)
		table.insert(rows, {
			text = quest.text,
			icon = ICONS[quest.kind],
			cash = quest.cash,
			reputation = quest.reputation,
			sub = string.format("%s, new in %s", (SPAN :: any)[quest.span], timeLeft(quest.endsIn)),
			progress = if quest.claimed then nil else quest.progress / quest.goal,
			button = if quest.claimed
				then "Done"
				elseif done then "Claim"
				else HudView.short(quest.progress) .. " / " .. HudView.short(quest.goal),
			enabled = done and not quest.claimed,
			onClick = function()
				local remotes = ReplicatedStorage:WaitForChild("Remotes")
				local claim = remotes:WaitForChild("RequestClaimQuest") :: RemoteEvent
				claim:FireServer(quest.span, quest.index)
			end,
		})
	end
	local all, has = state.achievements or {}, 0
	for _, entry in all do
		has += if entry.done then 1 else 0
	end
	table.insert(rows, {
		text = PROUD_TITLE,
		icon = "great",
		sub = string.format("You have %d of %d", has, #all),
		button = "Look",
		enabled = #all > 0,
		onClick = showAchievements,
	})
	isOpen = true
	Panel.open(TITLE, rows, function()
		isOpen = false
	end)
end

local function onState(state: any)
	local claimable = 0
	local finished = {}
	for _, quest in state.quests do
		if isDone(quest) then
			finished[quest.text] = true
			claimable += if quest.claimed then 0 else 1
			if known and not known[quest.text] and not quest.claimed then
				HudController.hint("quest", "Quest done: " .. quest.text .. ". Tap Quests.")
			end
		end
	end
	known = finished
	local now = {}
	for _, entry in state.achievements or {} do
		now[entry.id] = entry.done or nil
		local a = Achievements.get(entry.id)
		if entry.done and reached and not reached[entry.id] and a and not a.quiet then
			HudController.showMessage("Achievement: " .. a.name .. ". " .. a.about .. ".", "success")
		end
	end
	reached = now
	HudController.setQuests(if #state.quests > 0 and state.tutorialDone then claimable else nil)
	if isOpen and Panel.isOpen(TITLE) then
		render()
	else
		isOpen = false
	end
end

function QuestController.start()
	HudController.onQuests(render)
	StateController.onChanged(onState)
end

return QuestController
