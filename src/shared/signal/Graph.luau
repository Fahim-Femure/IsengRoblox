--!strict
-- Studio wiring state: devices and connections. Data and queries only; rule checks live in Rules.
local Catalog = require("./Catalog")
local Types = require("../types")

type Graph = Types.Graph
type PortRef = Types.PortRef
type Connection = Types.Connection
type DeviceDef = Types.DeviceDef

local Graph = {}

function Graph.new(catalog: Types.Catalog): Graph
	return { catalog = catalog, devices = {}, deviceOrder = {}, connections = {} }
end

function Graph.addDevice(graph: Graph, id: string, defId: string): (boolean, string?)
	if graph.devices[id] then
		return false, "DUPLICATE_DEVICE"
	end
	if not graph.catalog.devices[defId] then
		return false, "UNKNOWN_DEVICE_DEF"
	end
	graph.devices[id] = { id = id, defId = defId }
	table.insert(graph.deviceOrder, id)
	return true, nil
end

function Graph.getDef(graph: Graph, deviceId: string): DeviceDef?
	local device = graph.devices[deviceId]
	return if device then graph.catalog.devices[device.defId] else nil
end

function Graph.getPort(graph: Graph, ref: PortRef): Types.PortDef?
	local def = Graph.getDef(graph, ref.deviceId)
	return if def then Catalog.getPort(def, ref.portId) else nil
end

local function same(a: PortRef, b: PortRef): boolean
	return a.deviceId == b.deviceId and a.portId == b.portId
end
Graph.samePort = same

-- The connection using this port on either end.
function Graph.connectionAt(graph: Graph, ref: PortRef): Connection?
	for _, conn in graph.connections do
		if same(conn.from, ref) or same(conn.to, ref) then
			return conn
		end
	end
	return nil
end

-- The connection leaving this output port.
function Graph.outgoing(graph: Graph, ref: PortRef): Connection?
	for _, conn in graph.connections do
		if same(conn.from, ref) then
			return conn
		end
	end
	return nil
end

function Graph.addConnection(graph: Graph, conn: Connection)
	table.insert(graph.connections, conn)
end

function Graph.removeConnectionAt(graph: Graph, ref: PortRef): Connection?
	for index, conn in graph.connections do
		if same(conn.from, ref) or same(conn.to, ref) then
			table.remove(graph.connections, index)
			return conn
		end
	end
	return nil
end

function Graph.devicesOfDef(graph: Graph, defId: string): { string }
	local ids = {}
	for _, id in graph.deviceOrder do
		if graph.devices[id].defId == defId then
			table.insert(ids, id)
		end
	end
	return ids
end

-- A device is powered when it draws nothing, or its power input reaches a power device.
-- Power strips are wall-powered in M0 (D3).
function Graph.isPowered(graph: Graph, deviceId: string): boolean
	local def = Graph.getDef(graph, deviceId)
	if not def then
		return false
	end
	if def.powerDraw <= 0 or def.kind == "power" then
		return true
	end
	for _, port in def.ports do
		if port.signalClass == "POWER" and port.direction == "in" then
			local conn = Graph.connectionAt(graph, { deviceId = deviceId, portId = port.id })
			if conn then
				local sourceDef = Graph.getDef(graph, conn.from.deviceId)
				if sourceDef and sourceDef.kind == "power" then
					return true
				end
			end
		end
	end
	return false
end

-- Total draw of devices plugged into a power device.
function Graph.powerLoad(graph: Graph, powerDeviceId: string): number
	local load = 0
	for _, conn in graph.connections do
		if conn.from.deviceId == powerDeviceId then
			local def = Graph.getDef(graph, conn.to.deviceId)
			if def then
				load += def.powerDraw
			end
		end
	end
	return load
end

-- True when `target` is reachable downstream from `start` through signal connections.
function Graph.reaches(graph: Graph, start: string, target: string): boolean
	local visited: { [string]: boolean } = {}
	local stack = { start }
	while #stack > 0 do
		local current = table.remove(stack) :: string
		if current == target then
			return true
		end
		if not visited[current] then
			visited[current] = true
			for _, conn in graph.connections do
				if conn.from.deviceId == current then
					local port = Graph.getPort(graph, conn.from)
					if port and port.signalClass ~= "POWER" then
						table.insert(stack, conn.to.deviceId)
					end
				end
			end
		end
	end
	return false
end

return Graph
