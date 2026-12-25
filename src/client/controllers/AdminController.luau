--!strict
-- The admin tools on the screen of an admin (D53): a key with a crown, a list of everything there is to try, and
-- flying. Without `admin` in the player's state there is no key and no list; the server decides every request
-- anyway (AdminService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local bandConfig = require(Shared:WaitForChild("config"):WaitForChild("bands") :: ModuleScript) :: any
local cities = require(Shared:WaitForChild("config"):WaitForChild("cities") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("admin") :: ModuleScript) :: any
local robuxConfig = require(Shared:WaitForChild("config"):WaitForChild("robux") :: ModuleScript) :: any

local Flight =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("Flight") :: ModuleScript) :: any
local CityController = require(script.Parent:WaitForChild("CityController") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local HudView =
	require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("HudView") :: ModuleScript) :: any
local MoveController = require(script.Parent:WaitForChild("MoveController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local TITLE = "Admin"
local FLY_KEY = Enum.KeyCode.F

-- What the message says once a command is done; the others say "Done."
local DONE: { [string]: string } = {
	unlimited = "Your wallet changed.",
	room = "The next room is open.",
	rooms = "All rooms are open.",
	furnish = "Every room has the gear for its client.",
	cables = "You own every cable.",
	crew = "Everybody works for you, at the top level.",
	client = "The next client is on the way.",
	band = "A special band is on the way.",
	wire = "All cables are in.",
	finish = "The sessions are over.",
	home = "Everybody went home.",
	quests = "Every quest can be claimed.",
	newQuests = "New quests are up.",
	collect = "You own a piece of every special band.",
	ready = "You can leave for the next city.",
	tutorial = "The tutorial is over.",
}

local AdminController = {}

local page = "main"
local speed = 1
local render: () -> ()

local function ask(command: string, value: any?)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("RequestAdmin") :: RemoteEvent
	remote:FireServer(command, value)
end

local function isAdmin(): boolean
	local state = StateController.get()
	return state ~= nil and state.admin ~= nil
end

local function toggleFlight()
	if Flight.isOn() then
		Flight.stop()
		HudController.showMessage("Back on your feet.", "info")
	elseif Flight.start(Players.LocalPlayer.Character) then
		HudController.showMessage(
			if UserInputService.KeyboardEnabled
				then "Flying. Space goes up, Q down, Shift is fast, F lands."
				else "Flying. Look up or down to climb and sink.",
			"info",
			6
		)
	end
end

local function row(icon: string, text: string, sub: string, button: string, onClick: () -> ()): any
	return { icon = icon, text = text, sub = sub, button = button, enabled = true, onClick = onClick }
end

-- A row that sends one command.
local function send(
	icon: string,
	text: string,
	sub: string,
	button: string,
	command: string,
	value: any?
): any
	return row(icon, text, sub, button, function()
		ask(command, value)
	end)
end

-- Two amounts of the same thing.
local function amounts(icon: string, text: string, sub: string, command: string, list: { number }): any
	local r = send(icon, text, sub, "+" .. HudView.short(list[2]), command, list[2])
	r.secondButton = "+" .. HudView.short(list[1])
	r.secondCalm = true
	r.onSecond = function()
		ask(command, list[1])
	end
	return r
end

local function open(name: string): () -> ()
	return function()
		page = name
		render()
	end
end

local pages: { [string]: (state: any) -> { any } } = {}

function pages.main(state: any): { any }
	return {
		row(
			"fly",
			"Fly",
			"Through walls too. " .. (if UserInputService.KeyboardEnabled then "F does the same." else ""),
			if Flight.isOn() then "Land" else "Fly",
			function()
				Panel.close()
				toggleFlight()
			end
		),
		row("walk", "Walking speed", "Now " .. speed .. " times as fast.", "Change", function()
			local at = table.find(config.speeds, speed) or 1
			speed = config.speeds[at % #config.speeds + 1]
			MoveController.setBoost(speed)
			render()
		end),
		send(
			"cash",
			"Unlimited Cash",
			if state.admin.unlimited
				then "On. Your own Cash comes back when you turn it off."
				else "The wallet is full after every purchase.",
			if state.admin.unlimited then "Turn off" else "Turn on",
			"unlimited"
		),
		row("cash", "Cash, reputation, Brand Equity", "Add as much as you like.", "Open", open("money")),
		row("home", "Rooms, gear and staff", "Open rooms, fill them, hire everybody.", "Open", open("rooms")),
		row(
			"mic",
			"Clients and special bands",
			"Call them, wire for them, end sessions.",
			"Open",
			open("clients")
		),
		row(
			"quest",
			"Quests, cities and collection",
			"Finish quests, travel, collect.",
			"Open",
			open("progress")
		),
		row(
			"shop",
			"Passes and products",
			"Try what is sold for Robux. Nothing is bought.",
			"Open",
			open("robux")
		),
		row("alert", "Start over", "Skip the tutorial, or make your save a new one.", "Open", open("save")),
	}
end

function pages.money(): { any }
	return {
		amounts("cash", "Cash", "Into your wallet", "cash", config.cash),
		amounts("reputation", "Reputation", "Opens gear, rooms and clients", "reputation", config.reputation),
		send(
			"brand",
			"Brand Equity",
			"Pays for bonuses that stay",
			"+" .. config.equity,
			"equity",
			config.equity
		),
	}
end

function pages.rooms(): { any }
	return {
		send("home", "Next room", "Opens one more studio", "Open", "room"),
		send("home", "All rooms", "Opens all five studios", "Open", "rooms"),
		send("gear", "Fill the rooms", "Places the gear every open room needs", "Fill", "furnish"),
		send("wire", "All cables", "Basic and premium, of every kind", "Get", "cables"),
		send("bonus_crew", "Whole staff", "Hired and at the top level", "Hire", "crew"),
	}
end

function pages.clients(): { any }
	local rows = {
		send("clients", "Next client", "Comes at once if the line has room", "Call", "client"),
		send("wire", "Wire everything", "For every client who waits in a studio", "Wire", "wire"),
		send("clock", "End sessions", "Whoever plays is done and pays", "End", "finish"),
		send("close", "Send everybody home", "Without paying", "Send", "home"),
	}
	for _, grade in bandConfig.grades do
		local r = send("band", "Special band", grade.when, "Call", "band", grade.id)
		r.tag = Panel.gradeTag(grade)
		table.insert(rows, r)
	end
	return rows
end

function pages.progress(state: any): { any }
	local rows = {
		send("quest", "Finish all quests", "Then claim them under Quests", "Finish", "quests"),
		send("quest", "New quests", "Hands out others", "Deal", "newQuests"),
		send(
			"style_rock",
			"Band gear",
			"One piece of each of the " .. #Bands.list .. " bands",
			"Get",
			"collect"
		),
		send(
			"check",
			"Ready to move",
			"Studios, reputation and sessions for the next city",
			"Do it",
			"ready"
		),
	}
	for _, city in cities.list do
		if city.id ~= state.city.id then
			table.insert(
				rows,
				row(
					"city",
					"Move to " .. city.name,
					"Now. You start over there, as every move does.",
					"Move",
					function()
						CityController.moveBy(city.id, function()
							ask("city", city.id)
						end)
					end
				)
			)
		end
	end
	return rows
end

function pages.robux(state: any): { any }
	local rows = {}
	for _, pass in robuxConfig.passes do
		local on = state.admin.passes[pass.key]
		table.insert(
			rows,
			send(pass.art, pass.name, pass.about, if on then "Turn off" else "Turn on", "pass", pass.key)
		)
	end
	for _, product in robuxConfig.products do
		local about = if product.cash
			then HudView.short(product.cash * state.moneyScale) .. " Cash. " .. product.about
			else product.about
		table.insert(
			rows,
			send(
				if product.case then "cases" else product.art,
				product.name,
				about,
				"Get",
				"product",
				product.key
			)
		)
	end
	return rows
end

function pages.save(): { any }
	return {
		send("check", "Skip the tutorial", "First gear placed, first session done", "Skip", "tutorial"),
		row(
			"alert",
			"Delete this save",
			"Everything is gone for good. You have to join again.",
			"Delete",
			open("sure")
		),
	}
end

function pages.sure(): { any }
	return {
		row("home", "Keep my save", "Nothing happens.", "Keep it", open("main")),
		send("alert", "Delete it for good", "This cannot be undone.", "Delete", "reset", "yes"),
	}
end

render = function()
	local state = StateController.get()
	if not (state and state.admin) then
		return
	end
	local rows = pages[page](state)
	if page ~= "main" then
		table.insert(rows, 1, row("turn", "Back", "To all tools", "Back", open("main")))
	end
	Panel.open(TITLE, rows)
end

function AdminController.start()
	HudController.onAdmin(function()
		if Panel.isOpen(TITLE) then
			Panel.close()
			return
		end
		page = "main"
		render()
	end)
	StateController.onChanged(function(state)
		HudController.setAdmin(state.admin ~= nil)
		if Panel.isOpen(TITLE) then
			render()
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == FLY_KEY and not processed and isAdmin() then
			toggleFlight()
		end
	end)
	local results = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionResult") :: RemoteEvent
	results.OnClientEvent:Connect(function(action, ok, _, command)
		-- A pass or a product says thank you by itself (RobuxController).
		if action == "admin" and ok and command ~= "pass" and command ~= "product" then
			HudController.showMessage(DONE[tostring(command)] or "Done.", "success")
		end
	end)
end

return AdminController
