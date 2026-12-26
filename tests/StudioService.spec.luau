-- The real StudioService with the services around it as stand-ins: what happens to a cable that a player drags in the
-- Wire view. That view opens from anywhere, so where the character stands must not matter (audit A1).
local Actions = require("../src/shared/game/Actions")
local Offline = require("./lib/Offline")
local Starter = require("./lib/Starter")

local PLAYER = { UserId = 5, Character = nil :: any }

local function world(distance)
	local ctx = Actions.context()
	local data = Starter.furnished(ctx)
	local w = { data = data, heard = {}, notes = {} }
	local handlers = {}
	local none = function() end
	-- Somebody who stands `distance` studs away from everything they own.
	local root = {
		Position = { X = distance, Y = 0, Z = 0 },
		IsA = function()
			return true
		end,
	}
	PLAYER.Character = {
		FindFirstChild = function()
			return root
		end,
	}
	local env = Offline.new({
		Net = {
			remote = function(name)
				return {
					OnServerEvent = {
						Connect = function(_, callback)
							handlers[name] = callback
						end,
					},
					FireClient = function(_, _, ...)
						w.heard[name] = { ... }
					end,
				}
			end,
		},
		RateLimit = {
			allow = function()
				return true
			end,
		},
		EconomyService = {
			context = function()
				return ctx
			end,
		},
		PlotService = {
			folderOf = none,
			onRebuilt = none,
		},
		SaveService = {
			get = function()
				return data
			end,
			onRemoving = none,
		},
		TelemetryService = {
			note = function(_, what)
				table.insert(w.notes, what)
			end,
		},
	})
	local service = env.require("server/services/StudioService")
	service.init()
	service.start()
	function w.ask(name, ...)
		handlers[name](PLAYER, ...)
	end
	return w
end

return function(T)
	T.describe("StudioService", function()
		T.it("a cable goes in wherever the player stands", function()
			for _, distance in { 0, 45, 700 } do
				local w = world(distance)
				w.ask("RequestConnect", "garage_booth", "i1", "out", "i2", "in1", "xlr_basic")
				T.eq(#w.data.studios.garage_booth.connections, 1)
				T.eq(w.heard.SignalState[1], "garage_booth")
				T.eq(w.heard.SignalState[2].result.ok, true)
			end
		end)

		T.it("and comes out again", function()
			local w = world(300)
			w.ask("RequestConnect", "garage_booth", "i1", "out", "i2", "in1", "xlr_basic")
			T.eq(#w.data.studios.garage_booth.connections, 1)
			w.ask("RequestDisconnect", "garage_booth", "i1", "out")
			T.eq(#w.data.studios.garage_booth.connections, 0)
		end)

		T.it("a cable that does not go in is always answered", function()
			local w = world(0)
			-- Two devices that are not there, the wrong plug, and a cable nobody bought.
			w.ask("RequestConnect", "garage_booth", "i77", "out", "i2", "in1", "xlr_basic")
			T.eq(w.heard.SignalState[2].result.ok, false)
			w.heard = {}
			w.ask("RequestConnect", "garage_booth", "i1", "out", "i2", "in2", "xlr_basic")
			T.eq(w.heard.SignalState[2].result.ok, false)
			w.heard = {}
			w.ask("RequestConnect", "garage_booth", "i1", "out", "i2", "in1", "xlr_premium")
			T.eq(w.heard.ActionResult[2], false)
			w.heard = {}
			w.ask("RequestConnect", "band_room", "i1", "out", "i2", "in1", "xlr_basic")
			T.eq(w.heard.ActionResult[2], false)
			T.eq(#w.data.studios.garage_booth.connections, 0)
		end)

		T.it("nonsense from the network is dropped", function()
			local w = world(0)
			w.ask("RequestConnect", 5, {}, "out", "i2", "in1", "xlr_basic")
			w.ask("RequestConnect", "garage_booth", "i1", "out", "i2")
			w.ask("RequestDisconnect", "garage_booth", nil, "out")
			T.eq(next(w.heard), nil)
			T.eq(#w.data.studios.garage_booth.connections, 0)
		end)
	end)
end
