--!strict
-- Shared type definitions for the signal system. Pure data: no Instances.
-- See GDD.md section 3 and DECISIONS.md D1-D5.

export type ConnectorType = "XLR" | "TS_QUARTER" | "TRS_QUARTER" | "SPEAKER" | "POWER"
export type SignalClass = "MIC" | "INSTRUMENT" | "LINE" | "SPEAKER_LEVEL" | "POWER"
export type Direction = "in" | "out"
export type DeviceKind = "source" | "processor" | "mixer" | "output" | "power"

export type PortDef = {
	id: string,
	direction: Direction,
	connector: ConnectorType,
	signalClass: SignalClass,
	label: string,
}

export type DeviceDef = {
	id: string,
	displayName: string,
	short: string?, -- in lists of what a band plays
	kind: DeviceKind,
	qualityFactor: number, -- 0..1
	ports: { PortDef },
	channelsProvided: number, -- mixer channels this device uses (drum kit = 3, D5)
	powerDraw: number, -- 0 = passive, needs no power
	powerCapacity: number?, -- power strips only
	passThrough: { [string]: string }?, -- input port id -> output port id
	isSink: boolean?, -- a path ends here (mixer / interface)
	standsFor: { string }?, -- devices it does as well as, or better than, for a client
	rent: number?, -- instruments: the share a client who plays it pays on top (clients/Rent)
}

export type CableDef = {
	id: string,
	displayName: string,
	tier: number,
	connectorA: ConnectorType,
	connectorB: ConnectorType,
	noiseFactor: number, -- 0..1, lower is better
	cost: number,
}

-- levelMatch[sourceClass][inputClass] = factor in 0..1; missing = incompatible.
export type LevelMatchTable = { [string]: { [string]: number } }

export type Catalog = {
	devices: { [string]: DeviceDef },
	cables: { [string]: CableDef },
	levelMatch: LevelMatchTable,
}

export type PortRef = { deviceId: string, portId: string }
export type DeviceInstance = { id: string, defId: string }
export type Connection = { from: PortRef, to: PortRef, cableId: string, levelFactor: number }

export type Graph = {
	catalog: Catalog,
	devices: { [string]: DeviceInstance },
	deviceOrder: { string },
	connections: { Connection },
}

export type ErrorCode =
	"UNKNOWN_DEVICE"
	| "UNKNOWN_PORT"
	| "UNKNOWN_CABLE"
	| "SAME_DEVICE"
	| "DIRECTION_INVALID"
	| "CONNECTOR_MISMATCH"
	| "PORT_OCCUPIED"
	| "SPEAKER_TO_NON_SPEAKER"
	| "LEVEL_INCOMPATIBLE"
	| "CYCLE"
	| "POWER_OVERLOAD"

export type WarningCode = "LEVEL_MISMATCH"

export type CheckResult = {
	ok: boolean,
	errors: { ErrorCode },
	warnings: { WarningCode },
	levelFactor: number,
}

export type PathBreak = "DISCONNECTED" | "NO_POWER" | "DEAD_END"

export type PathResult = {
	complete: boolean,
	breakReason: PathBreak?,
	breakAt: PortRef?, -- the open output port, or the port where an unpowered device was entered
	score: number, -- 0..100, 0 when incomplete
	deviceIds: { string },
	cableIds: { string },
	live: number?, -- traceDevice: outputs of the device that arrive ...
	outputs: number?, -- ... of this many
}

export type Member = { at: string, npcs: { string } } -- stands at this device; one of these (config/npcs)
export type RequirementItem = { defId: string, weight: number }
export type ClientRequirement = { id: string, displayName: string, items: { RequirementItem } }

export type ItemEvaluation = {
	defId: string,
	weight: number,
	deviceId: string?, -- nil when the studio lacks this device
	uses: string?, -- which device that is: defId, or one that stands for it
	path: PathResult?,
}

export type Evaluation = {
	signalScore: number, -- weighted average of path scores, 0..100
	items: { ItemEvaluation },
}

export type HintKind = "CONNECT" | "POWER" | "MISSING_DEVICE" | "NO_TARGET" | "NO_POWER_SOCKET" | "DONE"

export type Hint = {
	kind: HintKind,
	from: PortRef?,
	to: PortRef?,
	cableId: string?,
	defId: string?,
	deviceId: string?,
}

