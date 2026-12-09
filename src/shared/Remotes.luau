--!strict
-- Remote names, created by the server in ReplicatedStorage.Remotes (one list, one place).
-- Client -> server: RequestConnect, RequestDisconnect, RequestHint
-- Server -> client: SignalState (full snapshot), HintResult
export type RemoteName = "RequestConnect" | "RequestDisconnect" | "RequestHint" | "SignalState" | "HintResult"

local NAMES: { RemoteName } =
	{ "RequestConnect", "RequestDisconnect", "RequestHint", "SignalState", "HintResult" }

return NAMES
