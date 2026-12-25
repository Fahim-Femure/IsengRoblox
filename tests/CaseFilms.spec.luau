-- The films of the Encore cases being opened (D64, D65): which part of the one video belongs to which instrument, the
-- player on the screen, and what happens when the video is slow, stuck or not there at all. Roblox's side of a
-- VideoFrame is a stand-in here, with every behaviour its documentation leaves open; that it really plays can only be
-- seen in Studio.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Cases = require("../src/shared/cases/Cases")
local Films = require("../src/shared/cases/Films")
local Offline = require("./lib/Offline")
local cases = require("../src/shared/config/cases")
local config = require("../src/shared/config/caseFilms")

local ID = 123456789012345

-- A client with a real PlayerGui, tweens that end at once, and a clock that only `wait` moves. `id`: of the video.
local function client(id, more)
	local gui = roblox.Instance.new("Folder")
	local calm = false
	local listening, spawned = {}, {}
	local windowGone = nil
	local services = {
		Players = {
			LocalPlayer = {
				UserId = 7,
				WaitForChild = function()
					return gui
				end,
			},
		},
		MarketplaceService = {
			PromptProductPurchaseFinished = {
				Connect = function(_, callback)
					windowGone = callback
				end,
			},
		},
		GuiService = setmetatable({}, {
			__index = function(_, key)
				return if key == "ReducedMotionEnabled" then calm else nil
			end,
		}),
		TextService = {
			GetTextSize = function(_, text, size)
				return roblox.Vector2.new(#text * size * 0.4, size)
			end,
		},
		TweenService = {
			Create = function(_, target, _, goal)
				return {
					Play = function()
						for key, value in goal do
							target[key] = value
						end
					end,
				}
			end,
		},
	}
	local fakes = { caseFilms = table.clone(config) }
	fakes.caseFilms.id = id
	for name, fake in more or {} do
		fakes[name] = fake
	end
	local env = Offline.new(fakes, services, function(name)
		return {
			FireServer = function() end,
			OnClientEvent = {
				Connect = function(_, callback)
					listening[name] = callback
				end,
			},
		}
	end)
	local at = 1000
	env.clock = function()
		return at
	end
	env.task.spawn = function(callback, ...)
		table.insert(spawned, { callback, ... })
	end
	return {
		env = env,
		gui = gui,
		listening = listening,
		spawned = spawned,
		setCalm = function(on)
			calm = on
		end,
		closeWindow = function(userId)
			windowGone(userId, 5, true)
		end,
		pass = function(seconds)
			at += seconds
		end,
		now = function()
			return at
		end,
	}
end

local function find(root, name)
	return root:FindFirstChild(name, true)
end

-- Plays the film of an instrument on a screen where Roblox behaves as told:
--   loadsAfter: seconds until the video is there (nil: at once, false: never)
--   forgets: a jump before the video plays is lost, it starts at the beginning
--   lands: seconds a jump takes; until then it plays on where it was
--   freezes: the position is right at once, but nothing moves for this long
--   stuckAt: the position in the film where it stops for good
--   leapsAt: the position in the film where this computer hangs for three seconds, while the video plays on
--   restarts: every so many seconds the video starts from its beginning
-- `during`: called before every step, with the position in the film. Returns how it ended and what was seen.
local function play(screen, itemId, how, during)
	local CaseFilm = screen.env.require("client/ui/CaseFilm")
	CaseFilm.load()
	local film = Films.of(itemId) or { from = 0, to = 0 }
	local video, curtain = find(screen.gui, "Video"), find(screen.gui, "Curtain")
	local asked = screen.now()
	local wrote, goal, goalAt, frozenTill, began = 0, nil, 0, nil, false
	local leapt, restartAt = false, how.restarts
	local seen = { shown = 0, words = nil, starts = 0, bad = nil, steps = 0 }
	if video and how.loadsAfter == nil then
		video.IsLoaded = true
	end

	local function inside(p)
		return p >= film.from - config.black - 1e-6 and p <= film.from + config.slot - config.black + 1e-6
	end
	local function step(seconds)
		seen.steps += 1
		assert(seen.steps < 4000, "it never ends")
		assert(video, "there is no video on the screen")
		if during then
			during(video.TimePosition - film.from)
		end
		local visible, loud = not curtain.Visible, video.Volume > 0
		if how.leapsAt and not leapt and video.TimePosition >= film.from + how.leapsAt then
			leapt = true
			seconds += 3
			visible, loud = false, false -- nobody can help what is seen in that moment
		end
		screen.pass(seconds)
		if how.loadsAfter and screen.now() >= asked + how.loadsAfter then
			video.IsLoaded = true
		end
		if video.Playing then
			if video.TimePosition ~= wrote then -- somebody jumped
				if not began and how.forgets then
					video.TimePosition = 0
				elseif how.lands then
					goal, goalAt = video.TimePosition, screen.now() + how.lands
					video.TimePosition = wrote
				elseif how.freezes then
					frozenTill = screen.now() + how.freezes
				end
			end
			began = true
			if goal and screen.now() >= goalAt then
				video.TimePosition, goal = goal, nil
			end
			local before = video.TimePosition
			local stuck = how.stuckAt and before >= film.from + how.stuckAt
			if not stuck and not (frozenTill and screen.now() < frozenTill) then
				video.TimePosition = before + seconds
			end
			if restartAt and screen.now() - asked >= restartAt then
				restartAt += how.restarts
				video.TimePosition, before = 0, video.TimePosition
			end
			wrote = video.TimePosition
			if (visible or loud) and not (inside(before) and (restartAt or inside(wrote))) then
				seen.bad = seen.bad or string.format("%.2f could be seen or heard", before)
			end
			if visible then
				seen.shown += seconds
			end
		else
			wrote = video.TimePosition
		end
	end

	local skip = false
	seen.skip = function()
		skip = true
	end
	local ending = CaseFilm.play(film, {
		wait = step,
		skipped = function()
			return skip
		end,
		onStart = function()
			seen.starts += 1
		end,
		onName = function()
			seen.words = (seen.words or 0) + 1
			seen.wordsAt = video.TimePosition - film.from
		end,
	})
	seen.took = screen.now() - asked
	seen.video, seen.curtain, seen.film, seen.CaseFilm = video, curtain, film, CaseFilm
	return ending, seen
end

-- Nothing of the film is left on the screen or in the ears.
local function isAway(T, seen)
	T.eq(seen.CaseFilm.isOn(), false, "on")
	T.eq(seen.video.Playing, false, "playing")
	T.eq(seen.video.Volume, 0, "volume")
	T.eq(find(seen.video.Parent.Parent, "Black").Size, roblox.UDim2.fromOffset(1, 1), "size")
end

return function(T)
	T.describe("The films of the cases", function()
		T.it("are in the video in the order it was made in", function()
			local script_ = fs.readFile("art/blender/encore/openings/timeline.py")
			local list = string.match(script_, "CASES = {(.-)\n}")
			local made = {}
			for legend, mythic in string.gmatch(list, '%("(%w+)", "(%w+)"%)') do
				table.insert(made, legend)
				table.insert(made, mythic)
			end
			T.eq(#made, 12)
			T.eq(table.concat(config.order, " "), table.concat(made, " "))
			local film = fs.readFile("art/blender/encore/openings/film.py")
			T.eq(tonumber(string.match(film, "\nSLOT = (%d+)")), config.slot)
			T.near(tonumber(string.match(film, "\nBLACK = (%d+)")) / 30, config.black, 1e-6)
		end)

		T.it("there is one for every instrument, and none for anything else", function()
			for _, item in cases.items do
				T.truthy(Films.of(item.id), item.id)
			end
			T.eq(Films.of("kazoo"), nil)
		end)

		T.it("are as long as their rating says, and never reach the next one", function()
			local starts = {}
			for _, item in cases.items do
				local film = Films.of(item.id)
				T.near(film.to - film.from, if item.rating == "mythic" then 13.5 else 13, 1e-6, item.id)
				T.truthy(film.to - film.from <= config.slot - config.black, item.id)
				T.falsy(starts[film.from], item.id)
				starts[film.from] = true
			end
			T.eq(Films.of("forgefire").from, 0)
			T.eq(Films.of("eclipse").from, 154)
		end)

		T.it("fit into a video Roblox takes: five minutes", function()
			T.truthy(#config.order * config.slot <= 300)
		end)

		T.it("are there once the video has a number", function()
			local without = client(0).env.require("shared/cases/Films")
			local with = client(ID).env.require("shared/cases/Films")
			T.eq(without.isReady(), false)
			T.eq(with.isReady(), true)
			T.eq(with.url(), "rbxassetid://123456789012345")
		end)
	end)

	T.describe("The player of the films", function()
		T.it("asks for the video once, out of sight and silent", function()
			local screen = client(ID)
			local CaseFilm = screen.env.require("client/ui/CaseFilm")
			T.eq(CaseFilm.load(), true)
			T.eq(CaseFilm.load(), false, "a second time")
			local videos = {}
			for _, inst in screen.gui:GetDescendants() do
				if inst:IsA("VideoFrame") then
					table.insert(videos, inst)
				end
			end
			T.eq(#videos, 1)
			T.eq(videos[1].Video, "rbxassetid://123456789012345")
			T.eq(videos[1].Looped, false)
			isAway(T, { CaseFilm = CaseFilm, video = videos[1] })
		end)

		T.it("covers the whole screen, also beside a notch, and keeps the words clear of it", function()
			local screen = client(ID)
			local CaseFilm = screen.env.require("client/ui/CaseFilm")
			CaseFilm.load()
			local insets = roblox.Enum.ScreenInsets
			T.eq(screen.gui:FindFirstChild("CaseFilm").ScreenInsets, insets.None)
			T.eq(CaseFilm.front().ScreenInsets, insets.DeviceSafeInsets)
		end)

		T.it("asks for nothing while the video has no number", function()
			local screen = client(0)
			T.eq(screen.env.require("client/ui/CaseFilm").load(), false)
			T.eq(#screen.gui:GetChildren(), 0)
		end)

		T.it("plays every film to its end and stays on its last picture", function()
			for _, item in cases.items do
				local ending, seen = play(client(ID), item.id, {})
				T.eq(ending, "ended", item.id)
				T.eq(seen.bad, nil, item.id)
				T.eq(seen.video.Playing, false, item.id)
				local at = seen.video.TimePosition
				T.truthy(at >= seen.film.to - 0.15, item.id .. " stopped too early: " .. at - seen.film.from)
				T.truthy(at <= seen.film.from + config.slot - config.black, item.id .. " stopped too late")
				T.eq(seen.curtain.Visible, false, item.id)
				T.eq(find(seen.video.Parent.Parent, "Black").Size, roblox.UDim2.fromScale(1, 1), item.id)
				T.eq(seen.CaseFilm.isOn(), true, item.id)
				T.truthy(
					seen.shown >= seen.film.to - seen.film.from - 0.4,
					item.id .. " was hidden for too long"
				)
			end
		end)

		T.it("says when it starts, and when it is time for the words", function()
			local _, seen = play(client(ID), "halcyon", {})
			T.eq(seen.starts, 1)
			T.eq(seen.words, 1)
			T.near(seen.wordsAt, 13.5 - config.words, 0.1)
		end)

		T.it("shows and sounds nothing but its own film, however Roblox jumps", function()
			for name, how in
				{
					["forgets the first jump"] = { forgets = true },
					["takes a while to land"] = { lands = 0.8 },
					["forgets, then takes a while"] = { forgets = true, lands = 0.6 },
					["shows a still picture first"] = { freezes = 1.5 },
					["loads late"] = { loadsAfter = 2 },
				}
			do
				for _, itemId in { "forgefire", "ringfall", "eclipse" } do
					local ending, seen = play(client(ID), itemId, how)
					T.eq(ending, "ended", name .. ", " .. itemId)
					T.eq(seen.bad, nil, name .. ", " .. itemId)
					T.truthy(seen.took <= 13.5 + 3, name .. ", " .. itemId .. " took " .. seen.took)
				end
			end
		end)

		T.it("is heard while it is seen", function()
			local loudest = 0
			local screen = client(ID)
			local _, seen = play(screen, "forgefire", {}, function(at)
				if at > 1 then
					loudest = math.max(loudest, find(screen.gui, "Video").Volume)
				end
			end)
			T.eq(loudest, config.volume)
			T.truthy(seen.shown > 10)
		end)

		T.it("gives up when the video does not come", function()
			local ending, seen = play(client(ID), "eclipse", { loadsAfter = false })
			T.eq(ending, "failed")
			T.eq(seen.starts, 0)
			T.near(seen.took, config.patience, 0.2)
			isAway(T, seen)
		end)

		T.it("does not wait again for a video that had time enough", function()
			local screen = client(ID)
			screen.env.require("client/ui/CaseFilm").load()
			screen.pass(60)
			local ending, seen = play(screen, "eclipse", { loadsAfter = false })
			T.eq(ending, "failed")
			T.truthy(seen.took <= 1, seen.took .. " seconds of black")
		end)

		T.it("gives up when the video does not move", function()
			local ending, seen = play(client(ID), "stonequake", { stuckAt = -1 })
			T.eq(ending, "failed")
			T.eq(seen.starts, 0)
			T.eq(seen.shown, 0)
			T.truthy(seen.took <= config.patience + 0.5, seen.took .. " seconds of black")
			isAway(T, seen)
		end)

		T.it("goes on with the prize when it is stuck in the middle", function()
			local ending, seen = play(client(ID), "stonequake", { stuckAt = 6 })
			T.eq(ending, "skipped")
			isAway(T, seen)
		end)

		T.it("keeps the picture when it is stuck under the words", function()
			local ending, seen = play(client(ID), "stonequake", { stuckAt = 12.5 })
			T.eq(ending, "ended")
			T.eq(seen.words, 1)
			T.eq(seen.CaseFilm.isOn(), true)
			T.eq(seen.video.Playing, false)
		end)

		T.it("never stays on another film when the computer hangs at the end", function()
			for _, at in { 8, 12.5, 12.9 } do
				local ending, seen = play(client(ID), "stonequake", { leapsAt = at })
				T.eq(ending, "ended", "hangs at " .. at)
				T.eq(seen.words, 1, "hangs at " .. at)
				T.truthy(seen.took <= 13 + 3 + 0.5, "it starts anew after it hung at " .. at)
				T.eq(seen.video.Playing, false, "hangs at " .. at)
				if seen.video.TimePosition > seen.film.from + config.slot - config.black then
					T.eq(seen.curtain.Visible, true, "the next film can be seen after " .. at)
					T.eq(seen.video.Volume, 0, "the next film can be heard after " .. at)
				end
			end
		end)

		T.it("ends, whatever the video does", function()
			for _, itemId in { "forgefire", "ringfall" } do
				local ending, seen = play(client(ID), itemId, { restarts = 3 })
				T.eq(ending, "skipped", itemId)
				T.eq(seen.bad, nil, itemId)
				T.eq(seen.starts, 1, itemId)
				T.truthy(seen.took <= 13.5 + 2 * config.patience + 1, itemId .. " took " .. seen.took)
				isAway(T, seen)
			end
		end)

		T.it("stops at once when it is skipped, also while it is still loading", function()
			for _, how in { {}, { loadsAfter = false } } do
				local screen = client(ID)
				local CaseFilm = screen.env.require("client/ui/CaseFilm")
				CaseFilm.load()
				find(screen.gui, "Video").IsLoaded = how.loadsAfter == nil
				local steps = 0
				local ending = CaseFilm.play(Films.of("prismatica") or { from = 42, to = 55 }, {
					wait = function(seconds)
						steps += 1
						assert(steps < 1000, "it never ends")
						screen.pass(seconds)
						local video = find(screen.gui, "Video")
						video.TimePosition += if video.Playing then seconds else 0
					end,
					skipped = function()
						return steps >= 20
					end,
					onStart = function() end,
					onName = function() end,
				})
				T.eq(ending, "skipped")
				T.truthy(steps <= 21, steps .. " steps")
				isAway(T, { CaseFilm = CaseFilm, video = find(screen.gui, "Video") })
			end
		end)

		T.it("is away after a rest, and plays again without loading again", function()
			local screen = client(ID)
			local _, seen = play(screen, "sirencall", {})
			seen.CaseFilm.rest()
			isAway(T, seen)
			T.eq(seen.curtain.Visible, true)
			local ending, again = play(screen, "eclipse", {})
			T.eq(ending, "ended")
			T.eq(again.bad, nil)
			T.eq(again.video, seen.video)
		end)

		T.it("leaves nothing behind when it is unloaded", function()
			local screen = client(ID)
			local _, seen = play(screen, "sirencall", {})
			seen.CaseFilm.unload()
			T.eq(#screen.gui:GetChildren(), 0)
			T.eq(seen.CaseFilm.isOn(), false)
			T.eq(seen.CaseFilm.load(), true, "loads anew")
		end)

		T.it("is in use as long as anything stands on its front layer", function()
			local screen = client(ID)
			local CaseFilm = screen.env.require("client/ui/CaseFilm")
			CaseFilm.load()
			T.eq(CaseFilm.isOn(), false)
			-- The view waits for Roblox's window there, or shows the prize without a film.
			local cover = roblox.Instance.new("TextButton")
			cover.Parent = CaseFilm.front()
			T.eq(CaseFilm.isOn(), true)
			CaseFilm.rest()
			T.eq(CaseFilm.isOn(), true, "still there")
			cover:Destroy()
			T.eq(CaseFilm.isOn(), false)
		end)

		T.it("lets the newer film win when two are opened at once", function()
			local screen = client(ID)
			local CaseFilm = screen.env.require("client/ui/CaseFilm")
			CaseFilm.load()
			local video = find(screen.gui, "Video")
			video.IsLoaded = true
			local endings, threads, words = {}, {}, {}
			local function start(itemId)
				local film = Films.of(itemId) or { from = 0, to = 13 }
				table.insert(
					threads,
					coroutine.create(function()
						endings[itemId] = CaseFilm.play(film, {
							wait = coroutine.yield,
							skipped = function()
								return false
							end,
							onStart = function() end,
							onName = function()
								words[itemId] = (words[itemId] or 0) + 1
							end,
						})
					end)
				)
			end
			start("forgefire")
			for tick = 1, 600 do
				if tick == 40 then
					start("eclipse")
				end
				for _, thread in threads do
					if coroutine.status(thread) == "suspended" then
						local ok, err = coroutine.resume(thread)
						assert(ok, err)
					end
				end
				screen.pass(0.05)
				video.TimePosition += if video.Playing then 0.05 else 0
			end
			T.eq(endings.forgefire, "skipped")
			T.eq(endings.eclipse, "ended")
			T.eq(words.forgefire, nil, "words of the older one")
			T.eq(words.eclipse, 1, "words of the newer one")
			T.eq(CaseFilm.isOn(), true, "the last picture of the newer one stays")
			T.truthy(video.TimePosition > 160, "at " .. video.TimePosition)
		end)
	end)

	-- The opening around the film (ui/CaseView). `film` gets what the view gives the player, and says how it ended.
	local function open(screen, itemId, film, isCovered)
		local env = screen.env
		local gui = env.require("client/ui/CaseView") and roblox.Instance.new("ScreenGui")
		gui.AbsoluteSize = Offline.screen
		gui.Parent = screen.gui
		local result, steps = { gui = gui, done = 0, drew = {} }, 0
		local caseOf = nil
		for _, case in cases.cases do
			caseOf = if case.legend == itemId or case.mythic == itemId then case else caseOf
		end
		env.require("client/ui/CaseView").open(gui, {
			case = caseOf,
			item = Cases.item(itemId),
			onStage = function()
				return true
			end,
			onDone = function()
				result.done += 1
			end,
			film = film,
			isCovered = isCovered,
		}, function(seconds)
			steps += 1
			assert(steps < 1000, "it never ends")
			screen.pass(seconds)
			for _, name in { "Case", "Rays", "Prize" } do
				result.drew[name] = result.drew[name] or find(gui, name) ~= nil
			end
		end)
		result.cover = gui:FindFirstChild("Opening")
		for _, name in { "Case", "Rays", "Prize" } do
			result.drew[name] = result.drew[name] or find(gui, name) ~= nil
		end
		return result
	end

	local function texts(root)
		local list = {}
		for _, inst in root:GetDescendants() do
			if (inst:IsA("TextLabel") or inst:IsA("TextButton")) and inst.Text ~= "" and inst.Visible then
				table.insert(list, inst.Text)
			end
		end
		return list
	end

	local function hasWords(T_, result)
		local words = texts(result.cover)
		T_.contains(words, "Jade Serpent")
		T_.contains(words, "Mythic")
		T_.contains(words, "Saxophone, played by the Jade Hermit")
		T_.contains(words, "+15% Reputation")
		T_.contains(words, "It is on your stage")
	end

	T.describe("A case opened with a film", function()
		local function ended(show)
			show.onStart()
			show.onName()
			return "ended"
		end

		T.it("draws nothing itself but the words", function()
			local result = open(client(ID), "jadeserpent", ended)
			hasWords(T, result)
			T.eq(result.drew.Case, false, "the drawn case")
			T.eq(result.drew.Rays, false, "the drawn light")
			T.eq(result.drew.Prize, false, "the drawn prize")
			T.eq(result.cover.BackgroundTransparency, 1, "the film can be seen")
			T.eq(result.done, 0)
		end)

		T.it("says the words once", function()
			local result = open(client(ID), "jadeserpent", ended)
			local n = 0
			for _, text in texts(result.cover) do
				n += if text == "Jade Serpent" then 1 else 0
			end
			T.eq(n, 1)
		end)

		T.it("names the case until the film runs", function()
			local before, after
			local screen = client(ID)
			local result = open(screen, "jadeserpent", function(show)
				local cover = find(screen.gui, "Opening")
				before = texts(cover)
				show.onStart()
				after = texts(cover)
				show.onName()
				return "ended"
			end)
			T.contains(before, "Sax Case")
			T.notContains(after, "Sax Case")
			T.notContains(texts(result.cover), "Sax Case")
		end)

		T.it("begins when Roblox's own window is gone, and names the case until then", function()
			for _, film in { ended, false } do
				local screen = client(ID)
				local start, began, named = screen.now(), nil, nil
				open(screen, "jadeserpent", film and function(show)
					began = screen.now()
					return film(show)
				end or nil, function()
					local gui = find(screen.gui, "Opening")
					named = named or table.find(texts(gui), "Sax Case") ~= nil
					T.eq(find(gui, "Case"), nil, "nothing is drawn yet")
					return screen.now() < start + 2
				end)
				T.eq(named, true)
				if film then
					T.near(began - start, 2, 0.15)
				end
			end
		end)

		T.it("does not wait for that window for ever", function()
			local screen = client(ID)
			local start, began = screen.now(), nil
			open(screen, "jadeserpent", function(show)
				began = screen.now()
				return ended(show)
			end, function()
				return true
			end)
			T.near(began - start, config.window, 0.15)
		end)

		T.it("is over when the key is pressed", function()
			local result = open(client(ID), "jadeserpent", ended)
			Offline.tap(find(result.cover, "Great"))
			T.eq(result.done, 1)
			T.eq(result.gui:FindFirstChild("Opening"), nil)
		end)

		T.it("can be put away while the film still runs under the words", function()
			local screen = client(ID)
			local asked
			local result = open(screen, "jadeserpent", function(show)
				show.onStart()
				show.onName()
				T.eq(show.skipped(), false)
				Offline.tap(find(screen.gui, "Great"))
				asked = show.skipped()
				return "skipped"
			end)
			T.eq(asked, true, "the film is told")
			T.eq(result.done, 1)
			T.eq(result.cover, nil, "nothing is drawn after that")
		end)

		T.it("is skipped with its key, and by no other tap", function()
			local screen = client(ID)
			local taps = {}
			open(screen, "jadeserpent", function(show)
				show.onStart()
				pcall(Offline.tap, find(screen.gui, "Opening"))
				taps.beside = show.skipped()
				Offline.tap(find(screen.gui, "Skip"))
				taps.key = show.skipped()
				return "skipped"
			end)
			T.eq(taps.beside, false)
			T.eq(taps.key, true)
		end)

		T.it("shows the prize at once when it was skipped", function()
			local result = open(client(ID), "jadeserpent", function(show)
				show.onStart()
				return "skipped"
			end)
			hasWords(T, result)
			T.eq(result.drew.Prize, true)
			T.eq(result.drew.Case, false, "no shaking after that")
			T.truthy(result.cover.BackgroundTransparency < 0.5, "it stands on something dark")
			T.eq(find(result.cover, "Skip"), nil)
		end)

		T.it("is drawn as before when the film does not play", function()
			local result = open(client(ID), "jadeserpent", function()
				return "failed"
			end)
			hasWords(T, result)
			T.eq(result.drew.Case, true)
			T.eq(result.drew.Prize, true)
			T.truthy(result.cover.BackgroundTransparency < 0.5)
			T.eq(find(result.cover, "Skip"), nil)
		end)

		T.it("is drawn as before without a film", function()
			local result = open(client(0), "jadeserpent", nil)
			hasWords(T, result)
			T.eq(result.drew.Case, true)
			T.eq(result.drew.Prize, true)
		end)

		T.it("keeps the words off each other and on the screen, on a phone and a large screen", function()
			local before = Offline.screen
			for _, size in { { 844, 390, 1 }, { 667, 375, 0.96 }, { 1280, 720, 1.2 }, { 390, 844, 1 } } do
				Offline.screen = roblox.Vector2.new(size[1], size[2])
				for _, item in cases.items do
					local screen = client(ID)
					screen.env.require("client/ui/Theme").setScale(size[3])
					local result = open(screen, item.id, ended)
					local Gain, Theme =
						screen.env.require("client/ui/Gain"), screen.env.require("client/ui/Theme")
					local at = {}
					for _, one in find(result.cover, "Words"):GetChildren() do
						if one.Name ~= "Foot" then
							local x, y, w, h = Offline.place(one)
							local needs = 0
							if one.Name == "Gain" then
								needs = Gain.width(Cases.gain(item.id), "normal") * size[3]
							elseif one:IsA("TextLabel") then
								needs = #one.Text * one.TextSize * 0.4
								T.eq(
									one.TextSize,
									Theme.textSize(if one.Text == item.name then "big" else "body")
								)
							end
							T.truthy(
								w >= needs - 1.5,
								one.Name .. " is cut off, " .. item.id .. ", " .. size[1]
							)
							table.insert(at, { name = one.Name, x = x, y = y, w = w, h = h })
						end
					end
					T.truthy(#at >= 5, "what it is, who plays it, what it brings, and the key")
					for i, a in at do
						local where = item.id .. " " .. a.name .. " " .. size[1] .. "x" .. size[2]
						T.truthy(
							a.x >= 0 and a.x + a.w <= size[1] + 1,
							where .. " leaves the screen sideways"
						)
						T.truthy(a.y >= 0 and a.y + a.h <= size[2] + 1, where .. " leaves the screen")
						for j = i + 1, #at do
							local b = at[j]
							local apart = a.x + a.w <= b.x + 3
								or b.x + b.w <= a.x + 3
								or a.y + a.h <= b.y + 3
								or b.y + b.h <= a.y + 3
							T.truthy(apart, where .. " covers " .. b.name)
						end
					end
				end
			end
			Offline.screen = before
		end)
	end)

	-- From what the server says to the screen (CaseController).
	local function controller(id)
		local opened, plays, covered = {}, {}, {} -- covered: whether Roblox's window was open when it began
		local film = {
			loads = 0,
			load = nil,
			front = nil,
		}
		local panels = roblox.Instance.new("ScreenGui")
		panels.Name = "Panels"
		panels.AbsoluteSize = Offline.screen
		local front = roblox.Instance.new("ScreenGui")
		front.Name = "Front"
		front.AbsoluteSize = Offline.screen
		local state = { cases = { owned = {}, stage = {}, allowed = "yes" } }
		local fakes = {
			HudController = setmetatable({
				gui = function()
					return panels
				end,
			}, {
				__index = function()
					return function() end
				end,
			}),
			StateController = {
				get = function()
					return state
				end,
				onChanged = function() end,
			},
			CaseAura = { start = function() end },
			CaseHall = { start = function() end },
			OwnPlot = { watch = function() end },
			CaseView = {
				open = function(gui, opening)
					table.insert(opened, { gui = gui, opening = opening })
					table.insert(covered, opening.isCovered())
				end,
				case = function() end,
				item = function() end,
				icon = function() end,
			},
			CaseFilm = {
				load = function()
					film.loads += 1
					return true
				end,
				front = function()
					return front
				end,
				play = function(which)
					table.insert(plays, which)
					return "ended"
				end,
				isOn = function()
					return false
				end,
				rest = function()
					film.rested = true
				end,
				unload = function()
					film.unloaded = true
				end,
			},
		}
		local screen = client(id, fakes)
		panels.Parent, front.Parent = screen.gui, screen.gui
		local CaseController = screen.env.require("client/controllers/CaseController")
		CaseController.start()
		return {
			screen = screen,
			CaseController = CaseController,
			state = state,
			covered = covered,
			opened = opened,
			plays = plays,
			film = film,
			panels = panels,
			front = front,
			tell = function(...)
				screen.listening.ActionResult(...)
			end,
		}
	end

	T.describe("What comes out of a case", function()
		T.it("is shown with its own film, over everything", function()
			for _, item in cases.items do
				local c = controller(ID)
				c.tell("case", true, nil, item.id)
				T.eq(#c.opened, 1, item.id)
				T.eq(c.opened[1].gui, c.front, item.id)
				T.eq(c.opened[1].opening.item.id, item.id)
				c.opened[1].opening.film({})
				T.eq(#c.plays, 1)
				T.eq(c.plays[1].from, Films.of(item.id).from, item.id)
			end
		end)

		T.it("waits while Roblox's purchase window is open, and only then", function()
			local c = controller(ID)
			local function opening()
				c.tell("case", true, nil, "forgefire")
				return c.opened[#c.opened].opening
			end
			opening()
			T.eq(c.covered[1], false, "a free try of an admin has no window")
			local page = c.CaseController.casesPage(function(key)
				return { id = 5, key = key }
			end, function()
				return { robux = 199, enabled = true, onClick = function() end }
			end, function() end)
			local press = page.cards[1].price.onClick
			press()
			opening()
			T.eq(c.covered[2], true)
			press()
			c.screen.closeWindow(8)
			opening()
			T.eq(c.covered[3], true, "somebody else's window")
			press()
			c.screen.closeWindow(7)
			opening()
			T.eq(c.covered[4], false)
		end)

		T.it("puts the film away with the words", function()
			local c = controller(ID)
			c.tell("case", true, nil, "forgefire")
			T.falsy(c.film.rested)
			c.opened[1].opening.onDone()
			T.eq(c.film.rested, true)
		end)

		T.it("is drawn where it always was while the video has no number", function()
			local c = controller(0)
			c.tell("case", true, nil, "forgefire")
			T.eq(c.opened[1].gui, c.panels)
			T.eq(c.opened[1].opening.film, nil)
			c.opened[1].opening.onDone()
		end)

		T.it("is drawn for a player who wants less motion", function()
			local c = controller(ID)
			c.screen.setCalm(true)
			c.tell("case", true, nil, "forgefire")
			T.eq(c.opened[1].gui, c.panels)
			T.eq(c.opened[1].opening.film, nil)
		end)

		T.it("has its video asked for when the player looks at the cases, not before", function()
			local c = controller(ID)
			T.eq(c.film.loads, 0)
			c.CaseController.open("cases", nil)
			T.truthy(c.film.loads > 0)
		end)

		T.it("has no video while the player only looks at the own stage", function()
			local c = controller(ID)
			c.state.cases.owned.forgefire = true
			c.CaseController.open("stage", nil)
			T.eq(c.film.loads, 0)
			c.CaseController.open("cases", nil)
			T.truthy(c.film.loads > 0)
		end)

		T.it("does not wait for a window that is long gone", function()
			local c = controller(ID)
			local page = c.CaseController.casesPage(function(key)
				return { id = 5, key = key }
			end, function()
				return { robux = 199, enabled = true, onClick = function() end }
			end, function() end)
			page.cards[1].price.onClick()
			c.tell("case", true, nil, "forgefire") -- this client never hears that the window closed
			T.eq(c.opened[1].opening.isCovered(), false, "after the opening")
			c.tell("case", true, nil, "stormsplit")
			T.eq(c.covered[2], false, "at the next one")
		end)

		T.it("gives the memory back when nobody looks at the cases any more", function()
			local c = controller(ID)
			c.CaseController.open("cases", nil)
			local watch = c.screen.spawned[#c.screen.spawned]
			T.truthy(watch, "somebody watches")
			local waits = 0
			c.screen.env.task.wait = function(seconds)
				waits += 1
				assert(waits < 20, "it never lets go")
				T.eq(seconds, config.keep)
				if waits == 3 then
					T.falsy(c.film.unloaded, "the window is still open")
					c.panels:FindFirstChild("Encore"):Destroy()
				end
			end
			watch[1](table.unpack(watch, 2))
			T.eq(c.film.unloaded, true)
			T.eq(waits, 3)
		end)
	end)
end
