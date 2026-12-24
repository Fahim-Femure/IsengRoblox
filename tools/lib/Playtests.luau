-- Reads the lines TelemetryService prints (SessionReport.lines) and puts several sessions side by side.
-- Pure: the caller reads the files and brings the JSON decoder.
local Playtests = {}

local STAGES = { "practice_room", "band_room", "recording_studio", "pro_studio" }

-- The sessions in a log, in the order they began, and how many could not be read. A session prints more
-- than once; the last print that is whole counts.
function Playtests.read(log: string, decode: (string) -> any): ({ any }, number)
	local order, byId, prints = {}, {}, {}
	for id, print, part, parts, text in
		string.gmatch(log, "%[PlaytestData%] (%S+)#(%d+) (%d+)/(%d+) <([^>\n]*)>")
	do
		if byId[id] == nil then
			byId[id] = false
			table.insert(order, id)
		end
		local key = id .. "#" .. print
		local pieces = prints[key] or {}
		prints[key] = pieces
		pieces[tonumber(part) :: number] = text
		if #pieces == tonumber(parts) then
			local ok, data = pcall(function()
				return decode(table.concat(pieces)) -- fails if a part is missing in between
			end)
			if ok and typeof(data) == "table" then
				byId[id] = data
			end
		end
	end
	local list, broken = {}, 0
	for _, id in order do
		if byId[id] then
			table.insert(list, byId[id])
		else
			broken += 1
		end
	end
	return list, broken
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

-- Seconds from one tutorial step to the next.
local function between(s: any, from: string, to: string): number?
	local steps = s.steps or {} -- sessions printed before D46 have none
	return if steps[from] and steps[to] then steps[to] - steps[from] else nil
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
		name = "buying the first gear (s)",
		form = "%.0f",
		of = function(s)
			return between(s, "claim_plot", "buy_gear")
		end,
	},
	{
		name = "placing the first gear (s)",
		form = "%.0f",
		of = function(s)
			return between(s, "buy_gear", "place_gear")
		end,
	},
	{
		name = "pressed Set up at (s)",
		form = "%.0f",
		of = function(s)
			return s.marks.setUp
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
