--!strict
-- Decides once and for all whether a trade happened (GDD 16.3), and keeps the record of it. The saves of the two players
-- are two entries in the data store, which nothing writes together. So both saves first say what is held for the trade
-- (trade/Swap), and then one write here decides: whoever writes first for an id is right, and every later question gets
-- the same answer, on any server. The server that runs the trade is the only one that ever asks for "done"; whoever
-- finds held things in a save that just loaded asks for "undone".
--
-- Pure but for the store it is given.
export type Verdict = "done" | "undone"
export type Store = { UpdateAsync: (self: any, key: string, transform: (old: any) -> ...any) -> any }
export type Book = {
	store: Store?,
	memory: { [string]: Verdict }?, -- decides here when the store does not answer; only for Studio
}

local TradeBook = {}

-- `inMemory`: go on without the store, never in the live game.
function TradeBook.new(store: Store?, inMemory: boolean): Book
	return { store = store, memory = if inMemory then {} else nil }
end

-- What was decided, by this call or before it. Nil if nobody knows right now, with what the store said: then ask again,
-- because the write may have gone through all the same. `record`: who gave what; `users`: whose it is, for Roblox. Yields.
function TradeBook.decide(
	book: Book,
	id: string,
	wish: Verdict,
	record: { [string]: any }?,
	users: { number }?
): (Verdict?, string?)
	local verdict: Verdict? = nil
	local ok, err = pcall(function()
		(book.store :: Store):UpdateAsync(id, function(old)
			verdict = nil
			if old ~= nil then
				if typeof(old) == "table" and (old.state == "done" or old.state == "undone") then
					verdict = old.state
				end
				return nil
			end
			verdict = wish
			local entry = table.clone(record or {})
			entry.state = wish
			return entry, users
		end)
	end)
	if ok then
		return verdict, if verdict then nil else "the record of trade " .. id .. " cannot be read"
	end
	local memory = book.memory
	if not memory then
		return nil, tostring(err)
	end
	memory[id] = memory[id] or wish
	return memory[id], nil
end

return TradeBook
