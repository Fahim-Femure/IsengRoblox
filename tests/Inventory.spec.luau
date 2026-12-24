local Inventory = require("../src/shared/studio/Inventory")

local function at(studio)
	return { studio = studio, x = 5, z = 5, r = 0 }
end

return function(T)
	T.describe("Inventory", function()
		T.it("add gives fresh ids and counts per def", function()
			local inv = Inventory.new()
			local a = Inventory.add(inv, "mic_dynamic")
			local b = Inventory.add(inv, "mic_dynamic")
			T.truthy(a ~= b)
			T.eq(Inventory.count(inv, "mic_dynamic"), 2)
			T.eq(Inventory.count(inv, "guitar_basic"), 0)
			T.eq(inv.items[a].spot, nil, "new gear is not placed")
		end)

		T.it("placedIn lists that studio only, oldest item first", function()
			local inv = Inventory.new()
			for _ = 1, 12 do
				inv.items[Inventory.add(inv, "mic_dynamic")].spot = at("garage_booth")
			end
			inv.items[Inventory.add(inv, "mic_dynamic")].spot = at("practice_room")
			Inventory.add(inv, "mic_dynamic")
			local placed = Inventory.placedIn(inv, "garage_booth")
			T.eq(#placed, 12)
			T.eq(placed[2].itemId, "i2")
			T.eq(placed[10].itemId, "i10", "by number, not by text")
			T.eq(#Inventory.placedIn(inv, "practice_room"), 1)
			T.eq(#Inventory.placedIn(inv, "nope"), 0)
		end)
	end)
end
