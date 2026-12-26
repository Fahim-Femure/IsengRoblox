--!strict
-- Trading between two players of this server (GDD 16.3, D13): who may, who asks whom, the table they sit at, and the
-- transfer. The rules are in trade/Offers and trade/Swap; a screen only asks, and gets back what it may show.
--
-- The transfer: take from both, wait until both saves say so in the data store, decide once (lib/TradeBook), hand over.
-- Whatever breaks on the way, each save still says what is held for which trade, and the next server that loads it asks
-- the book what became of it (`settle`). So a piece is never there twice, and never gone.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(Shared:WaitForChild("game"):WaitForChild("Actions") :: ModuleScript) :: any
local Collection =
	require(Shared:WaitForChild("collection"):WaitForChild("Collection") :: ModuleScript) :: any
local Money = require(Shared:WaitForChild("economy"):WaitForChild("Money") :: ModuleScript) :: any
local Offers = require(Shared:WaitForChild("trade"):WaitForChild("Offers") :: ModuleScript) :: any
local Swap = require(Shared:WaitForChild("trade"):WaitForChild("Swap") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("trade") :: ModuleScript) :: any

local lib = script.Parent.Parent:WaitForChild("lib")
local Guard = require(lib:WaitForChild("Guard") :: ModuleScript) :: any
local Net = require(lib:WaitForChild("Net") :: ModuleScript) :: any
local Policy = require(lib:WaitForChild("Policy") :: ModuleScript) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local TradeBook = require(lib:WaitForChild("TradeBook") :: ModuleScript) :: any
local AdminService = require(script.Parent:WaitForChild("AdminService") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local STORE_NAME = "Trades_v1" -- one entry per trade: what was decided, who gave what
local SAVE_SECONDS = 60 -- how long both saves may take before everybody gets their things back
local ASK_SECONDS, ASK_SLOWEST = 2, 30 -- between two questions to the book while it does not answer
local LOWEST_ID, HIGHEST_ID = -1000, 2 ^ 53 -- user ids; below zero in a test with several players in Studio

type Invite = { from: Player, to: Player, untilTime: number }
type Seat = { offers: any, players: { Player } }

local TradeService = {}

local book: any
local inStudio = RunService:IsStudio()
local allowed: { [Player]: "yes" | "no" | "unknown" } = {}
local asking: { [Player]: boolean } = {} -- Roblox is being asked about them
local seats: { [Player]: Seat } = {}
local invites: { [Player]: Invite } = {} -- by who is asked
local asked: { [Player]: Invite } = {} -- the same, by who asks
local notBefore: { [Player]: { [Player]: number } } = {} -- who asked whom, and when they may again
local watching: { [Player]: boolean } = {} -- has the list of players open

-- What the screens show ----------------------------------------------------------------

-- Why this player cannot trade at all, nil if they can.
local function problemOf(player: Player): string?
	local data = SaveService.get(player)
	if not (data and PlotService.hasPlot(player)) then
		return "TRADE_LATER"
	elseif allowed[player] ~= "yes" then
		return if allowed[player] == "no" then "TRADE_BLOCKED" else "TRADE_LATER"
	elseif data.stats.seconds < config.minSeconds and not AdminService.isAdmin(player) then
		return "TRADE_NEW"
	elseif AdminService.isUnlimited(player) and not inStudio then
		return "TRADE_ADMIN"
	elseif Swap.isBusy(data) then
		return "TRADE_SAVING"
	elseif Swap.tradesLeft(data, os.time()) == 0 then
		return "TRADE_DAY"
	end
	return nil
end

local function optionsNow(): any
	return { bound = inStudio }
end

-- The Cash each side can put in as things are on the table now.
local function mostOf(seat: Seat, a: any, b: any): { number }
	local sides = seat.offers.sides
	return {
		Swap.mostCash(a, b, sides[2].items, os.time()),
		Swap.mostCash(b, a, sides[1].items, os.time()),
	}
end

local function sideFor(seat: Seat, i: number, datas: { any }): any
	local side, mine, other = seat.offers.sides[i], datas[i], datas[3 - i]
	local items = {}
	for _, key in side.items do
		local item = mine.collection.items[key]
		if item then
			table.insert(items, { key = key, band = item.band, serial = item.serial })
		end
	end
	return {
		items = items,
		cash = side.cash,
		ready = side.ready,
		sure = side.sure,
		most = mostOf(seat, datas[1], datas[2])[i],
		-- What the pieces across the table are worth, in the Cash of who gives them.
		fair = Swap.worth(other, seat.offers.sides[3 - i].items),
	}
end

local function push(player: Player)
	local data = SaveService.get(player)
	if not data then
		return
	end
	local now = os.clock()
	local state: any = {
		problem = problemOf(player),
		tradesLeft = Swap.tradesLeft(data, os.time()),
		minutes = math.max(0, math.ceil((config.minSeconds - data.stats.seconds) / 60)),
	}
	local invite, out, seat = invites[player], asked[player], seats[player]
	if invite then
		state.invite = {
			id = invite.from.UserId,
			name = invite.from.DisplayName,
			seconds = math.max(0, invite.untilTime - now),
		}
	end
	if out then
		state.asked =
			{ id = out.to.UserId, name = out.to.DisplayName, seconds = math.max(0, out.untilTime - now) }
	end
	if seat then
		local i = table.find(seat.players, player) :: number
		local datas = { SaveService.get(seat.players[1]), SaveService.get(seat.players[2]) }
		local other = seat.players[3 - i]
		state.seat = {
			id = other.UserId,
			name = other.DisplayName,
			phase = seat.offers.phase,
			wait = Offers.secondsToWait(seat.offers, now),
		}
		if datas[1] and datas[2] then
			state.seat.mine, state.seat.theirs = sideFor(seat, i, datas), sideFor(seat, 3 - i, datas)
		end
	elseif watching[player] then
		-- Why somebody else cannot trade is nobody's business.
		state.players = {}
		for _, other in Players:GetPlayers() do
			if other ~= player then
				table.insert(state.players, {
					id = other.UserId,
					name = other.DisplayName,
					free = problemOf(other) == nil and seats[other] == nil,
				})
			end
		end
	end
	Net.remote("TradeState"):FireClient(player, state)
end

local function pushWatchers()
	for player in watching do
		if not seats[player] then
			push(player)
		end
	end
end

local function answer(player: Player, ok: boolean, code: string?, detail: any?)
	Net.remote("ActionResult"):FireClient(player, "trade", ok, code, detail)
end

-- Asking each other ----------------------------------------------------------------------

local function drop(invite: Invite?)
	if invite then
		if invites[invite.to] == invite then
			invites[invite.to] = nil
			push(invite.to)
		end
		if asked[invite.from] == invite then
			asked[invite.from] = nil
			push(invite.from)
		end
	end
end

local function sitDown(a: Player, b: Player)
	for _, player in { a, b } do
		drop(invites[player])
		drop(asked[player])
	end
	local seat: Seat = { offers = Offers.new(), players = { a, b } }
	seats[a], seats[b] = seat, seat
	push(a)
	push(b)
	pushWatchers()
end

local function standUp(seat: Seat)
	for _, player in seat.players do
		if seats[player] == seat then
			seats[player] = nil
			push(player)
		end
	end
	pushWatchers()
end

local function onInvite(player: Player, value: unknown)
	local userId = Guard.int(value, LOWEST_ID, HIGHEST_ID)
	local other = if userId then Players:GetPlayerByUserId(userId) else nil
	if not other or other == player or seats[player] then
		return
	end
	local problem = problemOf(player)
	if problem then
		answer(player, false, problem)
		return
	end
	local theirs = invites[player]
	if theirs and theirs.from == other then
		sitDown(other, player) -- both want to
		return
	elseif problemOf(other) or seats[other] or invites[other] then
		answer(player, false, "TRADE_BUSY")
		return
	end
	local now = os.clock()
	local times = notBefore[player] or {}
	notBefore[player] = times
	if (times[other] or 0) > now then
		answer(player, false, "TRADE_ASKED")
		return
	end
	drop(asked[player]) -- one at a time
	local invite: Invite = { from = player, to = other, untilTime = now + config.inviteSeconds }
	invites[other], asked[player] = invite, invite
	times[other] = now + config.askAgainSeconds
	push(other)
	push(player)
	task.delay(config.inviteSeconds, function()
		if invites[other] == invite then
			drop(invite)
			answer(player, false, "TRADE_NO", other.DisplayName)
		end
	end)
end

local function onAnswer(player: Player, yes: unknown)
	local invite = invites[player]
	if not invite or typeof(yes) ~= "boolean" then
		return
	elseif not yes then
		drop(invite)
		answer(invite.from, false, "TRADE_NO", player.DisplayName)
		return
	end
	local problem = problemOf(player)
	if problem or problemOf(invite.from) or seats[invite.from] or seats[player] then
		drop(invite)
		answer(player, false, problem or "TRADE_BUSY")
		return
	end
	sitDown(invite.from, player)
end

-- The same reason for the one it is about, side `side`, and for who sits across from them.
local function whose(code: string, side: number?, i: number): string
	return if side and side ~= i then code .. "_THEM" else code
end

-- The transfer ---------------------------------------------------------------------------

-- Asks the book until it answers, or until nobody waits for it any more.
local function decide(
	id: string,
	wish: string,
	waits: () -> boolean,
	record: any?,
	users: { number }?
): string?
	local pause = ASK_SECONDS
	while true do
		local verdict, err = TradeBook.decide(book, id, wish, record, users)
		if verdict then
			return verdict
		end
		warn("[TradeService] " .. tostring(err))
		task.wait(pause)
		pause = math.min(pause * 2, ASK_SLOWEST)
		if not waits() then
			return nil
		end
	end
end

-- Whether the data store has the save that says what is held for this trade. Yields.
local function isStored(player: Player, data: any, id: string): boolean
	local stop = os.clock() + SAVE_SECONDS
	while true do
		local saved = SaveService.lastSaved(player)
		if saved and saved.trades and saved.trades.held[id] then
			return true
		elseif SaveService.get(player) ~= data or os.clock() > stop then
			return false
		end
		SaveService.saveAsync(player)
	end
end

local function keysOf(goods: any): { string }
	local keys = {}
	for _, item in goods.items do
		table.insert(keys, Collection.keyOf(item.band, item.serial))
	end
	return keys
end

-- Does in this save what was decided, and says so. Never yields before the save is right.
local function apply(player: Player, data: any, id: string, verdict: string)
	if SaveService.get(player) ~= data then
		return -- their next server does it
	end
	local done = verdict == "done"
	local held = if done then Swap.finish(data, id, os.time()) else Swap.undo(data, id)
	if not held then
		return
	end
	-- On show at once if there is room, like a piece that was bought.
	for _, key in keysOf(if done then held.get else held.give) do
		Actions.display(data, key, nil)
	end
	if done then
		if held.give.cash > 0 then
			EconomyService.logCash(player, true, held.give.cash, data.cash, "Trade", "Piece")
		end
		if held.get.cash > 0 then
			EconomyService.logCash(player, false, held.get.cash, data.cash, "Trade", "Piece")
		end
	end
	SaveService.save(player)
	PlotService.refreshDisplays(player)
	EconomyService.push(player)
	push(player)
	answer(player, done, if done then nil else "TRADE_UNDONE", held.get)
end

local function carryOut(seat: Seat)
	local a, b = seat.players[1], seat.players[2]
	local datas = { SaveService.get(a), SaveService.get(b) }
	local sides = seat.offers.sides
	local id = (string.gsub(HttpService:GenerateGUID(false), "%W", ""))
	local begun, err, side = false, "TRADE_LEFT", nil
	if datas[1] and datas[2] then
		begun, err, side = Swap.begin(
			datas[1],
			datas[2],
			id,
			{ a.UserId, b.UserId },
			sides[1],
			sides[2],
			os.time(),
			optionsNow()
		)
	end
	if not begun then
		Offers.reopen(seat.offers)
		for i, player in seat.players do
			answer(player, false, whose(err, side, i))
			push(player)
		end
		return
	end
	local held = { datas[1].trades.held[id], datas[2].trades.held[id] }
	for _, player in seat.players do
		PlotService.refreshDisplays(player)
		EconomyService.push(player)
		push(player)
	end

	local stored: { [number]: boolean } = {}
	for i, player in seat.players do
		task.spawn(function()
			stored[i] = isStored(player, datas[i], id)
		end)
	end
	while (stored[1] == nil and stored[2] ~= false) or (stored[2] == nil and stored[1] ~= false) do
		task.wait(0.1)
	end

	local verdict: string? = "undone"
	if stored[1] and stored[2] then
		verdict = decide(id, "done", function()
			return SaveService.get(a) == datas[1] or SaveService.get(b) == datas[2]
		end, {
			at = held[1].at,
			a = a.UserId,
			b = b.UserId,
			aGave = { items = keysOf(held[1].give), cash = held[1].give.cash },
			bGave = { items = keysOf(held[2].give), cash = held[2].give.cash },
		}, { a.UserId, b.UserId })
	end
	-- Without "done" ever asked for, nobody can have written it, and nobody will: giving back is safe without the book.
	if verdict then
		for i, player in seat.players do
			apply(player, datas[i], id, verdict)
		end
	end
	standUp(seat)
end

-- What a save that just loaded still holds from a trade that was cut off.
local function settle(player: Player, data: any)
	for id in table.clone(data.trades.held) do
		local verdict = decide(id, "undone", function()
			return SaveService.get(player) == data
		end)
		if verdict then
			apply(player, data, id, verdict)
		end
	end
end

-- At the table -----------------------------------------------------------------------------

-- Brings Cash that is too much now down to the limit. Returns whether there was any.
local function limit(seat: Seat): boolean
	local a, b = SaveService.get(seat.players[1]), SaveService.get(seat.players[2])
	return a ~= nil and b ~= nil and Offers.limit(seat.offers, mostOf(seat, a, b))
end

local function pushBoth(seat: Seat)
	for _, player in seat.players do
		push(player)
	end
end

local function onPiece(player: Player, seat: Seat, i: number, value: unknown, on: unknown)
	local key = Guard.id(value)
	local mine, theirs = SaveService.get(player), SaveService.get(seat.players[3 - i])
	if not (key and mine and theirs) or typeof(on) ~= "boolean" then
		return
	end
	local item = mine.collection.items[key]
	if on then
		local err = if not item
			then "NOT_OWNED"
			elseif item.bound and not inStudio then "TRADE_BOUND"
			elseif theirs.collection.items[key] then "TRADE_TWICE"
			else nil
		if err then
			answer(player, false, err)
			return
		end
	end
	if Offers.setItem(seat.offers, i, key, on) then
		limit(seat)
		pushBoth(seat)
	end
end

local function onCash(player: Player, seat: Seat, i: number, value: unknown)
	local cash = Guard.int(value, 0, Money.MOST)
	local a, b = SaveService.get(seat.players[1]), SaveService.get(seat.players[2])
	if not (cash and a and b) then
		return
	end
	if Offers.setCash(seat.offers, i, math.min(cash, mostOf(seat, a, b)[i])) then
		pushBoth(seat)
	else
		push(player) -- it asked for more than there can be
	end
end

-- Why what lies on the table cannot be traded, nil if it can.
local function problemAt(seat: Seat): (string?, number?)
	local a, b = SaveService.get(seat.players[1]), SaveService.get(seat.players[2])
	if not (a and b) then
		return "TRADE_LEFT", nil
	end
	for i, player in seat.players do
		local problem = problemOf(player)
		if problem then
			return problem, i
		end
	end
	return Swap.problem(a, b, seat.offers.sides[1], seat.offers.sides[2], os.time(), optionsNow())
end

local function onReady(player: Player, seat: Seat, i: number, on: unknown)
	if typeof(on) ~= "boolean" then
		return
	end
	if on then
		limit(seat)
		local problem, side = problemAt(seat)
		if problem then
			answer(player, false, whose(problem, side, i))
			pushBoth(seat)
			return
		end
	end
	if Offers.setReady(seat.offers, i, on, os.clock()) then
		pushBoth(seat)
	end
end

local function onSure(_player: Player, seat: Seat, i: number)
	if Offers.setSure(seat.offers, i, os.clock()) then
		pushBoth(seat)
		if seat.offers.phase == "saving" then
			carryOut(seat)
		end
	end
end

-- Leaves the table, unless the trade is on its way: that goes on without them.
local function leave(player: Player)
	local seat = seats[player]
	if not seat or seat.offers.phase == "saving" then
		return
	end
	standUp(seat)
	for _, other in seat.players do
		if other ~= player then
			answer(other, false, "TRADE_LEFT", player.DisplayName)
		end
	end
end

local function askRoblox(player: Player)
	if asking[player] or (allowed[player] or "unknown") ~= "unknown" then
		return
	end
	asking[player] = true
	-- The players of a test in Studio are nobody Roblox knows: it would take a minute to hear nothing.
	local verdict = if inStudio then "yes" else Policy.verdict(player, "IsPaidItemTradingAllowed", true)
	asking[player] = nil
	if not SaveService.get(player) then
		return
	end
	allowed[player] = verdict
	push(player)
	pushWatchers()
end

local atTable: { [string]: (player: Player, seat: Seat, i: number, a: unknown, b: unknown) -> () } = {
	piece = onPiece,
	cash = onCash,
	ready = onReady,
	sure = onSure,
}

local function onRequest(player: Player, wanted: unknown, a: unknown, b: unknown)
	if not RateLimit.allow(player, "RequestTrade", 8, 16) or not SaveService.get(player) then
		return
	end
	local action = Guard.id(wanted)
	local seat = seats[player]
	if action == "watch" then
		watching[player] = if a == true then true else nil
		if a == true then
			push(player)
			askRoblox(player)
		end
	elseif action == "invite" then
		if RateLimit.allow(player, "RequestTradeInvite", 0.5, 4) then
			onInvite(player, a)
		end
	elseif action == "answer" then
		onAnswer(player, a)
	elseif action == "leave" then
		drop(asked[player])
		leave(player)
	elseif action and seat and atTable[action] then
		atTable[action](player, seat, table.find(seat.players, player) :: number, a, b)
	end
end

function TradeService.init()
	Net.remote("TradeState")
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	book = TradeBook.new(if ok then store else nil, inStudio)
	SaveService.onLoaded(function(player, data)
		allowed[player] = "unknown"
		task.spawn(askRoblox, player)
		settle(player, data)
	end)
	SaveService.onRemoving(function(player)
		drop(invites[player])
		drop(asked[player])
		leave(player)
		seats[player] = nil
		watching[player] = nil
		allowed[player] = nil
		notBefore[player] = nil
		for _, times in notBefore do
			times[player] = nil
		end
		task.defer(pushWatchers)
	end)
	PlotService.onClaimed(function(player)
		push(player)
		pushWatchers()
	end)
	-- What somebody can pay changes while they sit there.
	EconomyService.onPushed(function(player)
		local seat = seats[player]
		if seat and seat.offers.phase == "offer" and limit(seat) then
			pushBoth(seat)
		end
	end)
end

function TradeService.start()
	Net.remote("RequestTrade").OnServerEvent:Connect(onRequest)
end

return TradeService
