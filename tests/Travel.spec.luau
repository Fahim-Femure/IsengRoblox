-- Getting around town (D57): the server moves a player to the places it knows and nowhere else, and the Teleport key
-- shows them all.
local roblox = require("@lune/roblox")

local Offline = require("./lib/Offline")
local plot = require("../src/shared/config/plot")

local HOME = roblox.CFrame.new(140, 3, 60)
local DOOR = roblox.CFrame.new(90, 3, 90)

-- The real StoreService with one player in it. `ask(where)` is what their screen sends; returns where they stand.
local function server()
	local handler
	local at = roblox.CFrame.new(1000, 3, 1000)
	local root = { Position = at.Position }
	local character = {
		PivotTo = function(_, target)
			at = target
			root.Position = target.Position
		end,
		FindFirstChildOfClass = function()
			return { Health = 100 }
		end,
		FindFirstChild = function()
			return root
		end,
	}
	root.Parent = character
	root.IsA = function()
		return true
	end
	local env = Offline.new({
		Net = {
			remote = function()
				return {
					OnServerEvent = {
						Connect = function(_, callback)
							handler = callback
						end,
					},
					FireClient = function() end,
				}
			end,
		},
		RateLimit = {
			allow = function()
				return true
			end,
		},
		PlotService = {
			arrivalOf = function()
				return HOME
			end,
			doorOf = function(_, studioId)
				return if studioId == "garage_booth" then DOOR else nil
			end,
		},
		TelemetryService = { note = function() end },
	})
	env.require("server/services/StoreService").start()
	local player = { Character = character, RequestStreamAroundAsync = function() end }
	return function(where)
		handler(player, where)
		return at
	end
end

return function(T)
	T.describe("Getting around town", function()
		T.it("home, the Encore Hall, the Music Store and the player's own studios", function()
			local ask = server()
			T.eq(ask("home").Position, HOME.Position)
			T.eq(ask("garage_booth").Position, DOOR.Position)
			for _ = 1, 7 do
				local p = ask("cases").Position
				T.truthy(math.sqrt(p.X ^ 2 + p.Z ^ 2) < plot.street.hall / 2, "in the middle of the hall")
			end
			T.truthy(ask("store").Position.X < -400, "at the end of the street")
			for _ = 1, 3 do
				local p = ask("trade").Position
				local post = plot.street.post
				T.truthy(math.abs(p.X - post.x) < post.half and math.abs(p.Z) < 9, "at the Trading Post")
			end
		end)

		T.it("and nowhere else", function()
			local ask = server()
			local before = ask("home")
			for _, where in { "pro_studio", "Cases", "", 5, {}, false, HOME } do
				T.eq(ask(where), before)
			end
		end)

		T.it("the podiums stand in the hall, and nobody arrives inside one", function()
			local env = Offline.new({})
			local hall = env.require("server/lib/EncoreHall")
			local config = env.require("shared/config/cases")
			for n = 1, #config.cases do
				local at = hall.arrival(n)
				for i = 1, #config.cases do
					local x, z = hall.podium(i)
					T.truthy(math.sqrt(x * x + z * z) + 3 < plot.street.hall, "on the floor")
					local away = math.sqrt((at.X - x) ^ 2 + (at.Z - z) ^ 2)
					T.truthy(away > 5, "clear of podium " .. i)
				end
			end
		end)

		T.it("the hall says on every podium which case it is for, and what is in it", function()
			local env = Offline.new({})
			local folder = roblox.Instance.new("Folder")
			env.require("server/lib/EncoreHall").build(folder)
			local config = env.require("shared/config/cases")
			local seen = {}
			for _, inst in folder:GetDescendants() do
				if inst.Name == "CasePodium" then
					seen[inst:GetAttribute("Case")] = true
				end
			end
			for _, case in config.cases do
				T.truthy(seen[case.id], case.id)
			end
		end)
	end)
end
