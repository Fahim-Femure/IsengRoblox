--!strict
-- What is for sale for Robux (GDD 8, M3 K9, D51). The price is set in Roblox's Creator Hub; `price` here is what it is
-- meant to be (PANDUAN_ROBUX.md), and only admins see it, until there is an id. After that the shop shows the price
-- Roblox tells the player.
--
-- `id`: the number Roblox gave it. 0 = not made yet: it is not shown, and without any id there is no shop.
-- PANDUAN_ROBUX.md says how to get them. The ids are public, they are no secret.
--
-- Rules (D13, D51): nothing here may change which special bands come or how often, sell their gear, or bring
-- Brand Equity. Only the instruments in the Encore cases (D56) bring reputation (D59, config/cases).
export type Pass = {
	key: string,
	id: number,
	name: string,
	about: string,
	price: number,
	art: string, -- its picture (shared/ui/IconArt) ...
	face: string, -- ... and the colour behind it
	badge: string?, -- a few letters on the picture
	gain: string?, -- what it brings, large on its card; packs say how much Cash is in them
	share: number?, -- clients pay this much more, as a share
	places: number?, -- more places in the waiting line
}
export type Product = {
	key: string,
	id: number,
	name: string,
	about: string,
	price: number,
	art: string, -- its picture (shared/ui/IconArt) ...
	face: string, -- ... and the colour behind it
	badge: string?, -- a few letters on the picture
	gain: string?, -- what it brings, large on its card; packs say how much Cash is in them
	cash: number?, -- a pack of Cash, for a new player; it grows with what they earn (Actions.packCash)
	minutes: number?, -- a boost, for this long; only while the player plays
	share: number?, -- as for a pass
	gap: number?, -- the time between two clients is multiplied by this
	case: string?, -- an Encore case (config/cases): a paid random item, with rules of its own
}

-- Bought once. Never saved: Roblox is asked who has them, because a free trial or a refund ends them.
local passes: { Pass } = {
	{
		key = "cash2x",
		gain = "x2 Cash",
		id = 0,
		name = "2x Cash",
		price = 249,
		art = "double",
		face = "#6B4A1B",
		badge = "2x",
		about = "Every client pays double, in every city.",
		share = 1,
	},
	{
		key = "autopatch",
		gain = "Cables plug themselves",
		id = 0,
		name = "Auto-Patch",
		price = 149,
		art = "autopatch",
		face = "#245E5A",
		badge = "Auto",
		about = "All cables are plugged in for you, 8 per second. Works after your first session.",
	},
	{
		key = "slot",
		gain = "+1 waiting client",
		id = 0,
		name = "Extra Client Spot",
		price = 79,
		art = "sofa",
		face = "#3F3A5C",
		badge = "+1",
		about = "One more client can wait, on a sofa of their own.",
		places = 1,
	},
	{
		key = "vip",
		gain = "Gold trim and a sign",
		id = 0,
		name = "VIP Studio",
		price = 99,
		art = "vip",
		face = "#5A2440",
		badge = "VIP",
		about = "Gold trim on your plot and a VIP sign over your head. Looks only.",
	},
}

-- Bought as often as the player likes.
local products: { Product } = {
	{
		key = "cash_small",
		id = 0,
		name = "Tip jar",
		price = 49,
		art = "jar",
		face = "#2F5E58",
		about = "Cash, right away. Packs grow with your studios.",
		cash = 5000,
	},
	{
		key = "cash_medium",
		id = 0,
		name = "Record deal",
		price = 149,
		art = "deal",
		face = "#7A3A2A",
		about = "Cash, right away. Packs grow with your studios.",
		cash = 25000,
	},
	{
		key = "cash_large",
		id = 0,
		name = "World tour",
		price = 399,
		art = "tour",
		face = "#5B4420",
		about = "Cash, right away. Packs grow with your studios.",
		cash = 120000,
	},
	{
		key = "boost",
		gain = "+50% Cash",
		id = 0,
		name = "Hit song",
		price = 59,
		art = "hit",
		face = "#3E4F7A",
		badge = "30 min",
		about = "Clients pay 50% more for 30 minutes. The clock stops while you are away.",
		minutes = 30,
		share = 0.5,
	},
	{
		key = "rush",
		gain = "Clients 2x as fast",
		id = 0,
		name = "Rush hour",
		price = 29,
		art = "rush",
		face = "#5F3F6E",
		badge = "15 min",
		about = "Clients come twice as fast for 15 minutes. The clock stops while you are away.",
		minutes = 15,
		gap = 0.5,
	},
	{
		key = "case_guitar",
		id = 0,
		name = "Guitar Case",
		price = 199,
		art = "cases",
		face = "#5A3A26",
		about = "One legendary or mythic instrument. Each one raises the reputation you earn.",
		case = "guitar",
	},
	{
		key = "case_keyboard",
		id = 0,
		name = "Keyboard Case",
		price = 199,
		art = "cases",
		face = "#1F5A56",
		about = "One legendary or mythic instrument. Each one raises the reputation you earn.",
		case = "keyboard",
	},
	{
		key = "case_drums",
		id = 0,
		name = "Covered Drums",
		price = 199,
		art = "cases",
		face = "#6E2A22",
		about = "One legendary or mythic instrument. Each one raises the reputation you earn.",
		case = "drums",
	},
	{
		key = "case_sax",
		id = 0,
		name = "Sax Case",
		price = 199,
		art = "cases",
		face = "#6B4E17",
		about = "One legendary or mythic instrument. Each one raises the reputation you earn.",
		case = "sax",
	},
	{
		key = "case_violin",
		id = 0,
		name = "Violin Case",
		price = 199,
		art = "cases",
		face = "#57262A",
		about = "One legendary or mythic instrument. Each one raises the reputation you earn.",
		case = "violin",
	},
	{
		key = "case_mic",
		id = 0,
		name = "Mic Flight Case",
		price = 199,
		art = "cases",
		face = "#3A3A44",
		about = "One legendary or mythic instrument. Each one raises the reputation you earn.",
		case = "mic",
	},
}

return { passes = passes, products = products }
