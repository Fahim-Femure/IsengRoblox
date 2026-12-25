--!strict
-- What is for sale for Robux (GDD 8, M3 K9, D51). The price is set in Roblox's Creator Hub, not here.
--
-- `id`: the number Roblox gave it. 0 = not made yet: it is not shown, and without any id there is no shop.
-- PANDUAN_ROBUX.md says how to get them. The ids are public, they are no secret.
--
-- Rules (D13, D51): nothing here may change which special bands come or how often, sell their gear, or bring
-- reputation or Brand Equity.
export type Pass = {
	key: string,
	id: number,
	name: string,
	about: string,
	share: number?, -- clients pay this much more, as a share
	places: number?, -- more places in the waiting line
}
export type Product = {
	key: string,
	id: number,
	name: string,
	about: string,
	cash: number?, -- a pack of Cash, for a new player; it grows with what they earn (Actions.packCash)
	minutes: number?, -- a boost, for this long; only while the player plays
	share: number?, -- as for a pass
	gap: number?, -- the time between two clients is multiplied by this
}

-- Bought once. Never saved: Roblox is asked who has them, because a free trial or a refund ends them.
local passes: { Pass } = {
	{
		key = "cash2x",
		id = 0,
		name = "2x Cash",
		about = "Every client pays double, in every city.",
		share = 1,
	},
	{
		key = "autopatch",
		id = 0,
		name = "Auto-Patch",
		about = "All cables are plugged in for you, 8 per second. Works after your first session.",
	},
	{
		key = "slot",
		id = 0,
		name = "Extra Client Spot",
		about = "One more client can wait, on a sofa of their own.",
		places = 1,
	},
	{
		key = "vip",
		id = 0,
		name = "VIP Studio",
		about = "Gold trim on your plot and a VIP sign over your head. Looks only.",
	},
}

-- Bought as often as the player likes.
local products: { Product } = {
	{ key = "cash_small", id = 0, name = "Tip jar", about = "Packs grow with your studios.", cash = 5000 },
	{
		key = "cash_medium",
		id = 0,
		name = "Record deal",
		about = "Packs grow with your studios.",
		cash = 25000,
	},
	{
		key = "cash_large",
		id = 0,
		name = "World tour",
		about = "Packs grow with your studios.",
		cash = 120000,
	},
	{
		key = "boost",
		id = 0,
		name = "Hit song",
		about = "Clients pay 50% more for 30 minutes. The clock stops while you are away.",
		minutes = 30,
		share = 0.5,
	},
	{
		key = "rush",
		id = 0,
		name = "Rush hour",
		about = "Clients come twice as fast for 15 minutes. The clock stops while you are away.",
		minutes = 15,
		gap = 0.5,
	},
}

return { passes = passes, products = products }
