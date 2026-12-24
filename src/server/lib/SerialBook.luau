--!strict
-- Hands out the numbers of limited pieces, across all servers (GDD 16.0): one counter per piece in a data
-- store, raised with UpdateAsync, which starts over if another server was faster. So a number is never given
-- twice and never goes past the supply. If a call fails, its number may have been taken all the same: it is
-- then skipped for good. A gap harms nobody, a second piece with the same number would.
--
-- Pure but for the store it is given.
export type Store = {
	UpdateAsync: (self: any, key: string, transform: (old: any) -> any) -> any,
	GetAsync: (self: any, key: string) -> any,
}
export type Book = {
	store: Store,
	memory: { [string]: number }?, -- counts here when the store does not answer; only for Studio
}
export type TakeError = "SOLD_OUT" | "OFFLINE"

local SerialBook = {}

-- `inMemory`: go on without the store. The numbers then mean nothing, so never in the live game.
function SerialBook.new(store: Store, inMemory: boolean): Book
	return { store = store, memory = if inMemory then {} else nil }
end

-- How many were given out, or nil if what the store holds is no count.
local function countOf(value: any): number?
	if value == nil then
		return 0
	end
	if typeof(value) ~= "number" or value < 0 or value ~= math.floor(value) then
		return nil
	end
	return value
end

-- The next number of a piece, or nil with the reason and, if a call failed, what the store said. Yields.
function SerialBook.take(book: Book, id: string, supply: number): (number?, TakeError?, string?)
	local err: TakeError? = nil
	local ok, value = pcall(function()
		return book.store:UpdateAsync(id, function(old)
			local count = countOf(old)
			if count == nil then
				err = "OFFLINE" -- starting over would give numbers out twice
				return nil
			elseif count >= supply then
				err = "SOLD_OUT"
				return nil
			end
			return count + 1
		end)
	end)
	if ok then
		if err then
			return nil, err, nil
		end
		return value, nil, nil
	end
	local memory = book.memory
	if not memory then
		return nil, "OFFLINE", tostring(value)
	end
	local count = memory[id] or 0
	if count >= supply then
		return nil, "SOLD_OUT", nil
	end
	memory[id] = count + 1
	return count + 1, nil, nil
end

-- How many are left, or nil if nobody knows right now. Yields.
function SerialBook.left(book: Book, id: string, supply: number): number?
	local ok, value = pcall(function()
		return book.store:GetAsync(id)
	end)
	local count: number? = nil
	if ok then
		count = countOf(value)
	elseif book.memory then
		count = book.memory[id] or 0
	end
	return if count then math.max(0, supply - count) else nil
end

return SerialBook
