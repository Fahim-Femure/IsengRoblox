-- Reads the lines TelemetryService prints ("[PlaytestData] {...}") and puts several sessions side by side.
-- Pure: the caller reads the files and brings the JSON decoder.
local Playtests = {}

local TAG = "[PlaytestData] "
local STAGES = { "practice_room", "band_room", "recording_studio", "pro_studio" }

-- The first {...} of a text, with its braces in balance; strings in it may hold braces too.
local function object(text: string): string?
	local depth, quoted, escaped = 0, false, false
	for i = 1, #text do
		local c = string.sub(text, i, i)
		if escaped then
			escaped = false
		elseif quoted then
			escaped = c == "\\"
			quoted = c ~= '"'
		elseif c == '"' then
			quoted = true
		elseif c == "{" then
			depth += 1
		elseif c == "}" then
			depth -= 1
			if depth == 0 then
				return string.sub(text, 1, i)
			end
		end
	end
	return nil
end

-- The sessions in a log, in the order they began. A session prints more than once; the last line counts.
function Playtests.read(log: string, decode: (string) -> any): { any }
	local order, byId = {}, {}
	local at = 1
	while true do
		local from, to = string.find(log, TAG, at, true)
		if not (from and to) then
			break
		end
		local stop = string.find(log, "\n", to, true) or #log + 1
		local text = object(string.sub(log, to + 1, stop - 1))
		local ok, data = pcall(function()
			return decode(text :: string)
		end)
		if text and ok and typeof(data) == "table" and data.id then
			if not byId[data.id] then
				table.insert(order, data.id)
			end
			byId[data.id] = data
		end
		at = stop
	end
	local list = {}
	for _, id in order do
		table.insert(list, byId[id])
	end
	return list
end

local function median(list: { number }): number?
	if #list == 0 then
		return nil
	end
	table.sort(list)
	local middle = #list // 2
	return if #list % 2 == 1 then list[middle + 1] else (list[middle] + list[middle + 1]) / 2
end

local function show(value: any, form: string?): string
	if value == nil then
		return "-"
	end
	return if typeof(value) == "number" then string.format(form or "%.0f", value) else tostring(value)
end

local function total(map: any): number
	local n = 0
	for _, value in map or {} do
		n += value
	end
	return n
end

-- One line per number, one column per session, and the middle one of all at the end.
local ROWS: { { name: string, form: string, of: (any) -> any } } = {
	{
		name = "minutes played",
		form = "%.1f",
		of = function(s)
			return s.seconds / 60
		end,
	},
	{
		name = "chose a plot (s)",
		form = "%.0f",
		of = function(s)
			return s.marks.plot
		end,
	},
	{
		name = "first buy after that (s)",
		form = "%.0f",
		of = function(s)
			return if s.marks.buy and s.marks.plot then s.marks.buy - s.marks.plot else nil
		end,
	},
	{
		name = "first cable after accepting (s)",
		form = "%.0f",
		of = function(s)
			return if s.marks.cable and s.marks.accept then s.marks.cable - s.marks.accept else nil
		end,
	},
	{
		name = "first pay (min)",
		form = "%.1f",
		of = function(s)
			return if s.marks.pay then s.marks.pay / 60 else nil
		end,
	},
	{
		name = "tutorial done (min)",
		form = "%.1f",
		of = function(s)
			return if s.marks.tutorial then s.marks.tutorial / 60 else nil
		end,
	},
	{
		name = "sessions played",
		form = "%.0f",
		of = function(s)
			return s.finish.sessions - s.before.sessions
		end,
	},
	{
		name = "Cash earned per minute",
		form = "%.0f",
		of = function(s)
			local given = s.earned.Onboarding or 0 -- the starting Cash is not earned
			return (total(s.earned) - given) / math.max(1, s.seconds / 60)
		end,
	},
	{
		name = "seconds per cable",
		form = "%.1f",
		of = function(s)
			return s.cables.seconds
		end,
	},
	{
		name = "cables that did not fit (%)",
		form = "%.0f",
		of = function(s)
			local failed = total(s.cables.failed)
			local all = failed + s.cables.plugs
			return if all > 0 then failed / all * 100 else nil
		end,
	},
	{
		name = "Suggest pressed",
		form = "%.0f",
		of = function(s)
			return s.cables.hints
		end,
	},
	{
		name = "client waits to be let in (s)",
		form = "%.0f",
		of = function(s)
			return s.waits.accept
		end,
	},
	{
		name = "let in to start (s)",
		form = "%.0f",
		of = function(s)
			return s.waits.start
		end,
	},
	{
		name = "store visits",
		form = "%.0f",
		of = function(s)
			return s.store.visits
		end,
	},
	{
		name = "seconds per store visit",
		form = "%.0f",
		of = function(s)
			return if s.store.visits > 0 then s.store.seconds / s.store.visits else nil
		end,
	},
	{
		name = "longest pause (s)",
		form = "%.0f",
		of = function(s)
			return s.pause.seconds
		end,
	},
}

