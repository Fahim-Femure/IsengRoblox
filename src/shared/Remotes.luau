--!strict
-- Remote names, created by the server in ReplicatedStorage.Remotes (one list, one place).
-- Client -> server (intents, all validated server-side):
--   RequestConnect(studioId, aDevice, aPort, bDevice, bPort, cableId)
--   RequestDisconnect(studioId, device, port)
--   RequestHint(studioId)
--   RequestBuy(shopItemId, count)     in the Music Store; at most economy.buyMost at once
--   RequestBuild(typeId, x, z, turn)  buys a studio and puts it on the plot (plot/Site)
--   RequestRelocate(studioId, x, z, turn), RequestSell(studioId)
--   RequestRoof(on)                   whether the player sees roofs on their own studios
--   RequestSound(mode)                what the player wants to hear: "all", "effects" or "none" (sound/Songs)
--   RequestTravel(where)              "store", "cases", "trade", "home" or the id of an own studio
--   RequestPlace(itemId, studioId, x, z, turn)   also moves an item that is placed already
--   RequestUnplace(itemId)
--   RequestPlaceAll(studioId, sectionId?)   everything from the inventory, or one section of it (config/gearSections), or
--                                     "needed": what the studio lacks for its client (studio/Needs)
--   RequestSellGear(defId, count)     pieces that stand nowhere, for half their price
--   RequestAccept(clientId, studioId on screen), RequestDecline(clientId), RequestStartSession(studioId)
--   RequestSetUp()                    places the first gear, before the first session
--   RequestClaimPlot(plotIndex)       0-based; only while the player has no plot
--   RequestHire(staffId), RequestTrain(staffId), RequestDuty(staffId, on)   the people in the lobby
--                                     (config/staff)
--   RequestStyle(studioId, styleId)   what a studio is known for (config/styles)
--   RequestClaimQuest(span, index)    "daily" or "weekly", and its place in that list
--   RequestBandGear()                 buys what the special band on the plot offers (BandOffer)
--   RequestDisplay(key, slot?)        a piece of band gear to a pedestal, 0 = take it down, nil = any free one
--   RequestMove(cityId)               leaves for another city (city/City)
--   RequestBonus(bonusId)             the next level of a bonus, for Brand Equity
--   RequestCase(caseId)               opens Roblox's window for an Encore case, if this player may buy one
--   RequestStage(itemId, on)          puts what came out of a case on the Encore Stage, or takes it off
--   RequestTrade(action, a?, b?)      trading with another player (GDD 16.3): "watch"(on) the list of players,
--                                     "invite"(user id), "answer"(yes), and at the table "piece"(key, on),
--                                     "cash"(amount), "ready"(on), "sure", "leave"
--   RequestAdmin(command, value?)     the admin tools (admin/Admin); ignored from anybody else
-- Server -> client:
--   SignalState(studioId, snapshot)   wiring + signal score of one studio
--   HintResult(studioId, hint)
--   PlayerState(state)                cash, reputation, inventory, cables, studios with their places and styles, shop
--                                     prices, staff, quests, city and bonuses, passes and boosts
--   ActionResult(action, ok, errorCode?, detail?)   detail: of "build" the new studio, of "sell" the Cash;
--                                     "bandGear" sends the key of the piece as the last one, "move"
--                                     the Brand Equity earned; "placeAll" how many were placed and how many found
--                                     no room ({ placed, left }); "robux" and "boostOver" the key of a pass
--                                     or product (config/robux); "case" what was in an Encore case; "trade" what the player
--                                     got, or the name of who does not want to; "admin"
--                                     the command that was done
--   ClientState(state)                waiting clients + the one in each studio (active, a list)
--   TutorialState(step?)              current tutorial step, nil when done
--   TradeState(state)                 whether this player can trade, who asks them, who is there, and their table
--   BandOffer(offer?)                 what a special band sells, nil when there is no offer
--   PlotState(state)                  choosing = pick a plot; granted = starting Cash just received
--   SaveNotice(kind)                  loading or saving fails, or works again (messages.save)
export type RemoteName =
	"RequestConnect"
	| "RequestDisconnect"
	| "RequestHint"
	| "RequestBuy"
	| "RequestPlace"
	| "RequestUnplace"
	| "RequestPlaceAll"
	| "RequestSellGear"
	| "SignalState"
	| "HintResult"
	| "PlayerState"
	| "ActionResult"
	| "RequestAccept"
	| "RequestDecline"
	| "RequestStartSession"
	| "RequestSetUp"
	| "ClientState"
	| "TutorialState"
	| "SaveNotice"
	| "RequestClaimPlot"
	| "PlotState"
	| "RequestTravel"
	| "RequestHire"
	| "RequestDuty"
	| "RequestClaimQuest"
	| "RequestStyle"
	| "RequestTrain"
	| "RequestBandGear"
	| "RequestDisplay"
	| "BandOffer"
	| "RequestMove"
	| "RequestBonus"
	| "RequestAdmin"
	| "RequestBuild"
	| "RequestRelocate"
	| "RequestSell"
	| "RequestRoof"
	| "RequestSound"
	| "RequestCase"
	| "RequestStage"
	| "RequestTrade"
	| "TradeState"

local NAMES: { RemoteName } = {
	"RequestConnect",
	"RequestDisconnect",
	"RequestHint",
	"RequestBuy",
	"RequestPlace",
	"RequestUnplace",
	"RequestPlaceAll",
	"RequestSellGear",
	"SignalState",
	"HintResult",
	"PlayerState",
	"ActionResult",
	"RequestAccept",
	"RequestDecline",
	"RequestStartSession",
	"RequestSetUp",
	"ClientState",
	"TutorialState",
	"SaveNotice",
	"RequestClaimPlot",
	"PlotState",
	"RequestTravel",
	"RequestHire",
	"RequestDuty",
	"RequestClaimQuest",
	"RequestStyle",
	"RequestTrain",
	"RequestBandGear",
	"RequestDisplay",
	"BandOffer",
	"RequestMove",
	"RequestBonus",
	"RequestAdmin",
	"RequestBuild",
	"RequestRelocate",
	"RequestSell",
	"RequestRoof",
	"RequestSound",
	"RequestCase",
	"RequestStage",
	"RequestTrade",
	"TradeState",
}

return NAMES
