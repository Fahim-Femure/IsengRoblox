--!strict
-- Builds and validates the lookup tables used by the signal system.
local Types = require("../types")

type Catalog = Types.Catalog
type DeviceDef = Types.DeviceDef
type PortDef = Types.PortDef
type CableDef = Types.CableDef

local CONNECTORS = { XLR = true, TS_QUARTER = true, TRS_QUARTER = true, SPEAKER = true, POWER = true }
local CLASSES = { MIC = true, INSTRUMENT = true, LINE = true, SPEAKER_LEVEL = true, POWER = true }
local KINDS = { source = true, processor = true, mixer = true, output = true, power = true }

local Catalog = {}

function Catalog.build(
	deviceList: { DeviceDef },
	cableList: { CableDef },
	levelMatch: Types.LevelMatchTable
): Catalog
	local devices: { [string]: DeviceDef } = {}
	for _, def in deviceList do
		assert(devices[def.id] == nil, "duplicate device id: " .. def.id)
		devices[def.id] = def
	end
	local cables: { [string]: CableDef } = {}
	for _, def in cableList do
		assert(cables[def.id] == nil, "duplicate cable id: " .. def.id)
		cables[def.id] = def
	end
	return { devices = devices, cables = cables, levelMatch = levelMatch }
end

function Catalog.default(): Catalog
	return Catalog.build(
		require("../config/devices") :: { DeviceDef },
		require("../config/cables") :: { CableDef },
		require("../config/levelMatch") :: Types.LevelMatchTable
	)
end

function Catalog.getPort(def: DeviceDef, portId: string): PortDef?
	for _, port in def.ports do
		if port.id == portId then
			return port
		end
	end
	return nil
end

function Catalog.firstPort(def: DeviceDef, direction: Types.Direction, signal: boolean): PortDef?
	for _, port in def.ports do
		local isPower = port.signalClass == "POWER"
		if port.direction == direction and isPower ~= signal then
			return port
		end
	end
	return nil
end

-- Whether a client who asks for `wanted` is served by this device: the same one, or one that stands for it.
function Catalog.fills(def: DeviceDef, wanted: string): boolean
	return def.id == wanted or (def.standsFor ~= nil and table.find(def.standsFor, wanted) ~= nil)
end

local function inRange(value: number, low: number, high: number): boolean
	return value >= low and value <= high
end

-- Returns a list of human-readable problems; empty means valid.
function Catalog.validate(catalog: Catalog): { string }
	local problems: { string } = {}
	local function report(message: string)
		table.insert(problems, message)
	end

	for id, def in catalog.devices do
		local where = "device " .. id
		if not KINDS[def.kind] then
			report(where .. ": unknown kind " .. tostring(def.kind))
		end
		if not (def.qualityFactor > 0 and def.qualityFactor <= 1) then
			report(where .. ": qualityFactor out of (0, 1]")
		end
		if def.powerDraw < 0 then
			report(where .. ": negative powerDraw")
		end
		if def.channelsProvided < 0 or def.channelsProvided % 1 ~= 0 then
			report(where .. ": channelsProvided must be a non-negative integer")
		end
		if def.kind == "power" and not (def.powerCapacity and def.powerCapacity > 0) then
			report(where .. ": power device needs powerCapacity > 0")
		end

		local seen: { [string]: boolean } = {}
		local hasPowerIn = false
		for _, port in def.ports do
			local pwhere = where .. " port " .. port.id
			if seen[port.id] then
				report(pwhere .. ": duplicate port id")
			end
			seen[port.id] = true
			if port.direction ~= "in" and port.direction ~= "out" then
				report(pwhere .. ": bad direction")
			end
			if not CONNECTORS[port.connector] then
				report(pwhere .. ": unknown connector " .. tostring(port.connector))
			end
			if not CLASSES[port.signalClass] then
				report(pwhere .. ": unknown signalClass " .. tostring(port.signalClass))
			end
			if (port.connector == "POWER") ~= (port.signalClass == "POWER") then
				report(pwhere .. ": POWER connector and POWER class must go together")
			end
			if port.signalClass == "POWER" and port.direction == "in" then
				hasPowerIn = true
			end
		end
		if def.powerDraw > 0 and not hasPowerIn then
			report(where .. ": powerDraw > 0 but no power input port")
		end

		if def.passThrough then
			for inId, outId in def.passThrough do
				local inPort = Catalog.getPort(def, inId)
				local outPort = Catalog.getPort(def, outId)
				if not (inPort and inPort.direction == "in") then
					report(where .. ": passThrough source " .. inId .. " is not an input port")
				end
				if not (outPort and outPort.direction == "out") then
					report(where .. ": passThrough target " .. outId .. " is not an output port")
				end
			end
		end
	end

	for id, cable in catalog.cables do
		local where = "cable " .. id
		if not CONNECTORS[cable.connectorA] or not CONNECTORS[cable.connectorB] then
			report(where .. ": unknown connector")
		end
		if not (cable.noiseFactor >= 0 and cable.noiseFactor < 1) then
			report(where .. ": noiseFactor out of [0, 1)")
		end
		if cable.cost < 0 then
			report(where .. ": negative cost")
		end
	end

	for source, row in catalog.levelMatch do
		for input, factor in row do
			if not inRange(factor, 0, 1) then
				report("levelMatch " .. source .. "->" .. input .. ": factor out of [0, 1]")
			end
		end
	end

	table.sort(problems)
	return problems
end

return Catalog
