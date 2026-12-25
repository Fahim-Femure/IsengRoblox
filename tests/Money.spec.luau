local Economy = require("../src/shared/economy/Economy")
local Money = require("../src/shared/economy/Money")

return function(T)
	T.describe("Money.short", function()
		T.it("writes small amounts in full and large ones with their letter", function()
			for n, text in
				{
					[0] = "0",
					[7] = "7",
					[999] = "999",
					[1000] = "1K",
					[1250] = "1.25K",
					[1050] = "1.05K",
					[12300] = "12.3K",
					[120000] = "120K",
					[1e6] = "1M",
					[3.45e6] = "3.45M",
					[2.5e9] = "2.5B",
					[1.2e12] = "1.2T",
					[9.99e15] = "9.99Qa",
					[4e18] = "4Qi",
					[7e33] = "7Dc",
					[1.25e36] = "1.25UDc",
					[3e45] = "3QaDc",
					[9.99e62] = "999NDc",
				}
			do
				T.eq(Money.short(n), text)
			end
		end)

		T.it("never says more than there is", function()
			T.eq(Money.short(1999), "1.99K")
			T.eq(Money.short(999999), "999K")
			T.eq(Money.short(1999999), "1.99M")
			T.eq(Money.short(999.9), "999")
		end)

		T.it("copes with what is no amount", function()
			T.eq(Money.short(0 / 0), "0")
			T.eq(Money.short(-1500), "-1.5K")
			T.eq(Money.short(math.huge), "Endless")
			T.eq(Money.short(Money.MOST), "Endless", "unlimited Cash of an admin")
		end)

		T.it("is short enough for a price tag, whatever the number", function()
			local n = 1
			for _ = 1, 200 do
				T.truthy(#Money.short(n) <= 8, n .. " is " .. Money.short(n))
				n *= 2.03
			end
		end)
	end)

	T.describe("Money.round", function()
		T.it("keeps three digits, so a price tag tells the whole price", function()
			T.eq(Money.round(999), 999)
			T.eq(Money.round(1234), 1230)
			T.eq(Money.round(1235), 1240)
			T.eq(Money.round(98765432), 98800000)
			for _, n in { 63, 5011, 77777, 1234567, 5.4321e13 } do
				T.eq(Money.round(Money.round(n)), Money.round(n))
			end
		end)

		T.it("is how prices of gear grow", function()
			for owned = 0, 60 do
				local cost = Economy.itemCost(80, 1.3, owned)
				T.eq(cost, Money.round(cost), "copy " .. owned)
				T.truthy(cost >= Economy.itemCost(80, 1.3, math.max(0, owned - 1)))
			end
		end)
	end)
end
