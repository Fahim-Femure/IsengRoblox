-- The Encore cases (D56): the chances Roblox's rules ask for, nothing twice, saves, who may buy, the stage, and the
-- models made from parts.
local roblox = require("@lune/roblox")

local Actions = require("../src/shared/game/Actions")
local Cases = require("../src/shared/cases/Cases")
local Offline = require("./lib/Offline")
local Robux = require("../src/shared/robux/Robux")
local SaveWorld = require("./lib/SaveWorld")
local Schema = require("../src/shared/save/Schema")
local config = require("../src/shared/config/cases")
local plot = require("../src/shared/config/plot")
local products = require("../src/shared/config/robux").products

local TOOL_PARTS, PLAYER_PARTS, AURA_PARTS, CASE_PARTS, STAGE_PARTS = 185, 285, 195, 290, 320
local USER = 7

local function owning(...)
	local owned = {}
	for _, itemId in { ... } do
		owned[itemId] = true
	end
	return owned
end

local function add(owned)
	local n = 0
	for _ in owned do
		n += 1
	end
	return n
end

return function(T)
	T.describe("Encore cases", function()
		T.it("hold one legendary and one mythic instrument each, twelve in all, only for Robux", function()
			local seen = {}
			for _, case in config.cases do
				T.eq(Cases.item(case.legend).rating, "legend", case.id)
				T.eq(Cases.item(case.mythic).rating, "mythic", case.id)
				for _, itemId in { case.legend, case.mythic } do
					T.falsy(seen[itemId], itemId .. " is in two cases")
					seen[itemId] = true
				end
				local product = Robux.get(case.key)
				T.truthy(product and product.case == case.id, case.key .. " has no product")
				T.eq(product.cash, nil)
			end
			T.eq(add(seen), #config.items)
			T.eq(#config.items, 12)
			for _, item in require("../src/shared/config/shop") do
				T.falsy(seen[item.refId], "for sale for Cash: " .. tostring(item.refId))
			end
		end)

		T.it("the chances are percentages that make 100, also when one is gone", function()
			local sum = 0
			for _, rating in config.ratings do
				sum += rating.chance
			end
			T.eq(sum, 100)
			for _, case in config.cases do
				local odds = Cases.odds({}, case)
				T.eq(#odds, 2)
				T.eq(odds[1].percent + odds[2].percent, 100)
				local last = Cases.odds(owning(case.legend), case)
				T.eq(#last, 1)
				T.eq(last[1].item.id, case.mythic)
				T.eq(last[1].percent, 100, "what the card says after the first one")
				T.eq(#Cases.odds(owning(case.legend, case.mythic), case), 0)
			end
		end)

		T.it("what comes out is as likely as the card says", function()
			local counts, n = {}, 10000
			for i = 1, n do
				local itemId = Cases.open(Cases.new(), "guitar", (i - 0.5) / n)
				counts[itemId] = (counts[itemId] or 0) + 1
			end
			local odds = Cases.odds({}, Cases.get("guitar"))
			for _, odd in odds do
				T.near(counts[odd.item.id] / n * 100, odd.percent, 0.05)
			end
		end)

		T.it(
			"nobody gets anything twice, and a case bought although it is empty is not for nothing",
			function()
				local state = Cases.new()
				local first, second = Cases.open(state, "sax", 0.99), Cases.open(state, "sax", 0.99)
				T.eq(first .. " " .. second, "jadeserpent goldenhour")
				for i = 3, 12 do
					T.truthy(Cases.open(state, "sax", (i * 0.37) % 1), "number " .. i)
					T.eq(add(state.owned), i)
				end
				T.eq(Cases.open(state, "sax", 0.5), nil, "there is nothing left at all")
				T.eq(state.opened, 12)
				local data = Schema.template()
				data.cases = state
				T.eq(Actions.grantProduct(data, "case_sax", 0.5), true)
				T.eq(data.cash, Actions.packCash(data, "cash_large"), "then it is the largest pack of Cash")
			end
		)

		T.it(
			"what is in one raises the reputation of a good session by its rating, and nothing else",
			function()
				local archetypes = require("../src/shared/config/archetypes")
				local ctx = Actions.context()
				-- Reputation of a hundred great sessions, and the Cash of them.
				local function play(owned)
					local data = Schema.template()
					for _, itemId in owned do
						data.cases.owned[itemId] = true
					end
					local evaluation = { items = {}, signalScore = 100 }
					for _ = 1, 100 do
						local r = Actions.settle(data, ctx, archetypes[1], evaluation, 100, {})
						T.truthy(r.reputationDelta >= 0)
					end
					return data.reputation, data.cash, data.city.revenue
				end
				local plain, cash, revenue = play({})
				T.truthy(plain > 0)
				for _, case in
					{
						{ { "forgefire" }, 0.05 },
						{ { "stormsplit" }, 0.15 },
						{ { "forgefire", "stormsplit" }, 0.2 },
					}
				do
					local more, sameCash, sameRevenue = play(case[1])
					T.near(more, plain * (1 + case[2]), 1.01)
					T.eq(sameCash, cash)
					T.eq(sameRevenue, revenue, "nothing towards Brand Equity")
				end
				T.near(Cases.reputation({ forgefire = true, stormsplit = true, nonsense = true }), 0.2, 1e-9)
				T.eq(Cases.gain("forgefire"), "+5% Reputation")
				T.eq(Cases.gain("stormsplit"), "+15% Reputation")
				-- The rarer one is worth more.
				T.truthy(config.ratings[2].reputation > config.ratings[1].reputation)
			end
		)

		T.it("a case brings no Cash and no Brand Equity, and changes nothing about the bands", function()
			local data = Schema.template()
			data.cash, data.reputation = 500, 20
			local bands, city = data.bands.waited, data.city.equity
			for _, product in products do
				if product.case then
					T.eq(Actions.grantProduct(data, product.key, 0.1), true)
				end
			end
			T.eq(data.cash, 500)
			T.eq(data.reputation, 20)
			T.eq(data.bands.waited, bands)
			T.eq(data.city.equity, city)
			T.eq(next(data.boosts), nil)
			T.eq(data.cases.opened, 6)
		end)
	end)

	T.describe("The Encore Stage", function()
		T.it(
			"a mythic one in the middle, a legendary one on each side, the first ones by themselves",
			function()
				local state = Cases.new()
				Cases.open(state, "guitar", 0) -- forgefire
				Cases.open(state, "keyboard", 0) -- frostkeys
				Cases.open(state, "drums", 0) -- stonequake
				Cases.open(state, "mic", 0.99) -- eclipse
				T.eq(state.stage.left, "forgefire")
				T.eq(state.stage.right, "frostkeys")
				T.eq(state.stage.middle, "eclipse")
				T.eq(Cases.placeOf(state, "stonequake"), nil, "it is full")
				T.truthy(Cases.show(state, "stonequake", true))
				T.eq(state.stage.left, "stonequake", "it takes the place of the first")
				T.falsy(Cases.show(state, "stonequake", true), "there already")
				T.truthy(Cases.show(state, "stonequake", false))
				T.eq(state.stage.left, nil)
				T.falsy(Cases.show(state, "halcyon", true), "not theirs")
				T.falsy(Cases.show(state, "nothing", true))
				T.eq(state.stage.middle, "eclipse")
			end
		)

		T.it("a save keeps it, moving to another city too, and nonsense in one is left out", function()
			local data = Schema.template()
			data.tutorial.done = true
			Cases.open(data.cases, "violin", 0.99)
			local again = Schema.migrate(data)
			T.eq(again.cases.owned.halcyon, true)
			T.eq(again.cases.stage.middle, "halcyon")
			T.eq(again.cases.opened, 1)
			T.eq(add(Schema.migrate({ version = 6, cash = 5 }).cases.owned), 0, "saves from before")
			local bad = Cases.restore({
				owned = { forgefire = true, halcyon = "yes", sword = true },
				stage = { left = "halcyon", middle = "forgefire", right = "forgefire", roof = "forgefire" },
				opened = 0 / 0,
			})
			T.eq(add(bad.owned), 1)
			T.eq(bad.stage.left, nil)
			T.eq(bad.stage.middle, nil, "a legendary one is not for the middle")
			T.eq(bad.stage.right, "forgefire")
			T.eq(bad.opened, 0)
			T.eq(add(Cases.restore("x").owned), 0)
		end)

		T.it(
			"stands where nothing can be built, in front of its plot, with a statue on every place that is taken",
			function()
				local env = Offline.new()
				local EncoreStage = env.require("server/lib/EncoreStage")
				local PlotBuilder = env.require("server/lib/PlotBuilder")
				local frame = PlotBuilder.plotFrame(1)
				local folder = roblox.Instance.new("Folder")
				local state = Cases.new()
				Cases.open(state, "guitar", 0)
				Cases.open(state, "violin", 0.99)
				EncoreStage.build(frame, state, folder)
				local zone = plot.reserved[4]
				local spots, taken = 0, 0
				for _, part in folder:GetChildren() do
					local at = frame:PointToObjectSpace(part.CFrame.Position)
					local x, z = plot.size[1] - at.X, at.Z
					T.truthy(
						x > zone[1] and x < zone[3] and z > zone[2] and z < zone[4],
						part.Name .. " at " .. x .. ", " .. z
					)
					if part.Name == "EncoreSpot" then
						spots += 1
						taken += if part:GetAttribute("Encore") then 1 else 0
					end
				end
				T.eq(spots, 3)
				T.eq(taken, 2)
				T.truthy(EncoreStage.sign(state) ~= EncoreStage.sign(Cases.new()))
			end
		)
	end)

	T.describe("The models", function()
		local env = Offline.new()
		local Art = env.require("shared/cases/Art")

		T.it(
			"every instrument, its player, its aura and every case is there, of not too many parts",
			function()
				for _, item in config.items do
					local tool, player = #Art.shapes(item.id, "tool"), #Art.shapes(item.id, "player")
					T.truthy(tool > 40 and tool <= TOOL_PARTS, item.id .. " " .. tool)
					T.truthy(player > tool and player <= PLAYER_PARTS, item.id .. " player " .. player)
					local aura = 0
					for _, piece in Art.aura(item.id) do
						aura += #piece.shapes
					end
					T.truthy(aura > 40 and aura <= AURA_PARTS, item.id .. " aura " .. aura)
					local high = 0
					for _, s in Art.shapes(item.id, "player") do
						high = math.max(high, s.cf.Position.Y)
						T.truthy(s.size.X > 0 and s.size.Y > 0 and s.size.Z > 0)
					end
					T.truthy(high > 4 and high < 7.5, item.id .. " is " .. high .. " high")
				end
				for _, case in config.cases do
					for _, part in { "closed", "open" } do
						local n = #Art.shapes("case_" .. case.art, part)
						T.truthy(n > 40 and n <= CASE_PARTS, case.id .. " " .. part .. " " .. n)
					end
				end
				T.truthy(#Art.shapes("stage", "still") <= STAGE_PARTS)
			end
		)

		T.it("every kind of piece in an aura moves in its own way, and no two auras are alike", function()
			local CaseAura = env.require("client/world/CaseAura")
			local at = roblox.CFrame.new(10, 3, -20) * roblox.CFrame.Angles(0, 1, 0)
			local looks = {}
			for _, item in config.items do
				local motions = CaseAura.MOTIONS[item.id]
				for _, piece in Art.aura(item.id) do
					T.truthy(
						motions[piece.kind],
						item.id .. " has a " .. piece.kind .. " that nothing is said about"
					)
				end
				local folder = roblox.Instance.new("Folder")
				local aura = CaseAura.new(at, item.id, folder)
				aura.update(5)
				local parts, before = folder:FindFirstChild("CaseAura"):GetChildren(), {}
				aura.update(8)
				for i, part in parts do
					before[i] = if part:IsA("BasePart") then part.CFrame.Position else nil
				end
				aura.update(9.3)
				local moved = 0
				for i, part in parts do
					if before[i] then
						moved += if (part.CFrame.Position - before[i]).Magnitude > 0.01 then 1 else 0
						local off = part.CFrame.Position - at.Position
						T.truthy(
							off.Magnitude < 14 and off.Y > -2.5 and off.Y < 11,
							item.id .. " " .. tostring(off)
						)
						T.truthy(part.Transparency >= 0 and part.Transparency <= 1)
					end
				end
				T.truthy(moved > 0 and aura.pieces > 0, item.id .. " stands still")
				table.insert(looks, item.color)
				aura.remove()
				T.eq(#folder:GetChildren(), 0)
			end
			for i, color in looks do
				T.eq(table.find(looks, color), i, "two auras of one colour")
			end
		end)
	end)

	T.describe("Buying a case", function()
		-- A server with CaseService. `policy`: what Roblox answers.
		local function shop(world, policy)
			local server = world.server("a")
			local log = { prompts = {}, answers = {}, rebuilt = 0, state = nil }
			local heard, pushing = {}, nil
			local economy = {
				onPushing = function(callback)
					pushing = callback
				end,
			}
			function economy.push(player)
				log.state = pushing(player, server.SaveService.get(player)).cases
			end
			server.lib("Policy", { PolicyService = { GetPolicyInfoForPlayerAsync = policy } })
			server.service("CaseService", {
				Cases = Cases,
				Robux = Robux,
				Guard = {
					id = function(value)
						return if type(value) == "string" then value else nil
					end,
				},
				Net = {
					remote = function(name)
						return {
							OnServerEvent = {
								Connect = function(_, callback)
									heard[name] = callback
								end,
							},
							FireClient = function(_, _, action, ok, err)
								table.insert(
									log.answers,
									action .. " " .. tostring(ok) .. " " .. tostring(err)
								)
							end,
						}
					end,
				},
				RateLimit = {
					allow = function()
						return true
					end,
				},
				EconomyService = economy,
				PlotService = {
					rebuild = function()
						log.rebuilt += 1
					end,
				},
				SaveService = server.SaveService,
			}, {
				MarketplaceService = {
					PromptProductPurchase = function(_, _, productId)
						table.insert(log.prompts, productId)
					end,
				},
			})
			local player = server.join(USER)
			local data = server.load(player, 20)
			return function(name, ...)
				heard[name](player, ...)
			end, log, data
		end
		local function withIds(fn)
			local before = {}
			for i, product in products do
				before[product] = product.id
				product.id = 3000 + i
			end
			local ok, err = pcall(fn)
			for product, id in before do
				product.id = id
			end
			assert(ok, err)
		end

		T.it(
			"opens Roblox's window for who may buy random items, and for a case with something in it",
			function()
				withIds(function()
					local ask, log, data = shop(SaveWorld.new(), function()
						return { ArePaidRandomItemsRestricted = false }
					end)
					T.truthy(SaveWorld.waitFor(function()
						return log.state and log.state.allowed == "yes"
					end, 30))
					ask("RequestCase", "guitar")
					T.eq(#log.prompts, 1)
					T.eq(log.prompts[1], Robux.get("case_guitar").id)
					data.cases.owned.forgefire, data.cases.owned.stormsplit = true, true
					ask("RequestCase", "guitar")
					T.eq(#log.prompts, 1)
					T.eq(log.answers[#log.answers], "case false CASE_EMPTY")
					ask("RequestCase", "nothing")
					ask("RequestCase", 5)
					T.eq(#log.prompts, 1)
					ask("RequestStage", "stormsplit", true)
					T.eq(data.cases.stage.middle, "stormsplit")
					T.eq(log.rebuilt, 1)
					ask("RequestStage", "halcyon", true)
					ask("RequestStage", "stormsplit", "yes")
					T.eq(log.rebuilt, 1, "not theirs, and nonsense")
				end)
			end
		)

		T.it("never for who may not, nor before Roblox has said anything", function()
			withIds(function()
				local ask, log = shop(SaveWorld.new(), function()
					return { ArePaidRandomItemsRestricted = true }
				end)
				T.truthy(SaveWorld.waitFor(function()
					return log.state and log.state.allowed == "no"
				end, 30))
				ask("RequestCase", "guitar")
				T.eq(#log.prompts, 0)
				T.eq(log.answers[1], "case false CASE_BLOCKED")
				ask, log = shop(SaveWorld.new(), function()
					error("HTTP 429")
				end)
				ask("RequestCase", "guitar")
				T.eq(#log.prompts, 0)
				T.eq(log.answers[1], "case false CASE_LATER")
			end)
		end)

		T.it("without an id there is nothing to buy", function()
			local ask, log = shop(SaveWorld.new(), function()
				return { ArePaidRandomItemsRestricted = false }
			end)
			SaveWorld.waitFor(function()
				return log.state ~= nil
			end, 30)
			if Robux.get("case_guitar").id == 0 then
				ask("RequestCase", "guitar")
				T.eq(#log.prompts, 0)
			end
		end)
	end)
end
