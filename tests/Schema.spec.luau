local Actions = require("../src/shared/game/Actions")
local Inventory = require("../src/shared/studio/Inventory")
local Schema = require("../src/shared/save/Schema")
local Starter = require("./lib/Starter")
local economy = require("../src/shared/config/economy")
local Layout = require("../src/shared/studio/Layout")
local legacySlots = require("../src/shared/save/legacySlots")
local Site = require("../src/shared/plot/Site")
local plot = require("../src/shared/config/plot")
local studios = require("../src/shared/config/studios")

return function(T)
	T.describe("Schema.template", function()
		T.it("fresh player: no plot, no Cash, no studio, starter cables", function()
			local d = Schema.template()
			T.eq(d.version, Schema.CURRENT_VERSION)
			T.eq(d.plot, nil)
			T.eq(d.cash, 0, "the starting Cash comes with the plot")
			T.eq(d.funded, false)
			T.eq(next(d.studios), nil, "they choose where the first one goes")
			T.eq(next(d.inventory.items), nil)
			for _, id in economy.starterCables do
				T.truthy(d.cables[id], id)
			end
		end)
		T.it("each template is a separate table", function()
			local a, b = Schema.template(), Schema.template()
			a.cash = 1
			T.eq(b.cash, 0)
		end)
	end)

	T.describe("Schema.migrate", function()
		T.it("nil or non-table becomes a fresh template", function()
			for _, raw in { nil, 5, "x", true } do
				local d = Schema.migrate(raw)
				T.truthy(d)
				T.eq(d.cash, 0)
				T.eq(d.funded, false)
			end
		end)

		T.it("valid current data survives a round trip unchanged", function()
			local d = Starter.furnished(Actions.context())
			d.plot = 3
			d.cash = 1234
			d.reputation = 7
			d.cables.xlr_premium = true
			d.stats.sessions = 3
			local m = Schema.migrate(d)
			T.eq(m.cash, 1234)
			T.eq(m.reputation, 7)
			T.truthy(m.cables.xlr_premium)
			T.eq(m.stats.sessions, 3)
			T.eq(#Inventory.placedIn(m.inventory, "garage_booth"), Starter.ITEMS)
			T.eq(m.plot, 3)
			T.eq(m.funded, true, "the starting Cash is not handed out twice")
		end)

		T.it("roofs are on until the player takes them off, and that is kept (version 9)", function()
			local d = Schema.template()
			T.eq(d.roof, true)
			T.eq(Actions.setRoof(d, false), true)
			T.eq(Actions.setRoof(d, false), false, "nothing new")
			T.eq(Schema.migrate(d).roof, false)
			local old = Starter.furnished(Actions.context())
			old.version, old.roof = 8, nil
			T.eq(Schema.migrate(old).roof, true)
			old.roof = "no"
			T.eq(Schema.migrate(old).roof, true)
		end)

		T.it("v0 shape migrates to the current version", function()
			local m = Schema.migrate({ money = 500, rep = 4 })
			T.eq(m.version, Schema.CURRENT_VERSION)
			T.eq(m.cash, 500)
			T.eq(m.reputation, 4)
		end)

		local function v1(sessions, done)
			return {
				version = 1,
				cash = 77,
				reputation = 1,
				studios = { garage_booth = { unlocked = true, connections = {} } },
				inventory = {
					items = { i1 = { defId = "mic_dynamic", slot = "garage_booth/src1" } },
					slots = { ["garage_booth/src1"] = "i1" },
					nextId = 2,
				},
				tutorial = { acks = { welcome = true }, done = done },
				stats = { sessions = sessions },
			}
		end

		T.it("v1: whoever finished a session keeps everything and gets no second start", function()
			local m = Schema.migrate(v1(2, true))
			T.eq(m.version, Schema.CURRENT_VERSION)
			T.eq(m.cash, 77)
			T.eq(m.inventory.items.i1.defId, "mic_dynamic")
			T.eq(m.funded, true)
			T.eq(m.plot, nil, "they still choose a plot")
			T.truthy(m.tutorial.done)
		end)

		T.it("v1: whoever never finished a session starts over with the new opening", function()
			local m = Schema.migrate(v1(0, false))
			T.eq(m.cash, 0)
			T.eq(next(m.inventory.items), nil)
			T.eq(m.funded, false)
		end)

		T.it("a save that lost its gear gets the starting Cash again", function()
			local d = Starter.furnished(Actions.context())
			d.inventory = nil
			T.eq(Schema.migrate(d).funded, false)
		end)

		T.it("refuses data from a newer version (no downgrade overwrite)", function()
			local m, err = Schema.migrate({ version = 99, cash = 5 })
			T.eq(m, nil)
			T.eq(err, "FUTURE_VERSION")
		end)

		T.it("corrupted numbers are normalised", function()
			local m = Schema.migrate({
				version = 2,
				cash = 0 / 0,
				reputation = -50,
				stats = { revenue = math.huge },
				plot = -4,
			})
			T.eq(m.cash, 0, "NaN cash -> 0")
			T.eq(m.plot, nil, "no such plot")
			T.eq(m.reputation, 0, "negative reputation -> 0")
			T.truthy(m.stats.revenue < math.huge, "infinite revenue clamped")
		end)

		T.it("unknown fields are dropped", function()
			local m = Schema.migrate({ version = 2, cash = 10, hacked = true })
			T.eq((m :: any).hacked, nil)
		end)

		T.it("before version 6 everybody had a Garage Booth", function()
			local m = Schema.migrate({ version = 2, studios = { garage_booth = { unlocked = false } } })
			T.truthy(m.studios.garage_booth.unlocked)
			T.eq(next(Schema.migrate({ version = 6, cash = 5 }).studios), nil, "now they may have none yet")
		end)

		T.it("v5: studios stand where they always stood, with what is in them", function()
			local raw = { version = 5, studios = {}, inventory = { items = {}, nextId = 9 } }
			for i, kind in studios do
				raw.studios[kind.id] = { unlocked = true, connections = {}, style = "rock" }
				raw.inventory.items["i" .. i] =
					{ defId = "mic_dynamic", spot = { studio = kind.id, x = 9, z = 15, r = 0 } }
			end
			local m = Schema.migrate(raw)
			for i, kind in studios do
				local s, usual = m.studios[kind.id], plot.usual[kind.id]
				T.eq(s.x .. " " .. s.z .. " " .. s.r, usual.x .. " " .. usual.z .. " " .. usual.r, kind.id)
				T.eq(s.style, "rock")
				T.eq(m.inventory.items["i" .. i].spot.studio, kind.id)
			end
		end)

		T.it("v7: gear of the smaller studios keeps its place in the larger ones", function()
			local raw = {
				version = 7,
				studios = {
					garage_booth = { unlocked = true, x = 60, z = 100, r = 0 },
					recording_studio = { unlocked = true, x = 300, z = 110, r = 0 },
				},
				inventory = {
					items = {
						i1 = {
							defId = "mic_dynamic",
							spot = { studio = "garage_booth", x = 12, z = 14, r = 0 },
						},
						i2 = {
							defId = "poster_band",
							spot = { studio = "garage_booth", x = 23.5, z = 9, r = 270 },
						},
						i3 = {
							defId = "piano",
							spot = { studio = "recording_studio", x = 20, z = 20, r = 0 },
						},
						i4 = {
							defId = "mixer_16ch",
							spot = { studio = "recording_studio", x = 12, z = 8, r = 0 },
						},
					},
					nextId = 5,
				},
			}
			local items = Schema.migrate(raw).inventory.items
			local function at(id)
				local spot = items[id].spot
				return spot.x .. " " .. spot.z
			end
			T.eq(at("i1"), "18 14", "in the middle again")
			T.eq(at("i3"), "30 25", "still behind the glass")
			T.eq(at("i4"), "22 8", "still in the control room")
			if Layout.isWallItem("poster_band") then
				T.eq(at("i2"), "35.5 9", "on the same wall")
			end
			raw.version = 8
			items = Schema.migrate(raw).inventory.items
			T.eq(at("i1"), "12 14", "only once")
		end)

		T.it("v6: any number of studios keep their places; one on a place it may not have moves", function()
			local raw = {
				version = 6,
				studios = {
					garage_booth = { unlocked = true, x = 60, z = 100, r = 90 },
					garage_booth_2 = { unlocked = true, x = 62, z = 100, r = 90 }, -- in the first one
					pro_studio_3 = { unlocked = true, x = 0 / 0, z = 5, r = 0 },
					garage_booth_99999 = { unlocked = true, x = 200, z = 110, r = 0 },
					castle = { unlocked = true, x = 200, z = 110, r = 0 },
					band_room = { unlocked = false },
				},
				inventory = {
					items = {
						i1 = { defId = "mic_dynamic", spot = { studio = "band_room", x = 9, z = 15, r = 0 } },
					},
					nextId = 2,
				},
			}
			local m = Schema.migrate(raw)
			T.eq(m.studios.garage_booth.x, 60)
			T.eq(m.studios.garage_booth.r, 90)
			T.truthy(m.studios.garage_booth_2 and m.studios.pro_studio_3)
			T.eq(m.studios.garage_booth_99999, nil)
			T.eq(m.studios.castle, nil)
			T.eq(m.studios.band_room, nil)
			T.eq(m.inventory.items.i1.spot, nil, "gear of a studio that is not there comes back")
			local sites = Site.list(m.studios)
			T.eq(#sites, 3)
			for i, site in sites do
				local others = table.clone(sites)
				table.remove(others, i)
				T.truthy(Site.check(site.id, site, others), site.id)
			end
			local again = Schema.migrate(m)
			T.eq(again.studios.pro_studio_3.x, m.studios.pro_studio_3.x, "and stay there")
		end)

		T.it("inventory: nextId moves above existing ids; broken entries are dropped", function()
			local m = Schema.migrate({
				version = 3,
				inventory = { items = { i7 = { defId = "mic_dynamic" }, bad = 5 }, nextId = 2 },
			})
			T.eq(m.inventory.nextId, 8)
			T.eq(m.inventory.items.bad, nil)
			local newId = Inventory.add(m.inventory, "mic_dynamic")
			T.eq(newId, "i8", "never reuses an existing id")
		end)

		T.it("spots: good ones stay, impossible ones go back to the gear", function()
			local function spotOf(spot)
				local items = { i1 = { defId = "mic_dynamic", spot = spot } }
				local m = Schema.migrate({ version = 3, inventory = { items = items, nextId = 2 } })
				return m.inventory.items.i1.spot
			end
			local good = spotOf({ studio = "garage_booth", x = 6.5, z = 14, r = 45 })
			T.eq(good.x, 12.5, "moved with the wall it is near: the studio is 12 wider now")
			T.eq(good.r, 45)
			T.eq(spotOf({ studio = "nope", x = 6, z = 14, r = 0 }), nil)
			T.eq(spotOf({ studio = "garage_booth", x = 0 / 0, z = 14, r = 0 }), nil)
			T.eq(spotOf({ studio = "garage_booth", x = 900, z = 14, r = 0 }), nil)
			T.eq(spotOf({ x = 1, z = 1 }), nil)
			T.eq(spotOf("garage_booth"), nil)
		end)

		-- A version 2 save with something in every slot of both studios.
		local function v2()
			local KIND = {
				src = "mic_dynamic",
				rack = "mixer_4ch",
				out = "speaker_small",
				pwr = "power_strip_4",
				dec = "lamp_floor",
			}
			local items, slots, n = {}, {}, 0
			for key in legacySlots do
				n += 1
				local id = "i" .. n
				items[id] = { defId = KIND[string.match(key, "/(%a+)")], slot = key }
				slots[key] = id
			end
			items.loose = { defId = "mic_dynamic" }
			items.wrong = { defId = "mic_dynamic", slot = "garage_booth/src1" } -- the slot has another item
			return {
				version = 2,
				cash = 90,
				funded = true,
				plot = 4,
				studios = {
					garage_booth = { unlocked = true, connections = {} },
					practice_room = { unlocked = true, connections = {} },
				},
				inventory = { items = items, slots = slots, nextId = n + 1 },
			}
		end

		T.it("v2: gear in fixed slots keeps its place on the free floor", function()
			local raw = v2()
			local m = Schema.migrate(raw)
			T.eq(m.version, Schema.CURRENT_VERSION)
			T.eq(m.cash, 90)
			T.eq(m.funded, true)
			T.eq((m.inventory :: any).slots, nil)
			T.eq(m.inventory.items.loose.spot, nil)
			T.eq(m.inventory.items.wrong.spot, nil)
			for id, item in raw.inventory.items do
				if raw.inventory.slots[item.slot or ""] == id then
					local spot, at = m.inventory.items[id].spot, legacySlots[item.slot]
					T.truthy(spot, item.slot .. " found room")
					local moved = math.sqrt((spot.x - at[1]) ^ 2 + (spot.z - at[2]) ^ 2)
					T.truthy(moved < 4.5, string.format("%s moved %.1f", item.slot, moved))
				end
			end
			for _, studio in studios do
				local placed = Inventory.placedIn(m.inventory, studio.id)
				for index, item in placed do
					local others = table.clone(placed)
					table.remove(others, index)
					T.truthy(
						Layout.check(studio, item.defId, item.spot, others),
						studio.id .. " " .. item.defId
					)
				end
			end
			-- And the result is stable: loading it again changes nothing.
			local again = Schema.migrate(m)
			T.eq(again.inventory.items.i1.spot.x, m.inventory.items.i1.spot.x)
		end)

		T.it("v2: cables stay plugged in", function()
			local ctx = Actions.context()
			local raw = v2()
			raw.inventory.items = {
				i1 = { defId = "mic_dynamic", slot = "garage_booth/src1" },
				i2 = { defId = "mixer_2ch", slot = "garage_booth/rack1" },
			}
			raw.inventory.slots = { ["garage_booth/src1"] = "i1", ["garage_booth/rack1"] = "i2" }
			raw.studios.garage_booth.connections = {
				{
					from = { deviceId = "i1", portId = "out" },
					to = { deviceId = "i2", portId = "in1" },
					cableId = "xlr_basic",
				},
			}
			local m = Schema.migrate(raw)
			T.eq(#Actions.buildGraph(m, ctx, "garage_booth").connections, 1)
		end)

		T.it("cables only accept true values", function()
			local m = Schema.migrate({ version = 2, cables = { xlr_premium = true, ts_premium = "yes" } })
			T.truthy(m.cables.xlr_premium)
			T.eq(m.cables.ts_premium, nil)
		end)
	end)
end