local function pad(text: string, width: number): string
	return text .. string.rep(" ", math.max(0, width - #text))
end

function Playtests.describe(sessions: { any }): string
	if #sessions == 0 then
		return "No playtest data found. Play in Roblox Studio first, then press Stop."
	end
	local out = { string.format("%d sessions", #sessions), "" }
	local head = pad("", 34)
	for i in sessions do
		head ..= pad("#" .. i, 9)
	end
	table.insert(out, head .. "median")
	for _, row in ROWS do
		local text, values = pad(row.name, 34), {}
		for _, s in sessions do
			local value = row.of(s)
			text ..= pad(show(value, row.form), 9)
			if value then
				table.insert(values, value)
			end
		end
		table.insert(out, text .. show(median(values), row.form))
	end

	table.insert(out, "")
	table.insert(out, "Studios, minutes played in all sessions together")
	for _, id in STAGES do
		local text, values = pad("  " .. id, 34), {}
		for _, s in sessions do
			local minutes = nil
			for _, studio in s.studios do
				minutes = if studio.id == id then studio.played / 60 else minutes
			end
			text ..= pad(show(minutes, "%.1f"), 9)
			if minutes then
				table.insert(values, minutes)
			end
		end
		table.insert(out, text .. show(median(values), "%.1f"))
	end

	table.insert(out, "")
	table.insert(out, "Clients, all sessions: came, let in, declined, went home, paid, great, poor")
	local kinds, names = {}, {}
	for _, s in sessions do
		for id, count in s.clients do
			if not kinds[id] then
				kinds[id] = {}
				table.insert(names, id)
			end
			for key, value in count do
				kinds[id][key] = (kinds[id][key] or 0) + value
			end
		end
	end
	table.sort(names, function(a, b)
		return (kinds[a].came or 0) > (kinds[b].came or 0)
	end)
	for _, id in names do
		local text = pad("  " .. id, 34)
		for _, key in { "came", "accepted", "declined", "lost", "paid", "great", "poor" } do
			text ..= pad(show(kinds[id][key] or 0), 7)
		end
		table.insert(out, text)
	end

	table.insert(out, "")
	table.insert(out, "Where they stopped")
	for i, s in sessions do
		table.insert(
			out,
			string.format(
				"  #%d  last did %s, %.0f s before leaving; tutorial step %s; %d Cash, reputation %d, stage %d; longest pause after %s at %.1f min",
				i,
				s.last.what,
				s.last.ago,
				show(s.step),
				s.finish.cash,
				s.finish.reputation,
				s.finish.stage,
				s.pause.after,
				s.pause.at / 60
			)
		)
	end
	for _, group in
		{
			{ "Cables that did not fit", "cables", "failed" },
			{ "Clients who could not be let in", "refused" },
		}
	do
		local counts, codes = {}, {}
		for _, s in sessions do
			local map = if group[3] then s[group[2]][group[3]] else s[group[2]]
			for code, n in map do
				if not counts[code] then
					counts[code] = 0
					table.insert(codes, code)
				end
				counts[code] += n
			end
		end
		if #codes > 0 then
			table.sort(codes, function(a, b)
				return counts[a] > counts[b]
			end)
			table.insert(out, "")
			table.insert(out, group[1])
			for _, code in codes do
				table.insert(out, string.format("  %s %d", pad(code, 32), counts[code]))
			end
		end
	end
	return table.concat(out, "\n")
end

return Playtests
