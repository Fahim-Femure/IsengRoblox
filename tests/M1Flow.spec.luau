-- End-to-end check of the M1 pure modules together: a fresh save, the tutorial purchase, wiring by
-- hints, then satisfaction and payout for the tutorial client. Guards the balance of the first loop.
local Catalog = require("../src/shared/signal/Catalog")
local Economy = require("../src/shared/economy/Economy")
local Graph = require("../src/shared/signal/Graph")
local Hints = require("../src/shared/signal/Hints")
local Inventory = require("../src/shared/studio/Inventory")
local Satisfaction = require("../src/shared/clients/Satisfaction")
local Schema = require("../src/shared/save/Schema")
local Score = require("../src/shared/signal/Score")
local Wiring = require("../src/shared/signal/Wiring")
local archetypes = require("../src/shared/config/archetypes")
local economy = require("../src/shared/config/economy")
local shop = require("../src/shared/config/shop")

local function archetype(id)
	for _, a in archetypes do
		if a.id == id then
			return a
		end
	end
	error("no archetype " .. id)
end

local function shopItem(refId)
	for _, item in shop do
		if item.refId == refId then
			return item
		end
	end
	error("no shop item " .. refId)
end

-- Build the studio graph from what is placed (device ids = inventory item ids).
local function studioGraph(data, studioId)
	local graph = Graph.new(Catalog.default())
	for _, placed in Inventory.placedIn(data.inventory, studioId) do
		assert(Graph.addDevice(graph, placed.itemId, placed.defId))
	end
	return graph
end

local function ownedCables(data)
	local list = {}
	for id in data.cables do
		table.insert(list, id)
	end
	return list
end

return function(T)
	T.describe("M1 first loop", function()
		T.it("tutorial client is servable, wired by hints, and pays", function()
			local data = Schema.template()
			local solo = archetype("solo_acoustic")
			local catalog = Catalog.default()

			-- Buy and place the acoustic guitar (tutorial steps 2-3).
			local item = shopItem("guitar_acoustic")
			local cost = Economy.itemCost(
				item.baseCost,
				item.growth,
				Inventory.count(data.inventory, "guitar_acoustic")
			)
			T.truthy(Economy.canAfford(data.cash, cost))
			data.cash -= cost
			local guitar = Inventory.add(data.inventory, "guitar_acoustic")
			T.truthy(
				Inventory.place(
					data.inventory,
					guitar,
					"garage_booth",
					"src2",
					"source",
					catalog.devices.guitar_acoustic.kind
				)
			)

			local placedDefs = {}
			for _, p in Inventory.placedIn(data.inventory, "garage_booth") do
				table.insert(placedDefs, p.defId)
			end
			T.truthy(Satisfaction.canServe(placedDefs, solo.items))

			-- Wire by following hints with only the starter cables.
			local graph = studioGraph(data, "garage_booth")
			local requirement = { id = solo.id, displayName = solo.displayName, items = solo.items }
			local steps = 0
			while true do
				local hint = Hints.next(graph, requirement, ownedCables(data))
				if hint.kind == "DONE" then
					break
				end
				T.truthy(hint.kind == "CONNECT" or hint.kind == "POWER", "unexpected hint " .. hint.kind)
				T.truthy(Wiring.connect(graph, hint.from, hint.to, hint.cableId).ok)
				steps += 1
				T.truthy(steps < 20, "hints converge")
			end

			local evaluation = Score.evaluate(graph, requirement)
			local result = Satisfaction.evaluate(evaluation, solo, 0, economy)
			T.near(result.equipmentFit, 1)
			T.truthy(result.signalFit >= 0.95, "starter gear nearly meets the target: " .. result.signalFit)
			T.truthy(result.tier ~= "poor", "the tutorial session must not be a poor one")

			local pay = Economy.payout(solo.basePay, result.satisfaction, economy.satisfactionMult)
			T.truthy(pay >= solo.basePay, "a well-wired tutorial session pays at least the base")
			-- With decor the same session reaches the bonus tier.
			T.eq(Satisfaction.evaluate(evaluation, solo, solo.environmentTarget, economy).tier, "bonus")
		end)
	end)
end
