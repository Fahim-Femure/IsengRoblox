-- One kind of client and one instrument that only a single city has (GDD 6, D71).
local Actions = require("../src/shared/game/Actions")
local Bands = require("../src/shared/clients/Bands")
local City = require("../src/shared/city/City")
local Fit = require("../src/shared/clients/Fit")
local Needs = require("../src/shared/studio/Needs")
local Queue = require("../src/shared/clients/Queue")
local Schema = require("../src/shared/save/Schema")
local Store = require("../src/shared/store/Store")
local Style = require("../src/shared/clients/Style")
local archetypes = require("../src/shared/config/archetypes")
local cities = require("../src/shared/config/cities")
local styles = require("../src/shared/config/styles")
local economy = require("../src/shared/config/economy")

local ctx = Actions.context()

return function(T)
	T.describe("The client of a city", function()
		T.it("every city has one of its own, who plays what is only sold there", function()
			for _, city in cities.list do
				local own, sells = City.own(city.id), City.sells(city.id)
				T.truthy(own and sells, city.id)
				local plays = false
				for _, item in own.items do
					plays = plays or item.defId == sells
				end
				T.truthy(plays, own.id)
				T.truthy(table.find(city.likes, own.id), own.id .. " comes often")
				T.eq(own.members[1].at, sells, "whoever plays it speaks for them")
				local liked = false
				for _, style in styles.list do
					liked = liked or Style.isLiked(style.id, own.id)
				end
				T.truthy(liked, own.id .. " has a style")
			end
		end)

		T.it("they live nowhere else, and everybody else lives everywhere", function()
			for _, city in cities.list do
				local here = City.clients(city.id)
				T.eq(#here, #archetypes - #cities.list + 1, city.id)
				for _, archetype in here do
					T.truthy(archetype.city == nil or archetype.city == city.id)
				end
				T.eq(City.clients(city.id), here, "the same table every time")
			end
		end)

		T.it("nobody of another city ever joins the line", function()
			local seen = {}
			for _, city in cities.list do
				local q = Queue.new(economy.queue, 0, 77)
				for now = 1, 20000, 10 do
					for _, w in Queue.tick(q, now, 5000, City.clients(city.id)).arrived do
						local home = Bands.directory[w.archetypeId].city
						T.truthy(home == nil or home == city.id, w.archetypeId .. " in " .. city.id)
						seen[w.archetypeId] = true
					end
				end
				T.truthy(seen[City.own(city.id).id], city.id)
			end
		end)

		T.it("the usual room for them can be filled, the three duos in a Practice Room", function()
			for _, city in cities.list do
				local own = City.own(city.id)
				local recipe = Needs.recipe(own)
				T.truthy(recipe, own.id)
				T.eq(Fit.check(recipe, own), "OK")
				local cost = 0
				for _, defId in recipe do
					for _, item in ctx.shop do
						cost += if item.refId == defId then item.baseCost else 0
					end
				end
				T.truthy(if city.id == "rock" then cost < 16000 else cost < 1700, own.id .. " costs " .. cost)
			end
		end)
	end)

	T.describe("The instrument of a city", function()
		local function player(cityId)
			local data = Schema.template()
			data.city.id, data.cash, data.reputation = cityId, 1e9, 5000
			return data
		end

		T.it("is sold to those who live there and to nobody else", function()
			for _, home in cities.list do
				local shopId = "buy_" .. City.sells(home.id)
				for _, city in cities.list do
					local data = player(city.id)
					local result, err = Actions.buy(data, ctx, shopId)
					T.eq(result ~= nil, city.id == home.id)
					T.eq(err, if city.id == home.id then nil else "OTHER_CITY")
					T.eq(data.cash == 1e9, city.id ~= home.id, "no Cash is taken")
				end
			end
		end)

		T.it("the store says where, and shows no price to pay", function()
			local item = Store.byRef("vibes_city")
			local known =
				{ cash = 1e9, reputation = 5000, items = {}, cables = {}, shop = {}, city = { id = "rock" } }
			T.eq(Store.stateOf(item, known), "away")
			T.eq(Store.cityOf(item), "Jazz City")
			T.eq(Store.note(item, known, "away"), "For studios in Jazz City")
			known.city.id = "jazz"
			T.eq(Store.stateOf(item, known), "buy")
			known.reputation = 0
			T.eq(Store.stateOf(item, known), "locked")
			T.eq(Store.cityOf(Store.byRef("synth")), nil)
			local tabs = Store.tabs(false)
			local section = Store.forPlayer(tabs[#tabs], known)
			T.eq(section.items[1].ref, "vibes_city", "what they can buy comes first")
			T.eq(#section.items, 4)
			T.eq(tabs[#tabs].items[1].ref, "organ_city", "the store itself stays as it is")
			T.eq(Store.forPlayer(tabs[1], known), tabs[1])
		end)
	end)

	T.describe("Whoever likes the city", function()
		T.it("comes more often only if the player can serve them", function()
			local pool = City.clients("jazz")
			local function count(servable)
				local q, n = Queue.new(economy.queue, 0, 5), 0
				for now = 1, 90000, 30 do
					for _, w in
						Queue.tick(
							q,
							now,
							5000,
							pool,
							{ servable = servable, drawn = { vibes_duo = true }, draw = 2 }
						).arrived
					do
						n += if w.archetypeId == "vibes_duo" then 1 else 0
						Queue.take(q, w.id)
					end
				end
				return n
			end
			local all = {}
			for _, archetype in pool do
				all[archetype.id] = true
			end
			local often = count(all)
			all.vibes_duo = nil
			T.truthy(often > 1.5 * count(all))
		end)
	end)
end
