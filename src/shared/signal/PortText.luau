--!strict
-- What a socket is, in words for somebody who has never held a cable (D54): shown over it when the player points at
-- it (client/world/SocketTip). Pure.
local Types = require("../types")

export type Text = { title: string, kind: string, about: string }

local PortText = {}

-- Name of the connector as it is on a device.
local KIND: { [string]: { ["in"]: string, out: string } } = {
	XLR = { ["in"] = "XLR socket, three holes", out = "XLR plug, three pins" },
	TS_QUARTER = { ["in"] = "Guitar jack", out = "Guitar jack" },
	TRS_QUARTER = { ["in"] = "Line jack", out = "Line jack" },
	SPEAKER = { ["in"] = "Speaker socket", out = "Speaker socket" },
	POWER = { ["in"] = "Power inlet", out = "Wall socket" },
}

-- What it does, by what runs through it. %s is the name of the device.
local ABOUT: { [string]: { ["in"]: string, out: string } } = {
	MIC = { ["in"] = "Plug a microphone in here.", out = "The sound of the %s comes out here." },
	INSTRUMENT = { ["in"] = "Plug a guitar or a bass in here.", out = "The sound of the %s comes out here." },
	LINE = { ["in"] = "Takes the sound of a mixer, an amp or keys.", out = "Sends the sound on from here." },
	SPEAKER_LEVEL = { ["in"] = "Only for the cable from an amp.", out = "Only for the cable to a speaker." },
	POWER = { ["in"] = "Needs a cord from a power strip.", out = "Gives power to one device." },
}

function PortText.of(device: Types.DeviceDef, port: Types.PortDef): Text
	local kind, about = KIND[port.connector], ABOUT[port.signalClass]
	local side = if port.direction == "in" then "in" else "out"
	return {
		title = device.displayName .. ": " .. port.label,
		kind = if kind then (kind :: any)[side] else port.connector,
		about = if about then string.format((about :: any)[side], device.short or device.displayName) else "",
	}
end

return PortText
