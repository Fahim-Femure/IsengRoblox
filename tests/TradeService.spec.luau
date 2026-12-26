-- Trades on the real services and the real ProfileStore (GDD 16.3): players who leave, servers that die, a data store that
-- fails or whose answer gets lost, at any moment. After every single write to the data store, what it holds is counted:
-- every piece belongs to exactly one player, and no Cash came or went.
local task = require("@lune/task")

local Actions = require("../src/shared/game/Actions")
local Collection = require("../src/shared/collection/Collection")
local Guard = require("../src/server/lib/Guard")
local Money = require("../src/shared/economy/Money")
local Offers = require("../src/shared/trade/Offers")
local SaveWorld = require("./lib/SaveWorld")
local Swap = require("../src/shared/trade/Swap")
local TradeBook = require("../src/server/lib/TradeBook")
local config = require("../src/shared/config/trade")

local ANA, BEN, CLEO = 1, 2, 3
local RARE, OTHER_RARE, LEGENDARY = "tin_basilisk", "brine_fins", "copper_howl"
local CASH = 100000

-- What everybody has before the first trade.
local START = {
	[ANA] = { { RARE, 1 }, { RARE, 2 } },
	[BEN] = { { LEGENDARY, 9 }, { OTHER_RARE, 4 } },
	[CLEO] = { { OTHER_RARE, 5 } },
}

local function first(userId, n)
	local piece = START[userId][n or 1]
	return Collection.keyOf(piece[1], piece[2])
end

-- A server where people trade. `options`: allowed(player), admin.
local function market(world, jobId, options)
	options = options or {}
	local server = world.server(jobId)
	local m = { server = server, state = {}, answers = {}, cashLog = {} }
	local handler, pushed = nil, {}
	server.lib("Policy", {
		PolicyService = {
			GetPolicyInfoForPlayerAsync = function(_, player)
				if options.allowed then
					return options.allowed(player)
				end
				return { IsPaidItemTradingAllowed = true, ArePaidRandomItemsRestricted = false }
			end,
		},
	})
	m.service = server.service("TradeService", {
		Actions = Actions,
		Collection = Collection,
		Money = Money,
		Offers = Offers,
		Swap = Swap,
		trade = config,
		Guard = Guard,
		TradeBook = TradeBook,
		Net = {
			remote = function(name)
				return {
					OnServerEvent = {
						Connect = function(_, callback)
							handler = callback
						end,
					},
					FireClient = function(_, player, a, ok, code, detail)
						if name == "TradeState" then
							m.state[player.UserId] = a
						else
							table.insert(
								m.answers,
								{ userId = player.UserId, ok = ok, code = code, detail = detail }
							)
						end
					end,
				}
			end,
		},
		RateLimit = {
			allow = function()
				return true
			end,
		},
		AdminService = {
			isAdmin = function()
				return options.admin == true
			end,
			isUnlimited = function(player)
				return options.unlimited == player.UserId
			end,
		},
		EconomyService = {
			onPushed = function(callback)
				table.insert(pushed, callback)
			end,
			push = function(player)
				for _, callback in pushed do
					callback(player)
				end
			end,
			logCash = function(player, spent, amount)
				table.insert(m.cashLog, { userId = player.UserId, spent = spent, amount = amount })
			end,
		},
		PlotService = {
			hasPlot = function()
				return true
			end,
			onClaimed = function() end,
			refreshDisplays = function() end,
		},
		SaveService = server.SaveService,
	}, {})
	function m.ask(player, ...)
		task.spawn(handler, player, ...)
	end
	-- Comes in with what they start with, or with what they had.
	function m.join(userId)
		local player = server.join(userId)
		local data = server.load(player, 200)
		if data and data.stats.seconds == 0 then
			data.stats.seconds = config.minSeconds
			data.cash = CASH
			for _, piece in START[userId] do
				assert(Collection.add(data.collection, piece[1], piece[2], 1))
			end
			server.SaveService.saveAsync(player)
		end
		m.ask(player, "watch", true) -- a look at how things are now
		m.ask(player, "watch", false)
		SaveWorld.waitFor(function()
			local state = m.state[userId]
			return state ~= nil and state.problem ~= "TRADE_LATER"
		end, 20)
		return player, data
	end
	function m.lastCode(userId)
		local code = nil
		for _, entry in m.answers do
			code = if entry.userId == userId then entry.code or (if entry.ok then "OK" else nil) else code
		end
		return code
	end
	return m
