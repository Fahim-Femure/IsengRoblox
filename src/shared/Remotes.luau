--!strict
-- Remote names, created by the server in ReplicatedStorage.Remotes (one list, one place).
-- Client -> server (intents, all validated server-side):
--   RequestConnect(studioId, aDevice, aPort, bDevice, bPort, cableId)
--   RequestDisconnect(studioId, device, port)
--   RequestHint(studioId)
--   RequestBuy(shopItemId)
--   RequestPlace(itemId, studioId, slotId)
--   RequestUnplace(studioId, slotId)
-- Server -> client:
--   SignalState(studioId, snapshot)   wiring + signal score of one studio
--   HintResult(studioId, hint)
--   PlayerState(state)                cash, reputation, inventory, cables, studios, shop prices
--   ActionResult(action, ok, errorCode?)
export type RemoteName =
	"RequestConnect"
	| "RequestDisconnect"
	| "RequestHint"
	| "RequestBuy"
	| "RequestPlace"
	| "RequestUnplace"
	| "SignalState"
	| "HintResult"
	| "PlayerState"
	| "ActionResult"

local NAMES: { RemoteName } = {
	"RequestConnect",
	"RequestDisconnect",
	"RequestHint",
	"RequestBuy",
	"RequestPlace",
	"RequestUnplace",
	"SignalState",
	"HintResult",
	"PlayerState",
	"ActionResult",
}

return NAMES
