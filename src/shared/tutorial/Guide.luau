--!strict
-- What the tutorial says and points at right now (GDD 9, D52). The server knows which step the player is on
-- (Tutorial.current); this breaks the step down by what is on their screen, so that there is always one thing to
-- do next, and that thing is lit up. Pure: the client collects the facts and draws the marker.
local Words = require("./Words")

export type Port = { deviceId: string, portId: string }

export type Needed = { id: string, defId: string, name: string, section: string } -- id, section: config/store

-- The next cable (signal/Hints), with the names of the two devices.
export type NextCable = { kind: string, from: Port?, to: Port?, fromName: string?, toName: string? }

export type Facts = {
	inStore: boolean,
	travel: boolean, -- the Teleport list is open
	closeUp: boolean, -- the wiring view is open
	holding: Port?, -- one end of a cable is in this port, the other in the player's hand
	placing: boolean, -- a piece of gear is in the player's hand
	building: boolean, -- a studio is
	mouse: boolean?, -- the player points with a mouse, not with a finger (client/world/Pointer)
	canBuild: boolean, -- the plot in front of the player is free
	panel: "none" | "gear" | "clients" | "build" | "other", -- the list on screen
	section: string?, -- the section of the store that is open
	covered: boolean, -- it lies over the keys (on a phone)
	card: string?, -- the store item whose card is open
	needed: { Needed }, -- still to buy, the nearest first
	waiting: boolean, -- somebody in the line can be let in
	client: "none" | "coming" | "here" | "playing", -- in the studio
	hint: NextCable?,
}

export type Step = { id: string, done: number?, of: number? }

-- ui: a key on the screen by name (GuideController knows where it is), `of` = which one of several.
-- item: something in the store. cable: from one port to the other. port: only the end that is left. ghost: the studio
-- in the player's hand.
export type Target =
	{ kind: "ui", name: string, of: string? }
	| { kind: "item", id: string }
	| { kind: "cable", from: Port, to: Port }
	| { kind: "port", at: Port }
	| { kind: "ghost" }

export type Guide = { text: string, target: Target? }

local Guide = {}

-- What each piece of the first gear is for.
local USE: { [string]: string } = {
	mic_dynamic = "It picks up the voice.",
	guitar_acoustic = "Your client plays it.",
	mixer_2ch = "It brings voice and guitar together.",
	speaker_small = "It lets everybody hear the music.",
	power_strip_4 = "Nothing works without power.",
}

local function ui(text: string, name: string, of: string?): Guide
	return { text = text, target = { kind = "ui", name = name, of = of } }
end

-- To another place: the Teleport key, then the place in its list.
local function go(f: Facts, why: string, place: "Store" | "Home"): Guide
	local name = if place == "Store" then "the Music Store" else "your studio"
	if f.travel then
		return ui("Tap Go to ride to " .. name .. ".", "Go" .. place)
	end
	return ui(why .. " Tap Teleport to get to " .. name .. ".", "Travel")
end

local function say(text: string): Guide
	return { text = text, target = nil }
end

local function isPort(a: Port?, b: Port?): boolean
	return a ~= nil and b ~= nil and a.deviceId == b.deviceId and a.portId == b.portId
end

local steps: { [string]: (f: Facts) -> Guide } = {}

function steps.claim_plot(f: Facts): Guide
	if not f.canBuild then
		return ui("Somebody works here already. Tap the arrow to see the next plot.", "Next")
	end
	return ui(
		"Welcome! First you need a place for your studio. Pick a plot you like and tap Build here.",
		"Build"
	)
end

function steps.build_studio(f: Facts): Guide
	if f.inStore then
		return go(f, "First you need a studio.", "Home")
	elseif f.building and f.mouse then
		-- What is in the hand follows the mouse, so it could never reach a key on the screen: a click puts it down.
		return {
			text = "Put your first studio anywhere on your plot. R turns it, a click builds it there.",
			target = { kind = "ghost" },
		}
	elseif f.building then
		return ui(
			"Put your first studio anywhere on your plot. Turn it if you like, then tap Place.",
			"Place"
		)
	elseif f.panel == "build" then
		return ui("Your first Garage Booth is free. Tap Build.", "PanelBuild")
	end
	return ui("This land is yours, so build on it! Tap Build.", "Studios")
end

-- The first of the needed items that `fits`.
local function find(needed: { Needed }, fits: (item: Needed) -> boolean): Needed?
	for _, item in needed do
		if fits(item) then
			return item
		end
	end
	return nil
end