-- Server -> client snapshot (Remotes "SignalState"). Plain data only.
export type SnapshotItem = {
	defId: string,
	weight: number,
	deviceId: string?,
	complete: boolean,
	score: number,
	breakReason: PathBreak?,
	breakAt: PortRef?,
	live: number, -- outputs that arrive, of this many (a drum kit has three)
	outputs: number,
}

export type Snapshot = {
	archetypeId: string, -- whose needs `items` and the goal come from
	devices: { DeviceInstance },
	connections: { Connection },
	signalScore: number,
	room: number, -- what the room does for it (studio/Acoustics), 1 = nothing
	items: { SnapshotItem },
	-- Outcome of the request that caused this snapshot, if any.
	result: { ok: boolean, errors: { ErrorCode }, warnings: { WarningCode } }?,
}

-- M1 ---------------------------------------------------------------------------

export type Archetype = {
	id: string,
	displayName: string,
	items: { RequirementItem }, -- required devices, with weight (vocals count more)
	targetSignal: number, -- studio signal score (0..100) that counts as a perfect fit
	environmentTarget: number, -- comfort points that count as a perfect fit
	basePay: number,
	sessionSeconds: number,
	minReputation: number,
	city: string?, -- they only live there (config/cities)
	members: { Member }?, -- of a band, the one who speaks for it first; without: one client
	several: boolean?, -- a band there are enough people for to come more than once at a time (clients/Queue)
	base: string?, -- of a special band: the kind of client it plays like (clients/Bands)
	-- Extra pay for a signal above the goal: a share per point, up to a limit (clients/Style).
	overshoot: { perPoint: number, max: number }?,
}

export type StudioDef = {
	id: string,
	displayName: string,
	short: string, -- on the studio keys of the HUD
	stage: number, -- how big a kind it is, 1 = the smallest
	price: number, -- of the first one of its kind
	again: number, -- of the second
	growth: number, -- each more costs this many times as much as the one before
	typeId: string?, -- of one of the player's studios: its kind (studio/Studios)
	size: { number }, -- x, z
	guide: string, -- archetype whose needs it shows until it can serve somebody
	-- A control room (D44): the floor up to this z, behind a partition of `walls` (x0, z0, x1, z1).
	control: number?,
	pay: number?, -- clients pay this many times as much there (D44); 1 if left out
	walls: { { number } }?,
}

-- What a studio is known for (GDD 5.3): `likes` pay `pay` times as much there, and bring one more change.
export type StyleDef = {
	id: string,
	displayName: string,
	accent: string,
	icon: string,
	likes: { string }, -- archetypes
	pay: number,
	text: { string }, -- two short lines for the player
	targetSignal: number?, -- added to their signal goal
	environmentTarget: number?, -- added to the comfort they expect
	sessionSeconds: number?, -- their session takes this many times as long
	overshoot: { perPoint: number, max: number }?,
}

export type StaffDef = {
	id: string,
	title: string,
	job: string,
	price: number,
	npc: { id: string, name: string, skin: string, top: string, bottom: string },
	at: { x: number, z: number },
	look: { x: number, z: number },
	-- By level: what they get done, and in words. To get better costs `upgrades[level]` once.
	work: { number },
	says: { string },
	upgrades: { { price: number, stage: number } }, -- stage: of the studio it takes
}

-- `signal`: what it adds to the sound of the room, as a share (acoustic treatment).
export type DecorDef = { id: string, displayName: string, comfort: number, signal: number? }

export type ShopKind = "device" | "cable" | "decor"

export type ShopItem = {
	id: string, -- shop entry id
	kind: ShopKind,
	refId: string, -- device / cable / decor id
	baseCost: number,
	growth: number, -- devices and decor: price grows per owned copy (GDD 7.2); cables: 1
	minReputation: number,
	city: string?, -- only for players who live there (config/cities)
}

export type TutorialCondition = {
	kind: "claimed" | "built" | "ownsAll" | "placedAll" | "accepted" | "ready" | "sessions",
	defIds: { string }?, -- ownsAll, placedAll
	min: number?,
}

export type TutorialStep = {
	id: string,
	button: string?, -- a key that does the step for the player (RequestSetUp)
	condition: TutorialCondition,
}

-- Type-only module; Roblox ModuleScripts must still return a value.
return {}
