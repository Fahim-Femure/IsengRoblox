--!strict
-- M0 device catalog. Starting values, tune after playtest (GDD 7.3).
-- `rent`: every instrument has a multiplier of its own (D57). A client who plays it pays that share on top.
local Types = require("../types")
local instruments = require("./instruments")

local devices: { Types.DeviceDef } = {
	{
		id = "mic_dynamic",
		displayName = "Dynamic Mic",
		short = "Mic",
		kind = "source",
		qualityFactor = 0.85,
		rent = 0.02,
		channelsProvided = 1,
		powerDraw = 0,
		ports = {
			{ id = "out", direction = "out", connector = "XLR", signalClass = "MIC", label = "Out" },
		},
	},
	{
		id = "guitar_basic",
		displayName = "Electric Guitar",
		short = "Guitar",
		kind = "source",
		qualityFactor = 0.8,
		rent = 0.03,
		channelsProvided = 1,
		powerDraw = 0,
		ports = {
			{
				id = "out",
				direction = "out",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Out",
			},
		},
	},
	{
		-- D2: guitar reaches the mixer through the amp's Line Out.
		id = "amp_basic",
		displayName = "Guitar Amp",
		kind = "processor",
		qualityFactor = 0.9,
		channelsProvided = 0,
		powerDraw = 30,
		passThrough = { ["in"] = "line_out" },
		ports = {
			{
				id = "in",
				direction = "in",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Input",
			},
			{
				id = "line_out",
				direction = "out",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Line Out",
			},
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		id = "mixer_4ch",
		displayName = "4-Channel Mixer",
		kind = "mixer",
		qualityFactor = 0.95,
		channelsProvided = 0,
		powerDraw = 20,
		-- D11.5: the mix leaves through main_out to the active speaker.
		passThrough = { in1 = "main_out", in2 = "main_out", in3 = "main_out", in4 = "main_out" },
		ports = {
			{ id = "in1", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 1" },
			{ id = "in2", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 2" },
			{
				id = "in3",
				direction = "in",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Line 3",
			},
			{
				id = "in4",
				direction = "in",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Line 4",
			},
			{
				id = "main_out",
				direction = "out",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Main Out",
			},
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		-- D3: wall-powered strip, 4 sockets.
		id = "power_strip_4",
		displayName = "Power Strip",
		kind = "power",
		qualityFactor = 1,
		channelsProvided = 0,
		powerDraw = 0,
		powerCapacity = 100,
		ports = {
			{ id = "s1", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 1" },
			{ id = "s2", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 2" },
			{ id = "s3", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 3" },
			{ id = "s4", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 4" },
		},
	},
	{
		-- M1 (ART §7.2): acoustic guitar with a pickup; needs an instrument (Hi-Z) input.
		id = "guitar_acoustic",
		displayName = "Acoustic Guitar",
		kind = "source",
		qualityFactor = 0.8,
		rent = 0.02,
		channelsProvided = 1,
		powerDraw = 0,
		ports = {
			{
				id = "out",
				direction = "out",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Out",
			},
		},
	},
	{
		-- M1 Garage Booth mixer (GDD 5.2): one mic input and one instrument (Hi-Z) input.
		id = "mixer_2ch",
		displayName = "2-Channel Mixer",
		kind = "mixer",
		qualityFactor = 0.9,
		channelsProvided = 0,
		powerDraw = 10,
		passThrough = { in1 = "main_out", in2 = "main_out" },
		ports = {
			{ id = "in1", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 1" },
			{
				id = "in2",
				direction = "in",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Hi-Z 2",
			},
			{
				id = "main_out",
				direction = "out",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Main Out",
			},
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		-- D11.5: small active speaker, where the signal becomes sound (path end).
		id = "speaker_small",
		displayName = "Small Active Speaker",
		kind = "output",
		qualityFactor = 0.95,
		channelsProvided = 0,
		powerDraw = 15,
		isSink = true,
		ports = {
			{ id = "in", direction = "in", connector = "TRS_QUARTER", signalClass = "LINE", label = "Input" },
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		-- M2 Band Room (D42). One mic cable per drum mic: the kit plays once all three arrive (D5).
		id = "drum_kit",
		displayName = "Drum Kit",
		short = "Drums",
		kind = "source",
		qualityFactor = 0.85,
		rent = 0.05,
		channelsProvided = 3,
		powerDraw = 0,
		ports = {
			{ id = "kick", direction = "out", connector = "XLR", signalClass = "MIC", label = "Kick" },
			{ id = "snare", direction = "out", connector = "XLR", signalClass = "MIC", label = "Snare" },
			{
				id = "overhead",
				direction = "out",
				connector = "XLR",
				signalClass = "MIC",
				label = "Overhead",
			},
		},
	},
	{
		id = "bass",
		displayName = "Bass Guitar",
		short = "Bass",
		kind = "source",
		qualityFactor = 0.82,
		rent = 0.05,
		channelsProvided = 1,
		powerDraw = 0,
		ports = {
			{
				id = "out",
				direction = "out",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Out",
			},
		},
	},
	{
		id = "keyboard",
		displayName = "Keyboard",
		short = "Keys",
		kind = "source",
		qualityFactor = 0.88,
		rent = 0.05,
		channelsProvided = 1,
		powerDraw = 10,
		ports = {
			{ id = "out", direction = "out", connector = "TRS_QUARTER", signalClass = "LINE", label = "Out" },
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		-- Five mic inputs: three for a drum kit and two singers (Cover Band). Two guitars come in through
		-- their amps, the bass straight into the instrument input.
		id = "mixer_8ch",
		displayName = "8-Channel Mixer",
		kind = "mixer",
		qualityFactor = 0.96,
		channelsProvided = 0,
		powerDraw = 35,
		passThrough = {
			in1 = "main_out",
			in2 = "main_out",
			in3 = "main_out",
			in4 = "main_out",
			in5 = "main_out",
			in6 = "main_out",
			in7 = "main_out",
			in8 = "main_out",
		},
		ports = {
			{ id = "in1", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 1" },
			{ id = "in2", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 2" },
			{ id = "in3", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 3" },
			{ id = "in4", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 4" },
			{ id = "in5", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 5" },
			{
				id = "in6",
				direction = "in",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Instr 6",
			},
			{
				id = "in7",
				direction = "in",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Line 7",
			},
			{
				id = "in8",
				direction = "in",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Line 8",
			},
			{
				id = "main_out",
				direction = "out",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Main Out",
			},
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		-- Enough for two amps, the big mixer and the speaker, which overload the small one.
		id = "power_strip_6",
		displayName = "Big Power Strip",
		kind = "power",
		qualityFactor = 1,
		channelsProvided = 0,
		powerDraw = 0,
		powerCapacity = 180,
		ports = {
			{ id = "s1", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 1" },
			{ id = "s2", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 2" },
			{ id = "s3", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 3" },
			{ id = "s4", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 4" },
			{ id = "s5", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 5" },
			{ id = "s6", direction = "out", connector = "POWER", signalClass = "POWER", label = "Socket 6" },
		},
	},
	{
		-- M2 wave C (D43). Better mics do for whoever asks for a dynamic one.
		id = "mic_broadcast",
		displayName = "Broadcast Mic",
		short = "Mic",
		kind = "source",
		qualityFactor = 0.91,
		rent = 0.05,
		channelsProvided = 1,
		powerDraw = 0,
		standsFor = { "mic_dynamic" },
		ports = {
			{ id = "out", direction = "out", connector = "XLR", signalClass = "MIC", label = "Out" },
		},
	},
	{
		id = "mic_condenser",
		displayName = "Condenser Mic",
		short = "Condenser",
		kind = "source",
		qualityFactor = 0.95,
		rent = 0.04,
		channelsProvided = 1,
		powerDraw = 0,
		standsFor = { "mic_dynamic" },
		ports = {
			{ id = "out", direction = "out", connector = "XLR", signalClass = "MIC", label = "Out" },
		},
	},
	{
		id = "synth",
		displayName = "Synth",
		short = "Synth",
		kind = "source",
		qualityFactor = 0.9,
		rent = 0.03,
		channelsProvided = 1,
		powerDraw = 12,
		ports = {
			{ id = "out", direction = "out", connector = "TRS_QUARTER", signalClass = "LINE", label = "Out" },
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		id = "controller",
		displayName = "Beat Controller",
		short = "Beats",
		kind = "source",
		qualityFactor = 0.88,
		rent = 0.03,
		channelsProvided = 1,
		powerDraw = 5,
		ports = {
			{ id = "out", direction = "out", connector = "TRS_QUARTER", signalClass = "LINE", label = "Out" },
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		-- Line outputs, not mics: a Jazz Quartet needs four of the five mic inputs for the rest.
		id = "piano",
		displayName = "Piano",
		short = "Piano",
		kind = "source",
		qualityFactor = 0.93,
		rent = 0.05,
		channelsProvided = 2,
		powerDraw = 0,
		ports = {
			{ id = "low", direction = "out", connector = "TRS_QUARTER", signalClass = "LINE", label = "Low" },
			{
				id = "high",
				direction = "out",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "High",
			},
		},
	},
	{
		-- M2 wave D (D44): the Recording Studio and the Pro Studio.
		id = "monitor",
		displayName = "Studio Monitor",
		kind = "output",
		qualityFactor = 0.99,
		channelsProvided = 0,
		powerDraw = 25,
		isSink = true,
		ports = {
			{ id = "in", direction = "in", connector = "TRS_QUARTER", signalClass = "LINE", label = "Input" },
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		-- Holds every band at once: 8 mics, 2 instruments, 4 lines.
		id = "mixer_16ch",
		displayName = "Studio Console",
		kind = "mixer",
		qualityFactor = 0.98,
		channelsProvided = 0,
		powerDraw = 45,
		passThrough = {
			in1 = "main_out",
			in2 = "main_out",
			in3 = "main_out",
			in4 = "main_out",
			in5 = "main_out",
			in6 = "main_out",
			in7 = "main_out",
			in8 = "main_out",
			in9 = "main_out",
			in10 = "main_out",
			in11 = "main_out",
			in12 = "main_out",
			in13 = "main_out",
			in14 = "main_out",
		},
		ports = {
			{ id = "in1", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 1" },
			{ id = "in2", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 2" },
			{ id = "in3", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 3" },
			{ id = "in4", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 4" },
			{ id = "in5", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 5" },
			{ id = "in6", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 6" },
			{ id = "in7", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 7" },
			{ id = "in8", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 8" },
			{
				id = "in9",
				direction = "in",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Instr 9",
			},
			{
				id = "in10",
				direction = "in",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Instr 10",
			},
			{
				id = "in11",
				direction = "in",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Line 11",
			},
			{
				id = "in12",
				direction = "in",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Line 12",
			},
			{
				id = "in13",
				direction = "in",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Line 13",
			},
			{
				id = "in14",
				direction = "in",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Line 14",
			},
			{
				id = "main_out",
				direction = "out",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "Main Out",
			},
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		id = "backing_player",
		displayName = "Backing Player",
		short = "Backing",
		kind = "source",
		qualityFactor = 0.95,
		rent = 0.04,
		channelsProvided = 1,
		powerDraw = 5,
		ports = {
			{ id = "out", direction = "out", connector = "TRS_QUARTER", signalClass = "LINE", label = "Out" },
			{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
		},
	},
	{
		-- A box to put next to the band: many short cables in, one long one to the mixer. Needs no power.
		id = "patch_panel",
		displayName = "Patch Panel",
		kind = "processor",
		qualityFactor = 1,
		channelsProvided = 0,
		powerDraw = 0,
		passThrough = {
			in1 = "out",
			in2 = "out",
			in3 = "out",
			in4 = "out",
			in5 = "out",
			in6 = "out",
			in7 = "out",
			in8 = "out",
		},
		ports = {
			{ id = "in1", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 1" },
			{ id = "in2", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 2" },
			{ id = "in3", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 3" },
			{ id = "in4", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 4" },
			{ id = "in5", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 5" },
			{ id = "in6", direction = "in", connector = "XLR", signalClass = "MIC", label = "Mic 6" },
			{
				id = "in7",
				direction = "in",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Instr 7",
			},
			{
				id = "in8",
				direction = "in",
				connector = "TS_QUARTER",
				signalClass = "INSTRUMENT",
				label = "Instr 8",
			},
			{
				id = "out",
				direction = "out",
				connector = "TRS_QUARTER",
				signalClass = "LINE",
				label = "To mixer",
			},
		},
	},
}

-- The better instruments (D57) have the sockets of the first one of their kind; saxophones and violins have a clip mic.
local CLIP: { Types.PortDef } = {
	{ id = "out", direction = "out", connector = "XLR", signalClass = "MIC", label = "Clip Mic" },
}
local GUITAR_PLUG: { Types.PortDef } = {
	{
		id = "out",
		direction = "out",
		connector = "TS_QUARTER",
		signalClass = "INSTRUMENT",
		label = "Out",
	},
}
local LINE: { Types.PortDef } = {
	{ id = "out", direction = "out", connector = "TRS_QUARTER", signalClass = "LINE", label = "Out" },
	{ id = "power", direction = "in", connector = "POWER", signalClass = "POWER", label = "Power" },
}
local SOCKETS: { [string]: { Types.PortDef } } = { line = LINE, instrument = GUITAR_PLUG }
local function byId(id: string?): Types.DeviceDef?
	for _, def in devices do
		if def.id == id then
			return def
		end
	end
	return nil
end
local first: { [string]: string } = {} -- of the kinds that are new
for _, item in instruments.list do
	local kind, level = instruments.kindOf[item.kind], instruments.levelOf[item.level]
	local base = byId(kind.base)
	local serves = table.clone(kind.stands or {})
	if base then
		table.insert(serves, base.id)
	elseif first[kind.id] then
		table.insert(serves, first[kind.id])
	else
		first[kind.id] = item.id
	end
	table.insert(
		devices,
		{
			id = item.id,
			displayName = item.name,
			short = kind.short,
			kind = "source",
			qualityFactor = level.quality,
			rent = level.rent,
			channelsProvided = if base then base.channelsProvided else 1,
			powerDraw = if base then base.powerDraw else kind.power or 0,
			standsFor = if #serves > 0 then serves else nil,
			ports = if base then base.ports else SOCKETS[kind.socket or ""] or CLIP,
		} :: Types.DeviceDef
	)
end

return devices
