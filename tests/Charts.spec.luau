-- The charts in the park (GDD 16.4, audit E2): the numbers, the stores behind them, and the board.
local roblox = require("@lune/roblox")

local Charts = require("../src/shared/collection/Charts")
local Collection = require("../src/shared/collection/Collection")
local Offline = require("./lib/Offline")
local Quests = require("../src/shared/quests/Quests")
local Schema = require("../src/shared/save/Schema")
local bands = require("../src/shared/config/bands")
local plot = require("../src/shared/config/plot")

local MONDAY = 1798416000 -- 2026-12-28 00:00 UTC
local BAND = bands.list[1].id

return function(T)
	T.describe("The numbers", function()
		T.it("sessions count for one week, from Monday on", function()
			T.truthy(Quests.weekOf(MONDAY) == Quests.weekOf(MONDAY - 1) + 1, "it is a Monday")
			local data = Schema.template()
			T.eq(Charts.value("sessions", data, MONDAY), 0)
			Charts.note(data, MONDAY - 10)
			Charts.note(data, MONDAY - 5)
			T.eq(Charts.value("sessions", data, MONDAY - 1), 2)
			T.eq(Charts.value("sessions", data, MONDAY), 0, "a new week")
			Charts.note(data, MONDAY + 5)
			T.eq(Charts.value("sessions", data, MONDAY + 9), 1)
			T.truthy(Charts.storeName(Charts.list[2], MONDAY) ~= Charts.storeName(Charts.list[2], MONDAY - 1))
			T.eq(Charts.storeName(Charts.list[1], MONDAY), Charts.storeName(Charts.list[1], 0))
		end)

		T.it("a collection counts what it is worth, without pieces out of the admin tools", function()
			local data = Schema.template()
			Collection.add(data.collection, BAND, 3, 1)
			Collection.add(data.collection, BAND, 4, 1, true)
			T.eq(Charts.value("collection", data, 0), Collection.worth(BAND))
		end)

		T.it("the best first, the newest number of who is here, and nobody with nothing", function()
			local stored, here = {}, {}
			for i = 1, 20 do
				table.insert(stored, { userId = i, value = i * 10 })
			end
			here = { { userId = 20, value = 0 }, { userId = 3, value = 999 }, { userId = 50, value = 180 } }
			local list = Charts.merge(stored, here)
			T.eq(#list, Charts.PLACES)
			T.eq(list[1].userId, 3)
			T.eq(list[2].userId, 19)
			T.eq(list[3].userId, 18, "of two with the same number the older account")
			T.eq(list[4].userId, 50)
		end)

		T.it("a broken save is a new week", function()
			for _, raw in { 5, { id = "x", sessions = -4 }, { id = 0 / 0, sessions = 1e99 } } do
				local week = Charts.restore(raw)
				T.eq(week.id, 0)
				T.truthy(week.sessions >= 0 and week.sessions <= 1e12)
			end
		end)
	end)

	T.describe("LeaderboardService", function()
		-- `stores`: what is in the data stores, by name; nil: they do not answer.
		local function world(stores)
			local w = { writes = 0, shown = {}, players = {}, saves = {} }
			local settled, removing
			local env = Offline.new({
				ChartBoard = {
					show = function(id, list)
						w.shown[id] = list
					end,
				},
				ClientService = {
					onSettled = function(callback)
						settled = callback
					end,
				},
				SaveService = {
					get = function(player)
						return w.saves[player]
					end,
					onRemoving = function(callback)
						removing = callback
					end,
				},
			}, {
				DataStoreService = {
					GetOrderedDataStore = function(_, name)
						assert(stores, "no access")
						stores[name] = stores[name] or {}
						local store = stores[name]
						return {
							SetAsync = function(_, key, value)
								w.writes += 1
								store[key] = value
							end,
							GetSortedAsync = function(_, _, size, least)
								local page = {}
								for key, value in store do
									if value >= least then
										table.insert(page, { key = key, value = value })
									end
								end
								table.sort(page, function(a, b)
									return a.value > b.value
								end)
								return {
									GetCurrentPage = function()
										return table.move(page, 1, math.min(#page, size), 1, {})
									end,
								}
							end,
						}
					end,
				},
				Players = {
					GetPlayers = function()
						return w.players
					end,
					GetPlayerByUserId = function(_, userId)
						for _, player in w.players do
							if player.UserId == userId then
								return player
							end
						end
						return nil
					end,
					GetNameFromUserIdAsync = function(_, userId)
						assert(userId > 0, "no such account")
						return "user" .. userId
					end,
				},
			})
			env.task.spawn = function(run, ...)
				run(...)
			end
			w.service = env.require("server/services/LeaderboardService")
			w.service.init()
			w.settled, w.removing, w.env = settled, removing, env
			return w
		end
		local function joins(w, userId)
			local player = { UserId = userId, Name = "here" .. userId }
			table.insert(w.players, player)
			w.saves[player] = Schema.template()
			return player, w.saves[player]
		end

		T.it("writes only what changed, and shows the best of all servers", function()
			local stores = { TopCollection_v1 = { ["8"] = 5000, ["9"] = 100, ["10"] = 0 } }
			local w = world(stores)
			local player, data = joins(w, 7)
			w.service.refresh(MONDAY)
			T.eq(w.writes, 0, "nothing to tell yet")
			Collection.add(data.collection, BAND, 3, 1)
			w.service.refresh(MONDAY)
			w.service.refresh(MONDAY)
			T.eq(w.writes, 1)
			T.eq(stores.TopCollection_v1["7"], Collection.worth(BAND))
			local list = w.shown.collection
			T.eq(#list, 3)
			local names = {}
			for _, entry in list do
				names[entry.name] = true
			end
			T.truthy(names.here7 and names.user8 and names.user9)
			T.eq(#w.shown.sessions, 0)
			-- Traded away again.
			data.collection = Collection.new()
			w.removing(player)
			T.eq(stores.TopCollection_v1["7"], 0)
		end)

		T.it("without data stores the board shows who is here, with one warning", function()
			local w = world(nil)
			local _, data = joins(w, -1) -- a test player in Studio
			data.week = { id = Quests.weekOf(MONDAY), sessions = 4 }
			w.service.refresh(MONDAY)
			w.service.refresh(MONDAY)
			T.eq(#w.shown.sessions, 1)
			T.eq(w.shown.sessions[1].name, "here-1")
			T.eq(w.shown.sessions[1].value, "4")
			T.eq(#w.env.warnings, 1)
		end)
	end)

	T.describe("The cassette", function()
		local env = Offline.new()
		local ChartBoard = env.require("server/lib/ChartBoard")
		local parent = roblox.Instance.new("Folder")
		ChartBoard.build(parent)
		local folder = parent:FindFirstChild(ChartBoard.NAME)

		T.it("stands on its place in the park, away from the lanes and the hall", function()
			local charts, street = plot.street.charts, plot.street
			for _, p in Offline.parts(parent) do
				T.truthy(math.abs(p.at[1] - charts.x) <= charts.half + 0.01, p.name)
				T.truthy(math.abs(p.at[3]) < street.park - 4, p.name)
			end
			T.truthy(charts.x + charts.half < -street.hall - 8)
		end)

		T.it("has one chart on each side, and says so when nobody is on it", function()
			local titles, sides = {}, 0
			for _, inst in folder:GetDescendants() do
				if inst.Name == "Title" then
					titles[inst.Text] = true
				elseif inst.Name == "List" then
					sides += 1
				end
			end
			T.eq(sides, 2)
			for _, chart in Charts.list do
				T.truthy(titles[chart.title], chart.title)
			end
			ChartBoard.show("collection", { { name = "Ada", value = "5K" } })
			local found = false
			for _, inst in folder:GetDescendants() do
				found = found or (inst.Name == "Name1" and inst.Text == "Ada")
			end
			T.truthy(found)
			ChartBoard.show("collection", {})
		end)
	end)
end
