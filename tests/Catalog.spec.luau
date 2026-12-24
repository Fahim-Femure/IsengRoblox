local Catalog = require("../src/shared/signal/Catalog")

return function(T)
	T.describe("Catalog", function()
		T.it("default M0 catalog is valid", function()
			local problems = Catalog.validate(Catalog.default())
			T.eq(#problems, 0, table.concat(problems, "; "))
		end)

		T.it("default catalog has the M0 devices and cables", function()
			local catalog = Catalog.default()
			for _, id in { "mic_dynamic", "guitar_basic", "amp_basic", "mixer_4ch", "power_strip_4" } do
				T.truthy(catalog.devices[id], "device " .. id)
			end
			for _, id in { "xlr_basic", "xlr_premium", "ts_basic", "ts_premium", "trs_basic", "power_cord" } do
				T.truthy(catalog.cables[id], "cable " .. id)
			end
		end)

		T.it("rejects duplicate ids at build time", function()
			local ok = pcall(function()
				Catalog.build({
					{
						id = "x",
						displayName = "X",
						kind = "source",
						qualityFactor = 1,
						channelsProvided = 1,
						powerDraw = 0,
						ports = {},
					},
					{
						id = "x",
						displayName = "X",
						kind = "source",
						qualityFactor = 1,
						channelsProvided = 1,
						powerDraw = 0,
						ports = {},
					},
				}, {}, {})
			end)
			T.falsy(ok)
		end)

		T.it("reports bad device and cable data", function()
			local catalog = Catalog.build({
				{
					id = "bad",
					displayName = "Bad",
					kind = "processor",
					qualityFactor = 1.5,
					channelsProvided = 1,
					powerDraw = 10, -- but no power port
					passThrough = { out = "in" }, -- reversed
					ports = {
						{ id = "in", direction = "in", connector = "XLR", signalClass = "MIC", label = "In" },
						{
							id = "in",
							direction = "in",
							connector = "XLR",
							signalClass = "MIC",
							label = "Dup",
						},
						{
							id = "out",
							direction = "out",
							connector = "POWER",
							signalClass = "LINE",
							label = "Out",
						},
					},
				},
				{
					id = "strip",
					displayName = "S",
					kind = "power",
					qualityFactor = 1,
					channelsProvided = 0,
					powerDraw = 0,
					ports = {},
				},
			}, {
				{
					id = "c",
					displayName = "C",
					tier = 1,
					connectorA = "XLR",
					connectorB = "XLR",
					noiseFactor = 1,
					cost = -1,
				},
			}, { MIC = { MIC = 2 } })

			local text = table.concat(Catalog.validate(catalog), "\n")
			for _, expected in
				{
					"qualityFactor",
					"duplicate port id",
					"POWER connector and POWER class",
					"no power input port",
					"passThrough source",
					"passThrough target",
					"powerCapacity",
					"noiseFactor",
					"negative cost",
					"levelMatch MIC->MIC",
				}
			do
				T.truthy(string.find(text, expected, 1, true), "missing problem: " .. expected)
			end
		end)
	end)
end
