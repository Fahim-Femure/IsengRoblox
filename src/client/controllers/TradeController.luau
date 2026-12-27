--!strict
-- Trading with another player on screen (GDD 16.3): the list of who is here, the question whether one wants to, and the
-- table. Display only: every tap asks the server (RequestTrade), and what comes back is drawn (TradeState). Opened at the
-- Trading Post and from the collection.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("trade") :: ModuleScript) :: any
local messages = require(Shared:WaitForChild("config"):WaitForChild("messages") :: ModuleScript) :: any

local client = script.Parent.Parent
local BandGearController = require(script.Parent:WaitForChild("BandGearController") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local Prompts = require(client:WaitForChild("world"):WaitForChild("Prompts") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local TradeView = require(client:WaitForChild("ui"):WaitForChild("TradeView") :: ModuleScript) :: any
local Windows = require(client:WaitForChild("ui"):WaitForChild("Windows") :: ModuleScript) :: any

local TITLE = "Trade band gear"
local REACH = 13 -- studs to the desk at the Trading Post
local NEWS_SECONDS = 8

local TradeController = {}

local state: any = nil -- as the server sent it last
local readyAt = 0 -- local clock time from which the last yes counts
local setWait: ((seconds: number) -> ())? = nil
local watching = false -- the server sends the list of players
local shownInvite: number? = nil -- user id of who is asking on the card
local shownSpare = "" -- the pieces beside the table as they are drawn

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local function ask(...: any)
	remote("RequestTrade"):FireServer(...)
end

local function watch(on: boolean)
	if watching ~= on then
		watching = on
		ask("watch", on)
	end
end

function TradeController.textOf(code: string, name: string?): string
	local text = messages.trade[code] or messages.trade.OTHER
	return (string.gsub(text, "%%s", function()
		return name or "They"
	end))
end

-- The list of players ----------------------------------------------------------------------

-- The rows of the list, from what the server said.
function TradeController.rows(now: any): { any }
	local rows: { any } = {}
	if now.problem then
		local text = TradeController.textOf(now.problem)
		if now.problem == "TRADE_NEW" then
			text = string.format("Trading opens in %d more minutes of play.", now.minutes)
		end
		table.insert(rows, { icon = "trade", text = "Not yet", sub = text })
	else
		table.insert(rows, {
			icon = "trade",
			text = "Swap band gear, or buy and sell it",
			sub = string.format(
				"Pick a player. You have %d of %d trades left today.",
				now.tradesLeft,
				config.perDay
			),
		})
	end
	local players = now.players or {}
	for _, other in players do
		local waiting = now.asked ~= nil and now.asked.id == other.id
		table.insert(rows, {
			icon = "clients",
			text = other.name,
			sub = if waiting
				then "Waiting for an answer"
				elseif other.free then "Can trade"
				else "Can't trade right now",
			button = if waiting then "Asked" else "Ask",
			enabled = other.free and not waiting and now.problem == nil,
			onClick = function()
				ask("invite", other.id)
			end,
			secondButton = if waiting then "Cancel" else nil,
			onSecond = function()
				ask("leave")
			end,
		})
	end
	if #players == 0 then
		table.insert(rows, {
			text = "Nobody else is here",
			sub = "Ask a friend to join you on this server.",
		})
	end
	return rows
end

local function renderList()
	if state then
		Panel.open(TITLE, TradeController.rows(state), function()
			watch(false)
		end)
	end
end

function TradeController.open()
	if state and state.seat then
		return
	end
	state = state or { problem = "TRADE_LATER", tradesLeft = config.perDay, minutes = 0 }
	renderList() -- at once, with what is known; the players follow
	watch(true)
end

-- The table --------------------------------------------------------------------------------

local function spareOf(seat: any): { any }
	local onTable: { [string]: boolean } = {}
	for _, piece in seat.mine.items do
		onTable[piece.key] = true
	end
	local player = StateController.get()
	local spare = {}
	for _, piece in if player then player.collection else {} do
		if not onTable[piece.key] then
			table.insert(spare, piece)
		end
	end
	return spare
end

local function keysOf(pieces: { any }): string
	local keys = {}
	for _, piece in pieces do
		table.insert(keys, piece.key)
	end
	return table.concat(keys, " ")
end

local calls = {
	piece = function(key: string, on: boolean)
		ask("piece", key, on)
	end,
	cash = function(amount: number)
		ask("cash", amount)
	end,
	ready = function(on: boolean)
		ask("ready", on)
	end,
	sure = function()
		ask("sure")
	end,
	leave = function()
		ask("leave")
	end,
}

local function renderSeat()
	local gui = HudController.gui()
	local seat = state and state.seat
	if not (seat and seat.mine and seat.theirs) then
		TradeView.close(gui)
		setWait = nil
		return
	end
	Windows.opening("Trade")
	watch(false)
	local spare = spareOf(seat)
	shownSpare = keysOf(spare)
	local _, wait = TradeView.open(gui, {
		name = seat.name,
		phase = seat.phase,
		mine = seat.mine,
		theirs = seat.theirs,
		spare = spare,
	}, calls)
	setWait = wait
	wait(math.max(0, readyAt - os.clock()))
end

local function renderInvite()
	local gui = HudController.gui()
	local invite = state and state.invite
	if not invite then
		TradeView.closeInvite(gui)
		shownInvite = nil
	elseif shownInvite ~= invite.id then
		shownInvite = invite.id
		TradeView.invite(gui, invite.name, invite.seconds, config.inviteSeconds, function(yes: boolean)
			ask("answer", yes)
		end)
	end
end

local function onState(new: any)
	if typeof(new) ~= "table" then
		return
	end
	state = new
	readyAt = if new.seat then os.clock() + new.seat.wait else 0
	renderInvite()
	renderSeat()
	if not new.seat and watching then
		if Panel.isOpen(TITLE) then
			renderList()
		else
			watch(false) -- another window took its place
		end
	end
end

local function onResult(ok: boolean, code: any, detail: any)
	if ok and typeof(detail) == "table" then
		local best = nil
		for _, item in detail.items do
			local grade = Bands.gradeOf(item.band)
			if grade and (not best or grade.price > best.price) then
				best = grade
			end
		end
		HudController.showMessage(
			"Traded! You got " .. TradeView.goodsText(detail.items, detail.cash) .. ".",
			"success",
			NEWS_SECONDS,
			if best then { face = Color3.fromHex(best.color), ink = Color3.fromHex(best.ink) } else nil,
			"trade"
		)
	elseif typeof(code) == "string" then
		HudController.showMessage(
			TradeController.textOf(code, if typeof(detail) == "string" then detail else nil),
			if code == "TRADE_NO" or code == "TRADE_LEFT" or code == "TRADE_UNDONE" then "info" else "error"
		)
	end
end

-- "Press E" at the desk of the Trading Post (server/lib/TradingPost).
local function findDesk()
	local post = Workspace:WaitForChild("Town"):WaitForChild("TradingPost")
	local function dress(inst: Instance)
		if inst.Name == "TradeDesk" and inst:IsA("BasePart") then
			Prompts.new(
				inst,
				{ object = "Trading Post", action = "Trade", reach = REACH },
				TradeController.open
			)
		end
	end
	post.ChildAdded:Connect(dress)
	for _, inst in post:GetChildren() do
		dress(inst)
	end
end

function TradeController.start()
	BandGearController.onTrade(TradeController.open)
	remote("TradeState").OnClientEvent:Connect(onState)
	remote("ActionResult").OnClientEvent:Connect(function(action, ok, code, detail)
		if action == "trade" then
			onResult(ok, code, detail)
		end
	end)
	StateController.onChanged(function()
		-- Cash changes all the time, and a key that is drawn again under a finger misses its tap.
		local seat = state and state.seat
		if seat and seat.mine and keysOf(spareOf(seat)) ~= shownSpare then
			renderSeat()
		end
	end)
	task.spawn(findDesk)
	local last = 0
	RunService.Heartbeat:Connect(function()
		local wait = setWait
		if wait and os.clock() - last > 0.2 then
			last = os.clock()
			wait(math.max(0, readyAt - os.clock()))
		end
	end)
end

return TradeController
