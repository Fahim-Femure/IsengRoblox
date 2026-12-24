--!strict
-- What the passes and products in config/robux do (GDD 8). Pure. `perks`: the passes a player has now, by key;
-- `boosts`: seconds left of each boost, by key.
local config = require("../config/robux")

export type Perks = { [string]: boolean }
export type Boosts = { [string]: number }

local MAX_SECONDS = 1e7
local MAX_ID = 100 -- characters of a purchase id

local Robux = {}

local productByKey: { [string]: config.Product } = {}
for _, product in config.products do
	productByKey[product.key] = product
end

local preview = false

-- Shows everything as if it was for sale, on an admin's own screen (RobuxController). Never on the server.
function Robux.setPreview(on: boolean)
	preview = on
end

-- The entries that exist on Roblox.
function Robux.onSale(list: { any }): { any }
	local sale = {}
	for _, entry in list do
		if entry.id > 0 or preview then
			table.insert(sale, entry)
		end
	end
	return sale
end

function Robux.isOpen(): boolean
	return #Robux.onSale(config.passes) + #Robux.onSale(config.products) > 0
end

local function find(list: { any }, id: number): any?
	for _, entry in Robux.onSale(list) do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

function Robux.passOf(id: number): config.Pass?
	return find(config.passes, id)
end

function Robux.productOf(id: number): config.Product?
	return find(config.products, id)
end

function Robux.get(productKey: string): config.Product?
	return productByKey[productKey]
end

-- The smallest pack of Cash that covers `missing`, or the largest there is. Nil if none is for sale.
function Robux.packFor(missing: number): config.Product?
	local best: config.Product? = nil
	for _, product in Robux.onSale(config.products) do
		if product.cash then
			local cash = best and best.cash or 0
			local better = if cash >= missing
				then product.cash >= missing and product.cash < cash
				else product.cash > cash
			best = if better then product else best
		end
	end
	return best
end

-- What clients pay on top, as a share.
function Robux.payShare(perks: Perks, boosts: Boosts): number
	local share = 0
	for _, pass in config.passes do
		share += if perks[pass.key] then pass.share or 0 else 0
	end
	for key in boosts do
		local product = productByKey[key]
		share += product and product.share or 0
	end
	return share
end

-- Places in the waiting line on top of the usual ones.
function Robux.places(perks: Perks): number
	local places = 0
	for _, pass in config.passes do
		places += if perks[pass.key] then pass.places or 0 else 0
	end
	return places
end

-- What the time between two ordinary clients is multiplied by.
function Robux.gapMult(boosts: Boosts): number
	local mult = 1
	for key in boosts do
		local product = productByKey[key]
		mult *= product and product.gap or 1
	end
	return mult
end

-- Saves, without what cannot be right.
function Robux.restoreBoosts(raw: any): Boosts
	local boosts: Boosts = {}
	for key, product in productByKey do
		local left = if typeof(raw) == "table" then raw[key] else nil
		if product.minutes and typeof(left) == "number" and left > 0 then -- false for NaN
			boosts[key] = math.min(left, MAX_SECONDS)
		end
	end
	return boosts
end

function Robux.restoreReceipts(raw: any, keep: number): { string }
	local receipts = {}
	for _, id in if typeof(raw) == "table" then raw else {} do
		if typeof(id) == "string" and #id <= MAX_ID then
			table.insert(receipts, id)
		end
	end
	while #receipts > keep do
		table.remove(receipts, 1)
	end
	return receipts
end

return Robux
