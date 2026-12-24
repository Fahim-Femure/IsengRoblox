--!strict
-- M0 playtest metrics (PLAYTEST_M0.md). Prints to the Output window; no data leaves the server.
-- Counts only what reaches the server: taps the client already rejects locally are not counted.
local Players = game:GetService("Players")

type Metrics = {
	start: number,
	firstConnect: number?,
	allSet: number?,
	bestScore: number,
	connects: number,
	failed: number,
	unplugs: number,
	hints: number,
	errors: { [string]: number },
	warnings: number,
}

local metrics: { [Player]: Metrics } = {}

local PlaytestLog = {}

local function elapsed(m: Metrics): number
	return os.clock() - m.start
end

local function log(player: Player, text: string)
	print(string.format("[Playtest] %s %s", player.Name, text))
end

function PlaytestLog.begin(player: Player)
	metrics[player] = {
		start = os.clock(),
		firstConnect = nil,
		allSet = nil,
		bestScore = 0,
		connects = 0,
		failed = 0,
		unplugs = 0,
		hints = 0,
		errors = {},
		warnings = 0,
	}
	log(player, "started")
end

function PlaytestLog.claimed(player: Player, plotIndex: number)
	local m = metrics[player]
	if m then
		log(player, string.format("has plot %d at %.1f s", plotIndex + 1, elapsed(m)))
	end
end

function PlaytestLog.connect(player: Player, result: any)
	local m = metrics[player]
	if not m then
		return
	end
	if result.ok then
		m.connects += 1
		m.warnings += #result.warnings
		if m.firstConnect == nil then
			m.firstConnect = elapsed(m)
			log(player, string.format("first connection at %.1f s", m.firstConnect :: number))
		end
	else
		m.failed += 1
		for _, code in result.errors do
			m.errors[code] = (m.errors[code] or 0) + 1
		end
	end
end

function PlaytestLog.unplug(player: Player)
	local m = metrics[player]
	if m then
		m.unplugs += 1
	end
end

function PlaytestLog.hint(player: Player)
	local m = metrics[player]
	if m then
		m.hints += 1
	end
end

-- Called with every snapshot sent to the player.
function PlaytestLog.state(player: Player, snap: any)
	local m = metrics[player]
	if not m then
		return
	end
	m.bestScore = math.max(m.bestScore, snap.signalScore)
	if m.allSet == nil then
		for _, item in snap.items do
			if not item.complete then
				return
			end
		end
		m.allSet = elapsed(m)
		log(
			player,
			string.format(
				"all set (client fully served) at %.1f s, signal %d",
				m.allSet :: number,
				math.floor(snap.signalScore + 0.5)
			)
		)
	end
end

function PlaytestLog.finish(player: Player)
	local m = metrics[player]
	if not m then
		return
	end
	metrics[player] = nil
	local errorParts = {}
	for code, count in m.errors do
		table.insert(errorParts, code .. "=" .. count)
	end
	table.sort(errorParts)
	local function seconds(value: number?): string
		return if value then string.format("%.1f s", value) else "never"
	end
	log(
		player,
		string.format(
			"SUMMARY session %.1f s | first connection %s | all set %s | best signal %d | connects %d, failed %d, unplugs %d, hints %d, level warnings %d | errors: %s",
			elapsed(m),
			seconds(m.firstConnect),
			seconds(m.allSet),
			math.floor(m.bestScore + 0.5),
			m.connects,
			m.failed,
			m.unplugs,
			m.hints,
			m.warnings,
			if #errorParts > 0 then table.concat(errorParts, ", ") else "none"
		)
	)
end

Players.PlayerRemoving:Connect(PlaytestLog.finish)

return PlaytestLog