end

-- Both at the table, with these on it, both ready.
local function prepare(m, a, b, givesA, givesB)
	m.ask(a, "invite", b.UserId)
	m.ask(b, "answer", true)
	for i, player in { a, b } do
		local gives = if i == 1 then givesA else givesB
		for _, key in gives.items or {} do
			m.ask(player, "piece", key, true)
		end
	end
	for i, player in { a, b } do
		local gives = if i == 1 then givesA else givesB
		if gives.cash then
			m.ask(player, "cash", gives.cash)
		end
	end
	m.ask(a, "ready", true)
	m.ask(b, "ready", true)
end

local function agree(m, a, b)
	SaveWorld.wait(config.reviewSeconds + 0.5)
	m.ask(a, "sure")
	m.ask(b, "sure")
end

-- Who has each piece and how much Cash there is in all, going by nothing but what the data store holds.
local function count(world)
	local owners, cash = {}, 0
	local function has(key, userId)
		owners[key] = owners[key] or {}
		table.insert(owners[key], userId)
	end
	for userId in START do
		local data = world.data(userId)
		if data and data.stats.seconds > 0 then
			cash += data.cash
			for key in data.collection.items do
				has(key, userId)
			end
			for id, held in data.trades.held do
				local record = world.saved[id]
				local goods = if record and record.state == "done" then held.get else held.give
				cash += goods.cash
				for _, item in goods.items do
					has(Collection.keyOf(item.band, item.serial), userId)
				end
			end
		end
	end
	return owners, cash
end

-- What is wrong with that, nil if nothing. `players`: who has been here.
local function wrong(world, players)
	local owners, cash = count(world)
	local total = 0
	for _, userId in players do
		if not (world.data(userId) and world.data(userId).stats.seconds > 0) then
			return nil -- not everybody was saved once
		end
		total += CASH
		for i in START[userId] do
			local key = first(userId, i)
			local who = owners[key] or {}
			if #who ~= 1 then
				return key .. " belongs to " .. #who .. " players"
			end
		end
	end
	return if cash ~= total then "Cash is " .. cash .. ", not " .. total else nil
end

-- Counts after every write. Returns what was wrong first, as a function.
local function watch(world, players)
	local problem = nil
	world.saved = setmetatable({}, {
		__newindex = function(self, key, value)
			rawset(self, "#" .. key, value)
			problem = problem or wrong(world, players)
		end,
		__index = function(self, key)
			return rawget(self, "#" .. key)
		end,
	})
	return function()
		return problem
	end
end

local function noneHeld(data)
	return next(data.trades.held) == nil
end

