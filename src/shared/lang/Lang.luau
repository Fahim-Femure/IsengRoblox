--!strict
-- The language on the player's screen (D74). The game is written in English; `text` gives the same words in the chosen
-- language, or the English ones where the dictionary has none. Pure: the client decides which language it is.
--
-- A key of a dictionary is the English text. In it %s stands for any words (translated by themselves) and %d for a
-- number; %1, %2, ... in the translation say where they go. What is made of several lines, sentences or a list of
-- things is translated piece by piece.
local Lang = {}

export type Code = "en" | "id"

local DICTIONARIES: { [string]: { [string]: string } } = { id = require("./id") }
local DEEPEST = 8 -- words within words within words
local MOST = 3000 -- texts remembered; clocks and amounts of Cash make new ones all the time

type Rule = { pattern: string, out: string, loose: { boolean }, weight: number }
type Book = { exact: { [string]: string }, byStart: { [string]: { Rule } }, rest: { Rule } }

local current: string = "en"
local books: { [string]: Book } = {}
local known: { [string]: string } = {}
local english: { [string]: string } = {} -- the way back
local remembered = 0
local listeners: { () -> () } = {}

local function escape(literal: string): string
	return (string.gsub(literal, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

local function ruleOf(key: string, out: string): (Rule, string)
	local pattern, at, loose, weight = "^", 1, {}, 0
	local start: string? = nil
	while true do
		local from, to, kind = string.find(key, "%%([sd])", at)
		local literal = string.sub(key, at, (from or #key + 1) - 1)
		start = start or literal
		pattern ..= escape(literal)
		weight += #literal
		if not (from and to) then
			break
		end
		table.insert(loose, kind == "s")
		pattern ..= if kind == "s" then "(.-)" else "([%d%.,]+)"
		at = to + 1
	end
	return { pattern = pattern .. "$", out = out, loose = loose, weight = weight }, start or ""
end

local function heavier(a: Rule, b: Rule): boolean
	return a.weight > b.weight
end

local function bookOf(code: string): Book?
	local words = DICTIONARIES[code]
	if not words then
		return nil
	elseif books[code] then
		return books[code]
	end
	local book: Book = { exact = {}, byStart = {}, rest = {} }
	for key, out in words do
		if string.find(key, "%%[sd]") then
			local rule, start = ruleOf(key, out)
			if #start >= 2 then
				local two = string.sub(start, 1, 2)
				book.byStart[two] = book.byStart[two] or {}
				table.insert(book.byStart[two], rule)
			else
				table.insert(book.rest, rule)
			end
		else
			book.exact[key] = out
		end
	end
	-- The one that says the most comes first: "The %s needs power." before "The %s".
	for _, rules in book.byStart do
		table.sort(rules, heavier)
	end
	table.sort(book.rest, heavier)
	books[code] = book
	return book
end

local resolve: (book: Book, text: string, depth: number) -> string?

local function byRules(book: Book, rules: { Rule }?, text: string, depth: number): string?
	for _, rule in rules or {} do
		local found = { string.match(text, rule.pattern) }
		local fits = #found > 0
		for i, piece in found do
			-- Words in the middle of a sentence never run on into the next one.
			if
				rule.loose[i] and (piece == "" or string.find(piece, "[%.!%?] ") or string.find(piece, "\n"))
			then
				fits = false
			end
		end
		if fits then
			for i, piece in found do
				if rule.loose[i] then
					found[i] = resolve(book, piece, depth + 1) or piece
				end
			end
			return (
				string.gsub(rule.out, "%%(%d)", function(n)
					return found[tonumber(n) :: number] or ""
				end)
			)
		end
	end
	return nil
end

-- One thing or one sentence, as it stands in the dictionary.
local function whole(book: Book, text: string, depth: number): string?
	return book.exact[text]
		or byRules(book, book.byStart[string.sub(text, 1, 2)], text, depth)
		or byRules(book, book.rest, text, depth)
end

-- Splits at `mark` (a pattern; `cut` characters of it belong to the piece before), and translates the pieces.
local function inPieces(
	book: Book,
	text: string,
	depth: number,
	mark: string,
	cut: number,
	joint: (string) -> string
): string?
	if not string.find(text, mark) then
		return nil
	end
	local out, at, changed = "", 1, false
	while true do
		local from, to = string.find(text, mark, at)
		local last = if from then from - 1 + cut else #text
		local piece = string.sub(text, at, last)
		local said = resolve(book, piece, depth + 1)
		changed = changed or said ~= nil
		out ..= said or piece
		if not (from and to) then
			break
		end
		out ..= joint(string.sub(text, last + 1, to))
		at = to + 1
	end
	return if changed then out else nil
end

local function same(mark: string): string
	return mark
end

resolve = function(book: Book, text: string, depth: number): string?
	if depth > DEEPEST or not string.find(text, "%a") then
		return nil
	end
	local found = whole(book, text, depth)
	if found then
		return found
	end
	-- Who has a mouse reads "Click" where the dictionary says "Tap" (tutorial/Words).
	local tap = string.gsub(string.gsub(text, "%f[%a]Click%f[%A]", "Tap"), "%f[%a]click%f[%A]", "tap")
	if tap ~= text then
		local said = resolve(book, tap, depth + 1)
		return if said then (string.gsub(string.gsub(said, "Ketuk", "Klik"), "ketuk", "klik")) else nil
	end
	local pieces = inPieces(book, text, depth, "\n", 0, same)
		or inPieces(book, text, depth, "[%.!%?] ", 1, same)
	if pieces then
		return pieces
	end
	-- The same words with a full stop behind them, or without the one they have.
	local body, stop = string.match(text, "^(.+)([%.,:])$")
	if body and stop then
		local said = resolve(book, body, depth + 1)
		return if said then said .. stop else nil
	end
	-- Something and its socket: "Electric Guitar Out".
	for at in string.gmatch(text, "() ") do
		local thing = book.exact[string.sub(text, 1, (at :: any) - 1)]
		local label = thing and whole(book, string.sub(text, (at :: any) + 1), depth + 1)
		if thing and label then
			return thing .. " " .. label
		end
	end
	pieces = inPieces(book, text, depth, ", ", 0, same)
		or inPieces(book, text, depth, " and ", 0, function()
			return Lang.AND[current] or " and "
		end)
	if pieces then
		return pieces
	end
	-- More than one of a thing.
	return if string.sub(text, -1) == "s" then whole(book, string.sub(text, 1, -2), depth + 1) else nil
end

Lang.AND = { id = " dan " } :: { [string]: string }

-- The words in the language of the player. `context`: for an English word that means two things; the dictionary has it
-- as "word|context".
function Lang.text(value: string, context: string?): string
	local book = if current ~= "en" then bookOf(current) else nil
	if not book or value == "" then
		return value
	end
	local special = if context then book.exact[value .. "|" .. context] else nil
	if special then
		return special
	elseif known[value] then
		return known[value]
	end
	local said = resolve(book, value, 0) or value
	if remembered >= MOST then
		table.clear(known)
		table.clear(english)
		remembered = 0
	end
	known[value] = said
	remembered += 1
	-- What is translated already stays as it is when it comes by again.
	if not book.exact[said] then
		known[said] = said
	end
	if said ~= value then
		english[said] = value
	end
	return said
end

-- What a translated text was before, or the text itself.
function Lang.english(said: string): string
	return english[said] or said
end

function Lang.get(): string
	return current
end

-- "id-id" is how Roblox writes Indonesian; every other locale gets English.
function Lang.ofLocale(locale: string): string
	local code = string.lower(string.match(locale, "^%a+") or "")
	return if DICTIONARIES[code] then code else "en"
end

function Lang.set(code: string)
	if code == current or (code ~= "en" and not DICTIONARIES[code]) then
		return
	end
	current = code
	table.clear(known)
	remembered = 0
	for _, listener in listeners do
		listener()
	end
end

function Lang.onChanged(listener: () -> ())
	table.insert(listeners, listener)
end

return Lang
