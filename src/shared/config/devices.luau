--!strict
-- M0 device catalog. Starting values, tune after playtest (GDD 7.3).
local Types = require("../types")

local devices: { Types.DeviceDef } = {
	{
		id = "mic_dynamic",
		displayName = "Dynamic Mic",
		kind = "source",
		qualityFactor = 0.85,
		channelsProvided = 1,
		powerDraw = 0,
		ports = {
			{ id = "out", direction = "out", connector = "XLR", signalClass = "MIC", label = "Out" },
		},
	},
	{
		id = "guitar_basic",
		displayName = "Electric Guitar",
		kind = "source",
		qualityFactor = 0.8,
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
}

return devices