function steps.buy_gear(f: Facts): Guide
	local item = f.needed[1]
	if not f.inStore then
		return go(f, "Your first client sings and plays guitar. Buy their gear.", "Store")
	elseif not item then
		return say("You have everything your first client needs.")
	elseif f.section then
		local here = find(f.needed, function(other)
			return other.section == f.section
		end)
		if here then
			return ui("Here it is. Tap Buy under the " .. here.name .. ".", "SectionBuy", here.id)
		end
		return ui("The " .. item.name .. " is in another section. Tap its tab.", "SectionTab", item.section)
	end
	local shown = find(f.needed, function(other)
		return other.id == f.card
	end)
	if shown then
		return ui("This is the " .. shown.name .. ". " .. (USE[shown.defId] or "") .. " Tap Buy.", "Buy")
	end
	return {
		text = "Follow the marker to the " .. item.name .. ". " .. (USE[item.defId] or ""),
		target = { kind = "item", id = item.id },
	}
end

function steps.place_gear(f: Facts): Guide
	if f.inStore then
		return go(f, "You have everything!", "Home")
	elseif f.placing and f.mouse then
		return say("Move it where you like it. R turns it, a click puts it down.")
	elseif f.placing then
		return ui("Drag it where you like it, then tap Place.", "Place")
	elseif f.panel == "gear" then
		return ui("Tap Place all and it is set up, or tap a piece to choose its spot yourself.", "PlaceAll")
	end
	return ui("Your gear is still in its boxes. Tap Set up and we put it in your studio.", "SetUp")
end

function steps.accept_client(f: Facts): Guide
	if not f.waiting then
		return say("Your studio is open! Your first client is on the way.")
	elseif f.panel == "clients" then
		return ui("This is who wants to play. Tap Accept to let them in.", "PanelAccept")
	end
	return ui("Your first client wants to come in! Tap Clients to see who it is.", "Clients")
end

function steps.wire_up(f: Facts): Guide
	local hint = f.hint
	if f.inStore then
		return go(f, "Your client waits for you.", "Home")
	elseif f.panel == "gear" and hint and not (hint.from and hint.to) then
		return ui("Tap Place all, or tap the piece your client needs.", "PlaceAll")
	elseif not f.closeUp then
		return ui("The gear is silent until cables connect it. Tap Wire to see the sockets.", "View")
	elseif not hint then
		return say("Connect everything until the sound reaches the speaker.")
	end
	local from, to = hint.from, hint.to
	if not (from and to) then
		return ui("Something your client needs is not in the studio. Tap Inventory and place it.", "Gear")
	end
	local fromName, toName = hint.fromName or "", hint.toName or ""
	if f.holding then
		local other = if isPort(f.holding, from) then to elseif isPort(f.holding, to) then from else nil
		if other then
			return {
				text = "Good! Now drop the cable on the marked socket.",
				target = { kind = "port", at = other },
			}
		end
		return say("Drop the cable on a green socket, or tap the orange one to let go.")
	end
	return {
		text = if hint.kind == "POWER"
			then "The " .. toName .. " needs power. Drag a cable from the " .. fromName .. " to it."
			else "Drag a cable from the " .. fromName .. " to the " .. toName .. ". Same shape, same colour.",
		target = { kind = "cable", from = from, to = to },
	}
end

function steps.first_session(f: Facts): Guide
	if f.client == "playing" then
		return say("They're playing! You get paid when the song ends.")
	elseif f.client == "here" then
		return ui("The signal is past the goal: it sounds right. Tap Start session!", "Start")
	end
	return say("Every cable is in place. Your client is still walking in.")
end

-- The list a step needs open; any other one is in the way.
local WANTS: { [string]: string } = { build_studio = "build", place_gear = "gear", accept_client = "clients" }

function Guide.next(step: Step, f: Facts): Guide
	local tell = steps[step.id]
	local guide = if tell then tell(f) else say("Follow the steps to open your studio.")
	local goal = guide.target
	-- The shelf of the inventory leaves the room free, with the sockets in it.
	local onShelf = f.panel == "gear" and goal and (goal.kind ~= "ui" or goal.name == "PlaceAll")
	if f.panel ~= "none" and f.panel ~= WANTS[step.id] and goal and not onShelf then
		guide = ui("Close this list to go on.", "PanelClose")
	end
	local target = guide.target
	if f.travel and target and not (target.kind == "ui" and string.sub(target.name, 1, 2) == "Go") then
		guide = ui("Close this list to go on.", "TravelClose")
	elseif
		f.covered
		and target
		and target.kind == "ui"
		and (target.name == "Travel" or target.name == "Clients")
	then
		guide = ui("You have what you need. Close this list to go on.", "SectionClose")
	end
	if step.done and step.of and not (step.id == "place_gear" and f.inStore) then
		guide.text = string.format("%s (%d/%d)", guide.text, step.done, step.of)
	end
	if f.mouse then
		guide.text = Words.forMouse(guide.text)
	end
	return guide
end

return Guide
