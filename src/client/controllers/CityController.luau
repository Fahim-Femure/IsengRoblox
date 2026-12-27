--!strict
-- The city the player is in (GDD 6, M3 wave C): its sky, the board in the lobby with what it takes to move on,
-- the bonuses that stay for good, and the move itself, which asks twice. Display only: the server decides
-- (RequestMove, RequestBonus).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local cityFolder = Shared:WaitForChild("city")
local City = require(cityFolder:WaitForChild("City") :: ModuleScript) :: any
local CityText = require(cityFolder:WaitForChild("CityText") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("cities") :: ModuleScript) :: any
local Stock = require(Shared:WaitForChild("studio"):WaitForChild("Stock") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local economy = require(Shared:WaitForChild("config"):WaitForChild("economy") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local world = script.Parent.Parent:WaitForChild("world")
local CameraAim = require(world:WaitForChild("CameraAim") :: ModuleScript) :: any
local CitySky = require(world:WaitForChild("CitySky") :: ModuleScript) :: any
local Curtain = require(ui:WaitForChild("Curtain") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local HudView = require(ui:WaitForChild("HudView") :: ModuleScript) :: any
local OwnPlot = require(world:WaitForChild("OwnPlot") :: ModuleScript) :: any
local Prompts = require(world:WaitForChild("Prompts") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local TITLE = "Your city"
local REACH = 9
local SKY_SECONDS = 2
local ANSWER_SECONDS = 6 -- for the server to answer
local SETTLE_SECONDS = 0.3 -- until the character and the new plot are there
local NEWS_SECONDS = 9

local CityController = {}

local shownCity: string? = nil -- whose sky is up
local wasReady: boolean? = nil
local moving = false
local answer: { ok: boolean, gained: number? }? = nil

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local function points(n: number): string
	return HudView.withCommas(n) .. " Brand Equity"
end

local render: () -> ()

-- Moving ---------------------------------------------------------------------------

local function move(cityId: string, request: (() -> ())?)
	if moving then
		return
	elseif WiringController.isHolding() then
		HudController.showMessage("Finish or drop the cable first.", "info")
		return
	elseif PlacementController.isPlacing() then
		HudController.showMessage("Put that down first.", "info")
		return
	end
	moving = true
	answer = nil
	local city = City.get(cityId)
	Panel.close()
	WiringController.leaveCloseUp()
	local state = StateController.get()
	Curtain.close(if state then City.get(state.city.id).name else "Here", city.name)
	if request then
		request()
	else
		remote("RequestMove"):FireServer(cityId)
	end
	local deadline = os.clock() + ANSWER_SECONDS
	while answer == nil and os.clock() < deadline do
		task.wait(0.05)
	end
	local result = answer
	if result and result.ok then
		task.wait(SETTLE_SECONDS)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			CameraAim.behind(root, 4)
		end
	end
	moving = false
	Curtain.open()
	if result and result.ok then
		HudController.showMessage(
			string.format("Welcome to %s! You earned %s.", city.name, points(result.gained or 0)),
			"success",
			NEWS_SECONDS
		)
		render() -- what the Brand Equity buys counts from here on
	elseif not result then
		HudController.showMessage("The move did not go through. Try again.", "error")
	end
end

-- The client that only this city has, and what they play.
local function ownRow(cityId: string, isHere: boolean): any?
	local own = City.own(cityId)
	if not own then
		return nil
	end
	return {
		text = "Only here: " .. own.displayName,
		model = UiModels.speaker(own.id),
		sub = string.format(
			if isHere
				then "They play the %s. The Music Store sells it to you as long as you live here."
				else "They play the %s, which the Music Store only sells to people who live there.",
			Stock.nameOf(City.sells(cityId) or "")
		),
	}
end

local function confirmTitle(city: any): string
	return "Move to " .. city.name .. "?"
end

-- `sure`: the player said yes once. The button that goes through with it is then somewhere else, so that a
-- double tap does not answer both questions.
local function confirm(cityId: string, sure: boolean)
	local state = StateController.get()
	if not state then
		return
	end
	local color = Theme.color
	local city, here = City.get(cityId), City.get(state.city.id)
	local there = table.clone(state.city) -- as it will be after the move
	there.moves += 1
	local ask: any = {
		text = "Leave " .. here.name .. " for good?",
		sub = "You cannot come back to these studios.",
		button = "Move",
		enabled = true,
		onClick = function()
			confirm(cityId, true)
		end,
		secondButton = "Stay",
		secondCalm = true,
		onSecond = render,
	}
	if sure then
		ask = {
			text = "Are you sure?",
			sub = "Everything under LOSE is gone the moment you move.",
			button = "Stay",
			enabled = true,
			onClick = render,
			secondButton = "Move",
			onSecond = function()
				move(cityId)
			end,
		}
	end
	-- The question and what is lost come first: on a phone the rest is below the edge.
	Panel.open(confirmTitle(city), {
		ask,
		{
			tag = { text = "LOSE", color = color.badInk, ink = color.text },
			text = "Studios, gear, cables, staff",
			sub = string.format(
				"Also %s Cash, %s reputation and your regulars. Clients who are here leave unpaid.",
				HudView.short(state.cash),
				HudView.withCommas(state.reputation)
			),
		},
		{
			tag = { text = "KEEP", color = color.accent, ink = color.ink },
			text = "Bonuses, band gear, Encore",
			sub = "Also your pedestals and your stage, the bands you met, and all you bought with Robux.",
		},
		{
			tag = { text = "GET", color = color.good, ink = color.ink },
			text = points(state.city.gain),
			sub = "For bonuses that stay for good. The more your clients paid here, the more you get.",
		},
		ownRow(cityId, false),
		{
			text = "You start with " .. HudView.short(
				economy.startingCash * City.scale(there) + City.startCash(there)
			) .. " Cash",
			sub = "And new land for your first studio. "
				.. (if City.scale(there) > City.scale(state.city)
					then string.format("Everything costs and pays %d times as much there. ", config.scale)
					else "")
				.. city.about,
		},
	})
end

-- The board ------------------------------------------------------------------------

local function moveRows(state: any): { any }
	local mine = state.city
	local rows = {}
	if not mine.ready then
		local only = if #mine.choices == 1 then City.get(mine.choices[1]) else nil
		return {
			{
				icon = "city",
				text = "Next: " .. (if only then only.name else "any city you like"),
				sub = "To move you need:\n" .. CityText.progress(mine.needs),
			},
		}
	end
	for _, cityId in mine.choices do
		local city = City.get(cityId)
		table.insert(rows, {
			text = "Move to " .. city.name,
			icon = "city",
			sub = "You earn " .. points(mine.gain) .. ".\n" .. city.about,
			button = "Look",
			enabled = true,
			onClick = function()
				confirm(cityId, false)
			end,
		})
	end
	return rows
end

local function bonusRow(state: any, bonus: any): any
	local mine = state.city
	local level = City.level(mine, bonus.id)
	local cost = City.nextCost(mine, bonus.id)
	local lines = {}
	if level > 0 then
		table.insert(lines, "Now: " .. CityText.effect(bonus.id, level, mine.moves))
	end
	if cost then
		table.insert(
			lines,
			(if level > 0 then "Next: " else "") .. CityText.effect(bonus.id, level + 1, mine.moves)
		)
	end
	return {
		text = string.format("%s %d/%d", bonus.name, level, City.MAX_LEVEL),
		icon = "bonus_" .. bonus.id,
		gain = CityText.gain(bonus.id, math.min(level + 1, City.MAX_LEVEL), mine.moves),
		sub = table.concat(lines, "\n"),
		button = if cost then cost .. " Equity" else nil,
		enabled = cost ~= nil and mine.equity >= cost,
		onClick = function()
			remote("RequestBonus"):FireServer(bonus.id)
		end,
	}
end

render = function()
	local state = StateController.get()
	if not state then
		return
	end
	local mine = state.city
	local here = City.get(mine.id)
	local about: { any } = { { text = "You are in " .. here.name, sub = here.about } }
	for _, row in moveRows(state) do
		table.insert(about, row)
	end
	local own = ownRow(mine.id, true)
	if own then
		table.insert(about, own)
	end
	local rows: { any } = {
		{
			text = points(mine.equity),
			icon = "brand",
			sub = if mine.moves == 0 and mine.equity == 0
				then "You earn it by moving to another city. It buys the bonuses below."
				else "It buys bonuses. They count at once and stay with you in every city.",
		},
	}
	local canBuy = false
	for _, bonus in config.bonuses do
		local row = bonusRow(state, bonus)
		canBuy = canBuy or row.enabled
		table.insert(rows, row)
	end
	-- What there is to do comes first: a phone shows three rows.
	local first = canBuy and not mine.ready
	for i, row in about do
		table.insert(rows, if first then #rows + 1 else i, row)
	end
	Panel.open(TITLE, rows)
end

local function dress(board: BasePart)
	Prompts.new(board, {
		object = TITLE,
		action = "Look",
		reach = REACH,
		offset = Vector2.new(0, -70), -- below the words, not over them
	}, render)
end

local function onState(state: any)
	local mine = state.city
	if mine.id ~= shownCity then
		CitySky.apply(City.get(mine.id).sky, if shownCity and not moving then SKY_SECONDS else 0)
		shownCity = mine.id
	end
	if mine.ready and wasReady == false then
		local only = if #mine.choices == 1 then City.get(mine.choices[1]).name else "another city"
		HudController.showMessage(
			string.format("You can move to %s now! Look at the board in your lobby.", only),
			"success",
			NEWS_SECONDS
		)
	end
	wasReady = mine.ready
	if Panel.isOpen(TITLE) then
		render()
	end
end

-- For the admin tools, which ask the server in their own way (AdminController).
function CityController.moveBy(cityId: string, request: () -> ())
	move(cityId, request)
end

function CityController.start()
	remote("ActionResult").OnClientEvent:Connect(function(action, ok, _, gained)
		if action == "move" then
			answer = { ok = ok == true, gained = if typeof(gained) == "number" then gained else nil }
		end
	end)
	StateController.onChanged(onState)
	OwnPlot.watch("CityBoard", dress)
end

return CityController
