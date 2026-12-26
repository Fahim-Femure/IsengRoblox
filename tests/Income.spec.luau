-- The board over a studio (D59): Cash per second, from the gear that stands in it.
local roblox = require("@lune/roblox")

local Actions = require("../src/shared/game/Actions")
local Admin = require("../src/shared/admin/Admin")
local Income = require("../src/shared/clients/Income")
local Money = require("../src/shared/economy/Money")
local Offline = require("./lib/Offline")
local Schema = require("../src/shared/save/Schema")

local ctx = Actions.context()

local function player(rooms)
	local data = Schema.template()
	Actions.claim(data, ctx, 1)
	for _ = 1, rooms do
		Admin.openRooms(data, ctx, false)
	end
	Admin.furnish(data, ctx)
	return data
end

return function(T)
	T.describe("Income of a studio", function()
		T.it("is nothing without gear, and something as soon as somebody can play", function()
			local data = player(1)
			local rate = Income.of(data, ctx, "garage_booth", {})
			T.truthy(rate > 0.5 and rate < 10, tostring(rate))
			for _, item in data.inventory.items do
				item.spot = nil
			end
			T.eq(Income.of(data, ctx, "garage_booth", {}), 0)
		end)

		T.it("rises with better instruments, with a pass, and in the next city", function()
			local data = player(1)
			local before = Income.of(data, ctx, "garage_booth", {})
			T.truthy(Income.of(data, ctx, "garage_booth", { cash2x = true }) > before * 1.5, "a pass")
			local changed = false
			for _, item in data.inventory.items do
				if item.spot and item.defId == "guitar_acoustic" then
					item.defId = "acoustic_headliner"
					changed = true
				end
			end
			T.truthy(changed)
			T.truthy(Income.of(data, ctx, "garage_booth", {}) > before * 1.2, "a better guitar")
			data.city.moves = 1
			T.truthy(Income.of(data, ctx, "garage_booth", {}) > before * 500, "the next city")
		end)

		T.it("a larger studio with the same clients earns more", function()
			local data = player(5)
			data.reputation = 5000
			local last = 0
			for _, id in { "garage_booth", "practice_room", "band_room", "recording_studio", "pro_studio" } do
				local rate = Income.of(data, ctx, id, {})
				T.truthy(rate > last, id .. " " .. rate)
				last = rate
			end
		end)

		T.it("many studios share the clients", function()
			local data = player(1)
			local alone = Income.of(data, ctx, "garage_booth", {})
			for i = 2, 12 do
				data.studios["garage_booth_" .. i] =
					{ unlocked = true, connections = {}, x = 0, z = 0, r = 0 }
			end
			T.truthy(Income.of(data, ctx, "garage_booth", {}) < alone)
		end)

		T.it("is written short, with a digit behind the point while it is small", function()
			T.eq(Money.rate(1.94), "1.9")
			T.eq(Money.rate(3), "3")
			T.eq(Money.rate(0.02), "0.1")
			T.eq(Money.rate(48.26), "48.3")
			T.eq(Money.rate(1250), "1.25K")
			T.eq(Money.rate(0), "0")
		end)
	end)

	T.describe("The words over a studio and its gear", function()
		local env = Offline.new()
		local PlotBuilder = env.require("server/lib/PlotBuilder")
		local world = roblox.Instance.new("Folder")
		local data = player(2)
		local owner = { Name = "Owner", DisplayName = "Owner", UserId = 1 }
		PlotBuilder.build(owner, 1, data, ctx, world, {})
		local studios = world:FindFirstChild("1"):FindFirstChild("Studios")
		local function board(id)
			local gui = studios:FindFirstChild(id):FindFirstChild("StudioFloor"):FindFirstChild("Income")
			return gui:FindFirstChildOfClass("TextLabel").Text
		end

		T.it("every studio says what it earns, and says it again when that changes", function()
			local before = board("garage_booth")
			T.eq(before, "Up to " .. Money.rate(Income.of(data, ctx, "garage_booth", {})) .. " Cash/s")
			PlotBuilder.refreshIncome(owner, data, ctx, world, { cash2x = true })
			T.truthy(board("garage_booth") ~= before)
			for _, item in data.inventory.items do
				item.spot = nil
			end
			PlotBuilder.build(owner, 1, data, ctx, world, {})
			T.eq(board("garage_booth"), "No income yet")
			Admin.furnish(data, ctx)
			PlotBuilder.build(owner, 1, data, ctx, world, {})
			T.eq(board("garage_booth"), before)
		end)

		T.it("the sign comes out of the wall it hangs at, whoever looks from where (audit D3)", function()
			local HouseSigns = env.require("client/world/HouseSigns")
			local gui =
				studios:FindFirstChild("garage_booth"):FindFirstChild("StudioFloor"):FindFirstChild("Income")
			local size = gui.Size
			-- How wide it is in studs, from this far, on a screen of 768 pixels with a lens of 70 degrees.
			local function halfAt(distance)
				local perStud = 768 / (2 * distance * math.tan(math.rad(35)))
				return (size.X.Scale + size.X.Offset / perStud) / 2
			end
			for _, distance in { 14, 30, 60, 100, 140 } do
				for angle = 0, 45, 15 do
					local a = math.rad(angle)
					local before_ = 0.9 + HouseSigns.towards(distance) * math.cos(a)
					local into = halfAt(distance) * math.sin(a)
					T.truthy(before_ >= into - 0.6, distance .. " studs away, " .. angle .. " degrees")
				end
			end
			T.truthy(HouseSigns.towards(5) < 2, "not into the face of whoever stands in front of it")
		end)

		T.it("the name of a device makes way for whoever stands at it (audit D4)", function()
			local HouseSigns = env.require("client/world/HouseSigns")
			local at = roblox.Vector3.new(10, 4, 10)
			T.eq(HouseSigns.isTaken(at, {}), false)
			T.eq(HouseSigns.isTaken(at, { roblox.Vector3.new(20, 4, 10) }), false)
			T.eq(
				HouseSigns.isTaken(at, { roblox.Vector3.new(20, 4, 10), roblox.Vector3.new(11, 5, 13) }),
				true
			)
			T.eq(HouseSigns.isTaken(at, { roblox.Vector3.new(11, 40, 13) }), false, "on the roof")
		end)

		T.it(
			"the names of the gear are hidden by walls and show only close by, but in the close-up",
			function()
				local GearTags = env.require("client/world/GearTags")
				local tags = {}
				for _, inst in studios:FindFirstChild("garage_booth"):FindFirstChild("Items"):GetDescendants() do
					if inst:IsA("BillboardGui") then
						table.insert(tags, inst)
						T.eq(inst.AlwaysOnTop, false)
						T.truthy(inst.MaxDistance < 30)
					end
				end
				T.truthy(#tags >= 5, #tags .. " names")
				local reach = tags[1].MaxDistance
				GearTags.lookInto(studios:FindFirstChild("garage_booth"))
				for _, tag in tags do
					T.eq(tag.MaxDistance, GearTags.FAR)
					T.eq(
						tag.Enabled,
						tag.Name ~= "Gain",
						"only the names, the sockets are what matters there"
					)
				end
				GearTags.lookInto(nil)
				for _, tag in tags do
					T.eq(tag.MaxDistance, reach)
					T.eq(tag.Enabled, true)
				end
			end
		)
	end)
end
