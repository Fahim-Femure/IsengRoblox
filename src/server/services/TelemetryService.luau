--!strict
-- Telemetry (GDD 12.6, D27 K5, D45). Keeps a report of what each player does (lib/SessionReport) and gives
-- it out twice: as a line of JSON in the output, for playtests in Studio (tools/report), and as a few events
-- for Roblox's analytics, which only takes them from the published game.
--
-- The other services tell it what happens through `note`; it never tells them anything, and no failure in
-- here may reach the game.
local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lib = script.Parent.Parent:WaitForChild("lib")
local Actions = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("game"):WaitForChild("Actions") :: ModuleScript
) :: any
local RateLimit = require(lib:WaitForChild("RateLimit") :: ModuleScript) :: any
local SessionReport = require(lib:WaitForChild("SessionReport") :: ModuleScript) :: any
local EconomyService = require(script.Parent:WaitForChild("EconomyService") :: ModuleScript) :: any
local PlotService = require(script.Parent:WaitForChild("PlotService") :: ModuleScript) :: any
local SaveService = require(script.Parent:WaitForChild("SaveService") :: ModuleScript) :: any

local TICK_SECONDS = 10
local PRINT_SECONDS = 300 -- so a crash loses little

local TelemetryService = {}

type Entry = { report: any, id: string, printed: number, prints: number }
local entries: { [Player]: Entry } = {}
local count = 0

local function safe(fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn("[TelemetryService] " .. tostring(err))
	end
end

-- Up to three words to break an event down by.
local function fields(...: string): { [string]: string }
	local keys = Enum.AnalyticsCustomFieldKeys
	local names = { keys.CustomField01.Name, keys.CustomField02.Name, keys.CustomField03.Name }
	local out = {}
	for i, value in { ... } do
		out[names[i]] = value
	end
	return out
end

local function event(player: Player, name: string, value: number, custom: { [string]: string }?)
	safe(function()
		AnalyticsService:LogCustomEvent(player, name, value, custom)
	end)
end

local function summaryOf(player: Player, entry: Entry): any?
	local data = SaveService.get(player)
	if not data then
		return nil
	end
	local summary = SessionReport.summary(entry.report, os.clock(), {
		cash = data.cash,
		reputation = data.reputation,
		sessions = data.stats.sessions,
		stage = Actions.stageOf(data, EconomyService.context()),
	})
	summary.id, summary.at = entry.id, os.time()
	return summary
end

local function printData(entry: Entry, summary: any)
	entry.prints += 1
	for _, line in SessionReport.lines(entry.id, entry.prints, HttpService:JSONEncode(summary)) do
		print(line)
	end
end

-- Runs `fn(report, now)` for this player, if there is one.
local function with(player: Player, fn: (report: any, now: number) -> ())
	local entry = entries[player]
	if entry then
		safe(function()
			fn(entry.report, os.clock())
		end)
	end
end

local function say(player: Player, text: string)
	print("[Playtest] " .. player.Name .. " " .. text)
end

-- What happened -> what it does to the report.
local notes: { [string]: (r: any, now: number, player: Player, a: any, b: any, c: any) -> () } = {
	-- archetype id
	came = function(r, _, _, archetypeId)
		SessionReport.client(r, archetypeId).came += 1
	end,
	declined = function(r, _, _, archetypeId)
		SessionReport.client(r, archetypeId).declined += 1
	end,
	lost = function(r, _, _, archetypeId)
		SessionReport.client(r, archetypeId).lost += 1
	end,
	-- by the player, not the receptionist: archetype id, seconds in the line
	accepted = function(r, now, _, archetypeId, waited)
		SessionReport.accepted(r, now, archetypeId, waited)
	end,
	-- by the player: seconds since the client was let in
	started = function(r, _, _, seconds)
		SessionReport.started(r, seconds)
	end,
	-- error code
	refused = function(r, _, _, code)
		SessionReport.refused(r, code)
	end,
	-- what Actions.settle returned, with the archetype id
	settled = function(r, now, _, result)
		SessionReport.settled(r, now, result.archetypeId, result.tier, result.pay)
	end,
	-- the result of signal/Wiring
	cable = function(r, now, player, result)
		SessionReport.cable(r, now, if result.ok then {} else result.errors)
		if r.plugs == 1 and result.ok then
			say(player, string.format("first cable at %.0f s", now - r.start))
		end
	end,
	unplug = function(r)
		r.unplugs += 1
	end,
	hint = function(r)
		r.hints += 1
	end,
	-- the first gear was placed for the player
	setUp = function(r, now)
		SessionReport.mark(r, now, "setUp")
	end,
	-- whether they are in the Music Store now
	store = function(r, now, _, inside)
		SessionReport.store(r, now, inside)
	end,
	-- studio id
	built = function(r, now, player, studioId)
		local played = SaveService.get(player).stats.seconds
		SessionReport.built(r, now, studioId, played)
		say(player, string.format("built %s after %.1f minutes of play", studioId, played / 60))
		event(player, "StudioBuiltMinutes", played / 60, fields(studioId))
	end,
	-- key of a pass or product (config/robux), Robux paid (0: a pass, which does not say)
	robux = function(_, _, player, key, paid)
		say(player, "bought " .. key)
		event(player, "RobuxPurchase", paid, fields(key))
	end,
	-- the new city, how often the player moved in all, Brand Equity earned
	moved = function(_, _, player, cityId, moves, equity)
		local played = SaveService.get(player).stats.seconds
		say(player, string.format("moved to %s after %.1f minutes of play", cityId, played / 60))
		event(player, "CityMoved", moves, fields(cityId, "Equity " .. equity))
	end,
	-- how many steps are done, the id of the last one, whether that was all
	tutorial = function(r, now, player, index, stepId, done)
		SessionReport.step(r, now, stepId)
		safe(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, index, stepId)
		end)
		if done then
			SessionReport.mark(r, now, "tutorial")
			say(player, string.format("finished the tutorial at %.1f min", (now - r.start) / 60))
		end
	end,
}

