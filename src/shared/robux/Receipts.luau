--!strict
-- Pays out a purchase exactly once. Roblox asks again and again until it hears that a purchase is done, on
-- another server too, and it keeps the money either way. So the purchase id is written into the player's save
-- together with what it brought, and Roblox hears "done" only once that save is in the data store. A save that
-- has the id is never paid twice; a save that lost the id has lost what it brought as well, and is paid again.
export type Ports = {
	data: () -> any?, -- the player's live data, nil once their session is over
	saved: () -> any?, -- as it is in the data store
	save: () -> (), -- yields until a save went through, failed or was given up
	grant: (data: any, productKey: string) -> boolean, -- never yields
}

local Receipts = {}

Receipts.KEEP = 100 -- purchases a save remembers

-- True: done for good. False: not now, Roblox asks again later.
function Receipts.process(purchaseId: string, productKey: string, ports: Ports): boolean
	local data = ports.data()
	if not data then
		return false
	end
	if not table.find(data.receipts, purchaseId) then
		-- Nothing yields between these two.
		local ok, granted = pcall(ports.grant, data, productKey)
		if not (ok and granted) then
			return false
		end
		table.insert(data.receipts, purchaseId)
		while #data.receipts > Receipts.KEEP do
			table.remove(data.receipts, 1)
		end
	end
	while ports.data() == data do
		local saved = ports.saved()
		if saved and saved.receipts and table.find(saved.receipts, purchaseId) then
			return true
		end
		ports.save()
	end
	return false
end

return Receipts
