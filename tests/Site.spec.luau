-- Where studios may stand on a plot (D54), and that clients get to every door however they stand.
local Layout = require("../src/shared/studio/Layout")
local Route = require("../src/shared/clients/Route")
local Site = require("../src/shared/plot/Site")
local Studios = require("../src/shared/studio/Studios")
local plot = require("../src/shared/config/plot")

local W, D = plot.size[1], plot.size[2]

local function at(x, z, r)
	return { x = x, z = z, r = r or 0 }
end

local function why(studioId, spot, others)
	return select(2, Site.check(studioId, spot, others or {}))
end

return function(T)
	T.describe("Studios", function()
		T.it("every studio has an id of its own that says what it is", function()
			T.eq(Studios.typeOf("garage_booth"), "garage_booth")
			T.eq(Studios.typeOf("garage_booth_12"), "garage_booth")
			T.eq(Studios.def("garage_booth_12").displayName, "Garage Booth 12")
			T.eq(Studios.def("garage_booth_12").typeId, "garage_booth")
			T.eq(Studios.def("garage_booth"), Studios.def("garage_booth"), "made once")
			for _, bad in { "", "castle", "castle_2", "garage_booth_0", "garage_booth_501", "garage_booth_x" } do
				T.eq(Studios.def(bad), nil, bad)
			end
		end)

		T.it("the next one fills a gap, and costs more the more there are", function()
			T.eq(Studios.nextId({}, "band_room"), "band_room")
			T.eq(Studios.nextId({ band_room = 1, band_room_3 = 1 }, "band_room"), "band_room_2")
			T.eq(Studios.nextId({ band_room_2 = 1 }, "band_room"), "band_room")
			T.eq(Studios.count({ band_room = 1, band_room_3 = 1, garage_booth = 1 }, "band_room"), 2)
			for _, kind in Studios.types do
				local before = -1
				for n = 0, 12 do
					local price = Studios.price(kind.id, n)
					T.truthy(price > before and price < 1e15, kind.id .. " " .. n)
					before = price
				end
			end
		end)

		T.it("are listed small ones first, then in the order they were built", function()
			local list =
				Studios.sorted({ "pro_studio", "garage_booth_10", "garage_booth_2", "nope", "garage_booth" })
			T.eq(table.concat(list, " "), "garage_booth garage_booth_2 garage_booth_10 pro_studio")
		end)

		T.it("two small ones count as much as the second kind", function()
			local one = { unlocked = true }
			T.eq(Studios.stage({}), 0)
			T.eq(Studios.stage({ garage_booth = one }), 1)
			T.eq(Studios.stage({ garage_booth = one, garage_booth_2 = one }), 2)
			T.eq(Studios.stage({ garage_booth = one, garage_booth_2 = one, garage_booth_3 = one }), 2)
			T.eq(Studios.stage({ pro_studio_2 = one }), 5)
		end)
	end)

	T.describe("Site", function()
		T.it("a studio's own coordinates and the plot's agree, however it is turned", function()
			for r = 0, 270, 90 do
				local site = Site.of("band_room", at(80, 100, r))
				for _, p in { { x = 0, z = 0 }, { x = 32, z = 5 }, { x = 7, z = 28 } } do
					local back = Site.toStudio(site, Site.toPlot(site, p))
					T.near(back.x, p.x)
					T.near(back.z, p.z)
				end
				local out, facing = Site.outside(site), Layout.facing(r)
				T.near(out.x - site.x, facing.x * (site.d / 2 + 3.5), 1e-6, "the door is on side " .. r)
				T.near(out.z - site.z, facing.z * (site.d / 2 + 3.5))
				T.truthy(Site.contains(site, Site.inside(site)) and not Site.contains(site, out))
			end
		end)

		T.it("every kind has a usual place, and all five fit next to each other", function()
			local sites = {}
			for _, kind in Studios.types do
				local spot = plot.usual[kind.id]
				T.eq(why(kind.id, spot, sites), nil, kind.id)
				table.insert(sites, Site.of(kind.id, spot))
			end
		end)

		T.it("says why not", function()
			local garage = Site.of("garage_booth", at(60, 90)) -- 36 wide, 32 deep
			T.eq(why("garage_booth", at(2, 60)), "OFF_PLOT")
			T.eq(why("garage_booth", at(61, 60)), "OFF_PLOT", "not on the grid")
			T.eq(why("garage_booth", at(60, 60, 45)), "OFF_PLOT", "not square")
			T.eq(why("garage_booth", at(180, 30)), "KEEP_FREE", "the yard")
			T.eq(why("garage_booth", at(200, 90)), "KEEP_FREE", "the Green Room")
			T.eq(why("garage_booth", at(96, 90), { garage }), "TOO_CLOSE")
			T.eq(why("garage_booth", at(98, 90), { garage }), nil)
			T.eq(why("garage_booth", at(60, 56), { garage }), "DOOR_BLOCKED", "in front of its door")
			T.eq(why("garage_booth", at(60, 52), { garage }), nil)
			T.eq(why("garage_booth", at(20, 60, 270)), "DOOR_BLOCKED", "its own door over the edge")
		end)

		T.it("nobody can be walled in", function()
			-- A courtyard: three studios around a door that looks at them.
			local sites = {
				Site.of("garage_booth", at(60, 130, 0)),
				Site.of("garage_booth_2", at(22, 100, 180)),
				Site.of("garage_booth_3", at(98, 100, 180)),
			}
			for i, site in sites do
				local others = table.clone(sites)
				table.remove(others, i)
				T.eq(why(site.id, site, others), nil, "before: " .. site.id)
			end
			T.eq(why("garage_booth_4", at(60, 84, 0), sites), "NO_WAY")
			T.eq(why("garage_booth_4", at(62, 60, 0), sites), nil, "with a way out it may stand there")
		end)

		T.it("fits any wish onto the grid, and finds a free place near it", function()
			for _, kind in Studios.types do
				for _, wish in { at(-1e6, 1e6, 1), at(9, 9, 100), at(177.7, 63.3, 359), at(320, 0, 180) } do
					local spot = Site.fit(kind.id, wish)
					local again = Site.fit(kind.id, spot)
					T.truthy(again.x == spot.x and again.z == spot.z and again.r == spot.r, "stays")
					local free = Site.nearest(kind.id, wish, {})
					T.eq(why(kind.id, free), nil, kind.id)
				end
			end
		end)

		T.it("a plot takes many studios, and there is a way to every door of a full one", function()
			for _, typeId in { "garage_booth", "pro_studio" } do
				local sites = {}
				for n = 1, 60 do
					local id = if n == 1 then typeId else typeId .. "_" .. n
					local spot = Site.nearest(id, plot.usual[typeId], sites)
					if not spot then
						break
					end
					table.insert(sites, Site.of(id, spot))
				end
				T.truthy(#sites >= (if typeId == "garage_booth" then 24 else 8), typeId .. ": " .. #sites)
				T.eq(next(Site.cutOff(sites)), nil)
				-- Clients really find these ways, without walking through anything.
				local blocks = Site.blocks(sites)
				local station = Route.approach(1, 1)
				for _, site in sites do
					local list = Route.toStudio(station[1], site, {}, station, blocks)
					local before = station[1]
					for i = 1, #list - 1 do -- the last step is through the door
						local p = list[i]
						for t = 0, 1, 0.05 do
							local x, z = before.x + (p.x - before.x) * t, before.z + (p.z - before.z) * t
							for _, other in sites do
								T.falsy(
									Site.contains(other, { x = x, z = z }),
									site.id .. " through " .. other.id
								)
							end
						end
						before = p
					end
				end
			end
		end)

		T.it("reads a place from a save, or nothing", function()
			local spot = Site.read("garage_booth", { x = 60, z = 60, r = 90 })
			T.eq(spot.x .. " " .. spot.z .. " " .. spot.r, "60 60 90")
			for _, bad in
				{
					5,
					{},
					{ x = 0 / 0, z = 1, r = 1 },
					{ x = math.huge, z = 1, r = 1 },
					{ x = "1", z = 1, r = 1 },
				}
			do
				T.eq(Site.read("garage_booth", bad), nil)
			end
			T.eq(Site.read("castle", { x = 60, z = 60, r = 90 }), nil)
		end)

		T.it("the yard, the lobby and the Green Room are inside the plot", function()
			for _, r in plot.reserved do
				T.truthy(r[1] >= 0 and r[2] >= 0 and r[3] <= W and r[4] <= D)
			end
			for _, r in plot.walls do
				local inside = false
				for _, free in plot.reserved do
					inside = inside
						or (r[1] >= free[1] and r[3] <= free[3] and r[2] >= free[2] and r[4] <= free[4])
				end
				T.truthy(inside, "a wall where a studio may stand")
			end
		end)
	end)
end