function TelemetryService.note(player: Player, kind: string, a: any?, b: any?, c: any?)
	with(player, function(r, now)
		notes[kind](r, now, player, a, b, c)
	end)
end

local function finish(player: Player)
	local entry = entries[player]
	local summary = entry and summaryOf(player, entry)
	entries[player] = nil
	if not (entry and summary) then
		return
	end
	printData(entry, summary)
	say(
		player,
		string.format(
			"SUMMARY %.1f min, %d sessions, %d cables, last did %s",
			summary.seconds / 60,
			summary.finish.sessions - summary.before.sessions,
			summary.cables.plugs,
			summary.last.what
		)
	)
	local stage = "Stage " .. summary.finish.stage
	event(player, "SessionMinutes", summary.seconds / 60, fields(stage))
	event(
		player,
		"LeftAfter",
		summary.last.ago,
		fields(summary.last.what, stage, "Step " .. tostring(summary.step))
	)
	-- Counted up over the session, one event per kind: there is a limit per minute.
	for archetypeId, c in summary.clients do
		if c.declined + c.lost > 0 then
			event(player, "ClientTurnedAway", c.declined + c.lost, fields(archetypeId, stage))
		end
		if c.paid > 0 then
			event(player, "ClientPaid", c.paid, fields(archetypeId, stage))
		end
	end
	for code, n in summary.cables.failed do
		event(player, "CableRefused", n, fields(code))
	end
end

function TelemetryService.init()
	SaveService.onLoaded(function(player, data)
		count += 1
		entries[player] = {
			id = string.format("%d-%d", os.time(), count),
			printed = os.clock(),
			prints = 0,
			report = SessionReport.new(os.clock(), {
				sessions = data.stats.sessions,
				stage = Actions.stageOf(data, EconomyService.context()),
				played = data.stats.seconds,
			}),
		}
	end)
	PlotService.onClaimed(function(player)
		with(player, function(r, now)
			if SessionReport.mark(r, now, "plot") then
				say(player, string.format("has a plot at %.0f s", now - r.start))
			end
		end)
	end)
	EconomyService.onCash(function(player, spent, amount, kind, sku)
		with(player, function(r, now)
			local first = r.marks.buy == nil
			SessionReport.cash(r, now, spent, amount, kind, sku)
			if first and r.marks.buy and r.marks.plot then
				local seconds = r.marks.buy - r.marks.plot
				say(player, string.format("first purchase %.0f s after getting the plot", seconds))
				event(player, "FirstPurchaseSeconds", seconds)
			end
		end)
	end)
	RateLimit.onAllowed(function(player, key)
		with(player, function(r, now)
			SessionReport.action(r, now, key)
		end)
	end)
	SaveService.onRemoving(finish)
end

function TelemetryService.start()
	while true do
		task.wait(TICK_SECONDS)
		for player, entry in entries do
			local data = SaveService.get(player)
			if data then
				data.stats.seconds += TICK_SECONDS
			end
			if os.clock() - entry.printed >= PRINT_SECONDS then
				entry.printed = os.clock()
				safe(function()
					local summary = summaryOf(player, entry)
					if summary then
						printData(entry, summary)
					end
				end)
			end
		end
	end
end

return TelemetryService