return function(T)
	T.describe("A trade", function()
		T.it("a legendary for a rare piece and Cash: both have it, saved, and written down", function()
			local world = SaveWorld.new()
			local problem = watch(world, { ANA, BEN })
			local m = market(world, "a")
			local a, da = m.join(ANA)
			local b, db = m.join(BEN)
			prepare(m, a, b, { items = { first(ANA) }, cash = 7000 }, { items = { first(BEN) } })
			T.eq(m.state[ANA].seat.phase, "review")
			T.eq(m.state[ANA].seat.theirs.items[1].key, first(BEN))
			T.eq(m.state[BEN].seat.theirs.cash, 7000)
			agree(m, a, b)
			T.truthy(SaveWorld.waitFor(function()
				return da.collection.items[first(BEN)] ~= nil and db.collection.items[first(ANA)] ~= nil
			end, 60))
			T.eq(da.cash, CASH - 7000)
			T.eq(db.cash, CASH + 7000)
			T.truthy(SaveWorld.waitFor(function()
				local sa, sb = world.data(ANA), world.data(BEN)
				return noneHeld(sa) and noneHeld(sb) and sb.collection.items[first(ANA)] ~= nil
			end, 60))
			T.eq(problem(), nil)
			T.eq(m.lastCode(ANA), "OK")
			T.eq(m.lastCode(BEN), "OK")
			T.eq(m.state[ANA].seat, nil, "they got up")
			local id = da.trades.log[1].id
			local record = world.saved[id]
			T.eq(record.state, "done")
			T.eq(record.a, ANA)
			T.eq(record.b, BEN)
			T.eq(record.aGave.items[1], first(ANA))
			T.eq(record.aGave.cash, 7000)
			T.eq(record.bGave.items[1], first(BEN))
			T.eq(#m.cashLog, 2)
			T.truthy(Collection.slotOf(db.collection, first(ANA)), "on show")
		end)

		T.it("the data store is down: everybody gets their things back and is told", function()
			local world = SaveWorld.new()
			local problem = watch(world, { ANA, BEN })
			local m = market(world, "a")
			local a, da = m.join(ANA)
			local b, db = m.join(BEN)
			prepare(m, a, b, { items = { first(ANA) } }, { items = { first(BEN) } })
			world.down = true
			agree(m, a, b)
			SaveWorld.wait(5)
			T.eq(da.collection.items[first(ANA)], nil, "held")
			T.eq(m.state[ANA].problem, "TRADE_SAVING")
			T.truthy(SaveWorld.waitFor(function()
				return da.collection.items[first(ANA)] ~= nil and db.collection.items[first(BEN)] ~= nil
			end, 200))
			T.eq(m.lastCode(ANA), "TRADE_UNDONE")
			world.down = false
			T.truthy(SaveWorld.waitFor(function()
				return m.state[ANA].seat == nil
			end, 60))
			SaveWorld.wait(60)
			T.eq(problem(), nil)
			T.truthy(noneHeld(world.data(ANA)))
		end)

		T.it("somebody leaves while it is saved: their next server finishes it", function()
			local world = SaveWorld.new()
			local problem = watch(world, { ANA, BEN })
			local m = market(world, "a")
			local a = m.join(ANA)
			local b, db = m.join(BEN)
			prepare(m, a, b, { items = { first(ANA) } }, { items = { first(BEN) } })
			-- Gone in the very moment the decision is written.
			world.trouble = function(key)
				if not string.find(key, "Player_") and a.Parent then
					m.server.leave(a)
				end
				return nil
			end
			agree(m, a, b)
			T.truthy(SaveWorld.waitFor(function()
				return db.collection.items[first(ANA)] ~= nil
			end, 60))
			SaveWorld.wait(20)
			T.falsy(noneHeld(world.data(ANA)), "still held in the save")
			local other = market(world, "b")
			local _, again = other.join(ANA)
			T.truthy(SaveWorld.waitFor(function()
				return again.collection.items[first(BEN)] ~= nil and noneHeld(again)
			end, 60))
			T.eq(again.collection.items[first(ANA)], nil)
			T.eq(problem(), nil)
		end)

		T.it("the server dies before the decision: nothing happened, whoever comes back first", function()
			local world = SaveWorld.new()
			local problem = watch(world, { ANA, BEN })
			local m = market(world, "a")
			local a = m.join(ANA)
			local b = m.join(BEN)
			prepare(m, a, b, { items = { first(ANA) } }, { items = { first(BEN) } })
			world.trouble = function(key)
				if not string.find(key, "Player_") then
					m.server.crash()
				end
				return nil
			end
			agree(m, a, b)
			SaveWorld.wait(30)
			world.trouble = nil
			T.falsy(noneHeld(world.data(ANA)))
			T.falsy(noneHeld(world.data(BEN)))
			local other = market(world, "b")
			local _, db = other.join(BEN)
			local _, da = other.join(ANA)
			T.truthy(SaveWorld.waitFor(function()
				return da.collection.items[first(ANA)] ~= nil and db.collection.items[first(BEN)] ~= nil
			end, 60))
			T.truthy(noneHeld(da) and noneHeld(db))
			T.eq(problem(), nil)
		end)

		T.it("the answer to the decision gets lost: asking again finds what was decided", function()
			local world = SaveWorld.new()
			local problem = watch(world, { ANA, BEN })
			local m = market(world, "a")
			local a, da = m.join(ANA)
			local b, db = m.join(BEN)
			prepare(m, a, b, { items = { first(ANA) } }, { items = { first(BEN) } })
			local lost = 0
			world.trouble = function(key)
				if not string.find(key, "Player_") and lost < 2 then
					lost += 1
					return "lost"
				end
				return nil
			end
			agree(m, a, b)
			T.truthy(SaveWorld.waitFor(function()
				return da.collection.items[first(BEN)] ~= nil and db.collection.items[first(ANA)] ~= nil
			end, 60))
			T.eq(lost, 2)
			T.eq(problem(), nil)
		end)

		T.it("whatever breaks whenever: every piece is there once, and so is all the Cash", function()
			local results = { done = 0, undone = 0, crashes = 0, leaves = 0 }
			local running, faults = 0, {}
			local function round(seed)
				-- A generator of its own for each world, or one world would change the luck of the others.
				local s = seed * 7919 + 13
				local function random(n)
					s = (s * 1103515245 + 12345) % 2147483648
					return math.floor(s / 65536) % n + 1
				end
				local world = SaveWorld.new()
				local people = { ANA, BEN, CLEO }
				local problem = watch(world, people)
				local place = {} -- userId -> { m, player }
				local servers = 0
				local m
				local function newServer()
					servers += 1
					m = market(world, "s" .. seed .. "n" .. servers)
				end
				newServer()
				for _, userId in people do
					place[userId] = { m = m, player = (m.join(userId)) }
				end
				world.trouble = function(key)
					local luck = random(100)
					if luck <= 8 then
						return "fail"
					elseif luck <= 14 then
						return "lost"
					elseif luck <= 17 then
						m.server.crash()
						results.crashes += 1
					elseif luck <= 21 then
						local userId = tonumber(string.match(key, "Player_(%d+)"))
						local at = place[userId or people[random(#people)]]
						if at.player.Parent and at.m == m then
							results.leaves += 1
							task.defer(m.server.leave, at.player)
						end
					end
					return nil
				end
				for _ = 1, 4 do
					if m.server.dead then
						newServer()
					end
					for _, userId in people do
						local at = place[userId]
						if at.m ~= m or not at.player.Parent then
							place[userId] = { m = m, player = (m.join(userId)) }
						end
					end
					local i = random(3)
					local x, y = people[i], people[i % 3 + 1]
					local a, b = place[x].player, place[y].player
					local da, db = m.server.SaveService.get(a), m.server.SaveService.get(b)
					if da and db and next(da.collection.items) then
						local mine = next(da.collection.items)
						local other = next(db.collection.items)
						local byCash = other == nil or random(2) == 1
						prepare(m, a, b, { items = { mine } }, {
							items = if byCash then {} else { other },
							cash = if byCash then 100 * random(30) else nil,
						})
						agree(m, a, b)
					end
					SaveWorld.wait(random(60))
				end
				-- Quiet again: everybody meets on a new server.
				world.trouble = nil
				newServer()
				local datas = {}
				for _, userId in people do
					local _, data = m.join(userId)
					datas[userId] = data
				end
				local settled = SaveWorld.waitFor(function()
					for _, userId in people do
						local saved = world.data(userId)
						if not (datas[userId] and saved and noneHeld(datas[userId]) and noneHeld(saved)) then
							return false
						end
					end
					return true
				end, 900)
				for _, record in world.saved do
					if record.state then
						results[record.state] += 1
					end
				end
				local fault = problem() or wrong(world, people)
				if fault or not settled then
					table.insert(faults, "seed " .. seed .. ": " .. (fault or "something is held for ever"))
				end
			end
			for seed = 1, 60 do
				running += 1
				task.spawn(function()
					local ok, err = pcall(round, seed)
					if not ok then
						table.insert(faults, "seed " .. seed .. ": " .. tostring(err))
					end
					running -= 1
				end)
			end
			local stop = os.clock() + 50
			while running > 0 and os.clock() < stop do
				task.wait(0.05)
			end
			T.eq(running, 0, "all rounds came to an end")
			T.eq(faults[1], nil, #faults .. " rounds went wrong")
			T.truthy(results.done > 40, "trades that happened: " .. results.done)
			T.truthy(results.undone > 3, "trades that did not: " .. results.undone)
			T.truthy(results.crashes > 10 and results.leaves > 10, "enough went wrong on the way")
		end)
	end)

	T.describe("Who trades with whom", function()
		T.it("only who Roblox allows, and nobody hears why somebody else cannot", function()
			local world = SaveWorld.new()
			local m = market(world, "a", {
				allowed = function(player)
					if player.UserId == CLEO then
						error("HTTP 429")
					end
					return { IsPaidItemTradingAllowed = player.UserId ~= BEN }
				end,
			})
			local a = m.join(ANA)
			local b = m.join(BEN)
			local c = m.join(CLEO)
			T.eq(m.state[ANA].problem, nil)
			T.eq(m.state[BEN].problem, "TRADE_BLOCKED")
			m.ask(c, "watch", true)
			T.eq(m.state[CLEO].problem, "TRADE_LATER")
			m.ask(a, "watch", true)
			for _, other in m.state[ANA].players do
				T.eq(other.free, false)
				T.eq(other.problem, nil)
			end
			m.ask(a, "invite", BEN)
			T.eq(m.lastCode(ANA), "TRADE_BUSY")
			m.ask(b, "invite", ANA)
			T.eq(m.lastCode(BEN), "TRADE_BLOCKED")
			T.eq(m.state[ANA].invite, nil)
		end)

		T.it("nobody in their first hour, but an admin; none with Cash without end", function()
			local world = SaveWorld.new()
			local m = market(world, "a", { unlimited = BEN })
			local _, da = m.join(ANA)
			local a = m.server.SaveService and select(1, m.server.join(CLEO))
			T.truthy(a)
			da.stats.seconds = config.minSeconds - 90
			local b = m.join(BEN)
			m.ask(b, "watch", true)
			T.eq(m.state[BEN].problem, "TRADE_ADMIN")
			for _, player in { ANA } do
				local entry = nil
				for _, other in m.state[BEN].players do
					entry = if other.id == player then other else entry
				end
				T.eq(entry.free, false)
			end
			local again = market(SaveWorld.new(), "a", { admin = true })
			local c, dc = again.join(CLEO)
			dc.stats.seconds = 5
			again.ask(c, "watch", true)
			T.eq(again.state[CLEO].problem, nil)
		end)

		T.it("an invitation: yes, no, too late, and not again right after a no", function()
			local world = SaveWorld.new()
			local m = market(world, "a")
			local a = m.join(ANA)
			local b = m.join(BEN)
			local c = m.join(CLEO)
			m.ask(a, "invite", BEN)
			T.eq(m.state[BEN].invite.id, ANA)
			T.eq(m.state[ANA].asked.id, BEN)
			m.ask(c, "invite", BEN)
			T.eq(m.lastCode(CLEO), "TRADE_BUSY", "one at a time")
			m.ask(b, "answer", false)
			T.eq(m.state[BEN].invite, nil)
			T.eq(m.state[ANA].asked, nil)
			T.eq(m.lastCode(ANA), "TRADE_NO")
			m.ask(a, "invite", BEN)
			T.eq(m.lastCode(ANA), "TRADE_ASKED")
			T.eq(m.state[BEN].invite, nil)
			m.ask(b, "invite", ANA)
			SaveWorld.wait(config.inviteSeconds + 5)
			T.eq(m.state[ANA].invite, nil, "it ran out")
			m.ask(a, "answer", true)
			T.eq(m.state[ANA].seat, nil)
			SaveWorld.wait(config.askAgainSeconds)
			m.ask(a, "invite", BEN)
			m.ask(b, "invite", ANA) -- both at once
			T.eq(m.state[ANA].seat.id, BEN)
			T.eq(m.state[BEN].seat.id, ANA)
			m.ask(c, "invite", BEN)
			T.eq(m.state[BEN].invite, nil, "not while they sit there")
			m.server.leave(b)
			T.eq(m.state[ANA].seat, nil)
			T.eq(m.lastCode(ANA), "TRADE_LEFT")
		end)
	end)

	T.describe("At the table", function()
		T.it("what does not belong there does not get there", function()
			local world = SaveWorld.new()
			local m = market(world, "a")
			local a, da = m.join(ANA)
			local b = m.join(BEN)
			m.ask(a, "invite", BEN)
			m.ask(b, "answer", true)
			m.ask(a, "piece", first(BEN), true)
			T.eq(m.lastCode(ANA), "NOT_OWNED")
			da.collection.items[first(ANA)].bound = true
			m.ask(a, "piece", first(ANA), true)
			T.eq(m.lastCode(ANA), "TRADE_BOUND")
			T.eq(#m.state[BEN].seat.theirs.items, 0)
			m.ask(a, "ready", true)
			T.eq(m.lastCode(ANA), "TRADE_EMPTY")
			T.falsy(m.state[ANA].seat.mine.ready)
			m.ask(a, "cash", 500)
			T.eq(m.state[ANA].seat.mine.cash, 0, "Cash is for a piece")
			m.ask(b, "piece", first(BEN, 2), true)
			m.ask(a, "cash", 1e9)
			local most = Collection.worth(OTHER_RARE) * config.mostTimes
			T.eq(m.state[ANA].seat.mine.cash, most)
			T.eq(m.state[ANA].seat.mine.fair, Collection.worth(OTHER_RARE))
			m.ask(b, "piece", first(BEN, 2), false)
			T.eq(m.state[ANA].seat.mine.cash, 0, "gone with the piece")
			m.ask(a, "ready", true)
			T.falsy(m.state[ANA].seat.mine.ready)
		end)

		T.it("Cash that was spent meanwhile is not there any more", function()
			local world = SaveWorld.new()
			local m = market(world, "a")
			local a, da = m.join(ANA)
			local b, db = m.join(BEN)
			prepare(m, a, b, { cash = 3000 }, { items = { first(BEN, 2) } })
			T.eq(m.state[ANA].seat.phase, "review")
			da.cash = 10
			agree(m, a, b)
			SaveWorld.wait(1)
			T.eq(m.state[ANA].seat.phase, "offer")
			T.eq(m.lastCode(ANA), "NOT_ENOUGH_CASH")
			T.eq(m.lastCode(BEN), "NOT_ENOUGH_CASH_THEM")
			T.truthy(noneHeld(da) and noneHeld(db))
			T.truthy(db.collection.items[first(BEN, 2)])
		end)

		T.it("nonsense and noise: nothing moves, and nobody gets anything", function()
			local world = SaveWorld.new()
			local m = market(world, "a")
			local a, da = m.join(ANA)
			local b, db = m.join(BEN)
			local junk = {
				0 / 0,
				math.huge,
				-1,
				1.5,
				"",
				"x",
				string.rep("a", 999),
				first(BEN),
				true,
				false,
				{},
				{ items = {} },
				BEN,
				ANA,
				1e300,
			}
			local actions =
				{ "watch", "invite", "answer", "piece", "cash", "ready", "sure", "leave", "none", 5, {} }
			local before = m.server.SaveService.get(a)
			for round = 1, 3 do
				for _, action in actions do
					for _, x in junk do
						for _, y in { true, false, "x" } do
							m.ask(a, action, x, y)
						end
					end
				end
				if round == 1 then
					m.ask(a, "leave")
					SaveWorld.wait(config.askAgainSeconds + 1)
					m.ask(b, "invite", ANA)
					m.ask(a, "answer", true)
				end
			end
			SaveWorld.wait(20)
			T.eq(before, da)
			T.eq(da.cash + db.cash, 2 * CASH)
			local pieces = 0
			for _, data in { da, db } do
				T.truthy(noneHeld(data))
				for _ in data.collection.items do
					pieces += 1
				end
			end
			T.eq(pieces, 4)
		end)
	end)
end
