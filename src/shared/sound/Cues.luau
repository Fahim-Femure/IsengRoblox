--!strict
-- Which sound belongs to what the server has just said (PLAN_SUARA.md). Pure: client/world/Sfx plays them, config/sounds
-- says how loud. What is refused has no sound here: the message about it does (Cues.message).
local Cues = {}

-- Every sound there is.
Cues.ALL = {
	"click",
	"toggle",
	"wrong",
	"warn",
	"good",
	"step",
	"buy",
	"sell",
	"paid",
	"reward",
	"upgrade",
	"hire",
	"rare",
	"robux",
	"rise",
	"land",
	"place",
	"lift",
	"leave",
	"grab",
	"plug",
	"unplug",
	"ready",
	"arrive",
	"band",
	"accept",
	"session",
	"ask",
	"deal",
	"teleport",
}

-- By the action of an ActionResult (shared/Remotes). Not here: "case", whose scene has its own track, and "place" and
-- "relocate", which are heard where the thing lands (client/world/Assemble).
local DONE: { [string]: string } = {
	accept = "accept",
	bandGear = "rare",
	bonus = "upgrade",
	build = "buy",
	buy = "buy",
	display = "place",
	duty = "toggle",
	hire = "hire",
	move = "teleport",
	quest = "reward",
	questsPaid = "reward",
	robux = "robux",
	sell = "sell",
	sellGear = "sell",
	setUp = "good",
	start = "session",
	style = "upgrade",
	train = "upgrade",
	travel = "teleport",
	unplace = "lift",
}

function Cues.result(action: any, ok: any, _err: any?, detail: any?): string?
	if not ok then
		return nil
	elseif action == "trade" then
		return if type(detail) == "table" then "deal" else nil -- what the player got; without it nothing was traded
	end
	return DONE[action]
end

-- `before`, `after`: two SignalStates of one studio.
function Cues.cables(before: any?, after: any): { string }
	local list = {}
	if before then
		local change = #after.connections - #before.connections
		if change ~= 0 then
			table.insert(list, if change > 0 then "plug" else "unplug")
		end
		if after.ready and not before.ready then
			table.insert(list, "ready")
		end
	end
	return list
end

-- Two ClientStates: somebody new wants to come.
function Cues.clients(before: any?, after: any): string?
	if not before then
		return nil
	end
	local known = {}
	for _, w in before.waiting do
		known[w.id] = true
	end
	local cue = nil
	for _, w in after.waiting do
		if not known[w.id] then
			if w.special then
				return "band"
			end
			cue = "arrive"
		end
	end
	return cue
end

local function keysOf(side: any): string
	local keys = {}
	for _, item in side.items do
		table.insert(keys, item.key)
	end
	table.sort(keys)
	return table.concat(keys, " ")
end

-- Two TradeStates: what the other player does.
function Cues.trade(before: any?, after: any): string?
	local was, is = before and before.seat, after.seat
	if after.invite and not (before and before.invite and before.invite.id == after.invite.id) then
		return "ask"
	elseif is and not was then
		return "good"
	elseif not is or not was or not is.theirs or not was.theirs then
		return nil
	elseif is.theirs.cash ~= was.theirs.cash or keysOf(is.theirs) ~= keysOf(was.theirs) then
		return "place"
	end
	return if is.theirs.ready and not was.theirs.ready then "toggle" else nil
end

-- Two TutorialStates; nil once it is done.
function Cues.tutorial(before: any?, after: any?): string?
	if not before then
		return nil
	elseif not after then
		return "reward"
	end
	return if after.index > before.index then "step" else nil
end

-- Where a sound of the world is played. While somebody builds, the camera is high above the plot, out of earshot: it is
-- heard from the same side, but as far as the player stands from it when that is nearer. `most`: never farther than that.
function Cues.heardAt(at: any, camera: any?, player: any?, most: number?): any
	if not camera then
		return at
	end
	local far = (at - camera).Magnitude
	local near = math.min(far, if player then (at - player).Magnitude else far, most or far)
	return if near < far then camera + (at - camera) * (near / far) else at
end

-- By the kind of a message on the HUD. Good news has a sound of its own already.
function Cues.message(kind: string): string?
	return if kind == "error" then "wrong" elseif kind == "warn" then "warn" else nil
end

return Cues
