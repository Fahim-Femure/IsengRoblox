--!strict
-- What the one key of the client banner does next (D69), so that nobody has to open a list or walk to another studio for
-- every client: start whoever is ready, go where cables are missing, or let the best one in. Pure; the server checks
-- every request as before.
export type Guest = {
	studioId: string,
	state: string, -- "waiting" = walking in, "seated" or "playing"
	eager: boolean?, -- the player asked for the start already; it comes by itself
	score: number, -- signal of the studio
	goal: number,
}
export type Offer = { id: number, studioId: string, cash: number } -- somebody in the line who can come in now
-- here: about the client in the studio on the screen. start, go: about one in another studio. offer: let this one in.
export type Next = { kind: "here" | "start" | "go", guest: Guest } | { kind: "offer", offer: Offer }

local Desk = {}

-- What a client needs from the player. `helped`: somebody else plugs in the cables.
local function need(guest: Guest, helped: boolean): "start" | "go" | nil
	if guest.state == "playing" or guest.eager then
		return nil
	elseif guest.score >= guest.goal then
		return "start"
	end
	return if helped then nil else "go"
end

-- `current`: the studio on the screen. Nil: nothing to do, and nobody there.
function Desk.next(guests: { Guest }, offers: { Offer }, current: string?, helped: boolean): Next?
	local here: Guest? = nil
	for _, guest in guests do
		here = if guest.studioId == current then guest else here
	end
	if here and need(here, helped) then
		return { kind = "here" :: "here", guest = here }
	end
	for _, wanted in { "start", "go" } do
		for _, guest in guests do
			if need(guest, helped) == wanted then
				return { kind = wanted :: any, guest = guest }
			end
		end
	end
	local best: Offer? = nil
	for _, offer in offers do
		best = if not best or offer.cash > best.cash then offer else best
	end
	if best then
		return { kind = "offer" :: "offer", offer = best }
	end
	return if here then { kind = "here" :: "here", guest = here } else nil
end

return Desk
