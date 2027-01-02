-- The music of a session (PLAN_MUSIK.md): which song, which studio, how it sounds from where the player is (sound/Songs),
-- and that it comes, follows and goes (world/Music). How it sounds can only be heard.
local roblox = require("@lune/roblox")

local Actions = require("../src/shared/game/Actions")
local Offline = require("./lib/Offline")
local Schema = require("../src/shared/save/Schema")
local Songs = require("../src/shared/sound/Songs")
local archetypes = require("../src/shared/config/archetypes")
local bands = require("../src/shared/config/bands")
local config = require("../src/shared/config/music")
local sounds = require("../src/shared/config/sounds")
local songs = require("../src/shared/config/songs")

local CFrame, Instance, Vector3 = roblox.CFrame, roblox.Instance, roblox.Vector3

local SHEET = {
	punk_trio = { id = 11, at = 0, length = 20 },
	metal_four = { id = 11, at = 21, length = 20 },
	tidebell = { id = 12, at = 5, length = 20 },
}

-- A client with two studios side by side, 40 wide each, and somebody in them who plays.
local function client()
	local c = { clock = 0, time = 1000, mode = "all" }
	local workspace = Instance.new("Folder")
	local plots, npcs = Instance.new("Folder"), Instance.new("Folder")
	plots.Name, npcs.Name = "Plots", "Npcs"
	plots.Parent, npcs.Parent = workspace, workspace
	local plot, studios = Instance.new("Folder"), Instance.new("Folder")
	studios.Name = "Studios"
	studios.Parent, plot.Parent = plot, plots
	local function studio(name, x)
		local folder, floor = Instance.new("Folder"), Instance.new("Part")
		folder.Name, floor.Name = name, "StudioFloor"
		floor.Size = Vector3.new(40, 1, 40)
		floor.CFrame = CFrame.new(x, 0, 0)
		floor.Parent, folder.Parent = folder, studios
	end
	studio("a", 0)
	studio("b", 60)
	function c.plays(x, song, share)
		local figure, head = Instance.new("Model"), Instance.new("Part")
		head.Parent = figure
		figure:PivotTo(CFrame.new(x, 3, 0))
		figure:SetAttribute("Song", song)
		figure:SetAttribute("SongAt", c.time)
		figure:SetAttribute("SongShare", share or 1)
		figure:SetAttribute("Playing", true)
		figure.Parent = npcs
		return figure
	end
	local env = Offline.new({
		songs = SHEET,
		Mixer = {
			route = function() end,
			isOn = function()
				return c.mode == "all"
			end,
		},
	})
	local body = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = body
	local camera = Instance.new("Part") -- only its place is asked for
	env.services.Workspace = setmetatable({ CurrentCamera = camera }, {
		__index = function(_, key)
			if key == "FindFirstChild" then
				return function(_, name)
					return workspace:FindFirstChild(name)
				end
			end
			return nil
		end,
	})
	local beat
	env.services.RunService = {
		Heartbeat = {
			Connect = function(_, callback)
				beat = callback
			end,
		},
	}
	env.services.Players = {
		LocalPlayer = {
			Character = body,
			WaitForChild = function()
				return workspace
			end,
		},
	}
	env.clock = function()
		return c.clock
	end
	c.modes = env.require("client/world/Modes")
	local Music = env.require("client/world/Music")
	c.decks = {}
	function Music.newDeck()
		local sound = { IsLoaded = true, IsPlaying = false, TimePosition = 0, Volume = 0, SoundId = "" }
		function sound.Play(self)
			self.IsPlaying = true
		end
		function sound.Stop(self)
			self.IsPlaying = false
		end
		local deck = { sound = sound, equalizer = {}, distortion = {}, since = 0, share = 0 }
		table.insert(c.decks, deck)
		return deck
	end
	function Music.now()
		return c.time
	end
	Music.start()
	function c.at(x, eye)
		root.CFrame = CFrame.new(x, 3, 0)
		camera.CFrame = CFrame.new(eye or x, if eye then 5 else 90, 0)
	end
	function c.pass(seconds)
		for _ = 1, math.floor(seconds * 20 + 0.5) do
			c.clock += 0.05
			c.time += 0.05
			for _, deck in c.decks do
				if deck.sound.IsPlaying then
					deck.sound.TimePosition += 0.05
				end
			end
			beat(0.05)
		end
	end
	-- The decks that can be heard.
	function c.heard()
		local list = {}
		for _, deck in c.decks do
			if deck.sound.IsPlaying and deck.sound.Volume > 0.001 then
				table.insert(list, deck)
			end
		end
		return list
	end
	c.at(0)
	return c
end

return function(T)
	T.describe("Songs", function()
		T.it("a band without a song of its own plays that of its kind", function()
			T.eq(Songs.of("punk_trio", SHEET), SHEET.punk_trio)
			T.eq(Songs.of("tidebell", SHEET), SHEET.tidebell)
			T.eq(Songs.of("copper_howl", SHEET), SHEET.metal_four)
			T.eq(Songs.of("solo_acoustic", SHEET), nil)
			T.eq(Songs.of(nil, SHEET), nil)
			T.eq(Songs.of(5, SHEET), nil)
			local early = { copper_howl = { id = 0, at = 1, length = 20 }, metal_four = SHEET.metal_four }
			T.eq(Songs.of("copper_howl", early), SHEET.metal_four, "its file is not on Roblox yet")
			T.eq(Songs.of("punk_trio", { punk_trio = { id = 0, at = 1, length = 20 } }), nil)
		end)

		T.it("every song that was uploaded belongs to somebody and is long enough for a session", function()
			local known = {}
			for _, archetype in archetypes do
				known[archetype.id] = archetype.sessionSeconds
			end
			for _, band in bands.list do
				known[band.id] = known[band.base]
			end
			local files = {}
			for name, song in songs do
				T.truthy(known[name], name)
				T.truthy(song.id > 0 and song.at >= 0, name)
				T.truthy(song.length >= known[name], name .. " lasts as long as they play")
				files[song.id] = files[song.id] or {}
				table.insert(files[song.id], song)
			end
			for _, list in files do
				table.sort(list, function(a, b)
					return a.at < b.at
				end)
				for i = 2, #list do
					T.truthy(
						list[i].at - list[i - 1].at - list[i - 1].length >= 0.3,
						"silence between two songs"
					)
				end
			end
			if next(songs) then
				for _, archetype in archetypes do
					T.truthy(songs[archetype.id], archetype.id .. " has a song")
				end
			end
		end)

		T.it("whoever comes later hears the song where it is by then, and nothing after its end", function()
			T.eq(Songs.position(SHEET.metal_four, 0), 21)
			T.eq(Songs.position(SHEET.metal_four, 7.5), 28.5)
			T.eq(Songs.position(SHEET.metal_four, -1), 21, "the clocks are never quite the same")
			T.eq(Songs.position(SHEET.metal_four, 20), nil)
		end)

		T.it("one studio at a time, and it does not flicker between two", function()
			local function stage(key, away, seen)
				return { key = key, away = away, seen = seen == true }
			end
			T.eq(Songs.pick({}), nil)
			T.eq(Songs.pick({ stage("a", 30), stage("b", 10) }).key, "b")
			T.eq(Songs.pick({ stage("a", 12), stage("b", 10) }, "a").key, "a")
			T.eq(Songs.pick({ stage("a", 30), stage("b", 10) }, "a").key, "b")
			T.eq(Songs.pick({ stage("a", 0), stage("b", 0, true) }, "a").key, "b", "what is on the screen")
			T.eq(Songs.pick({ stage("a", config.far + 1) }), nil)
		end)

		T.it("clear and full in the room, and muffled behind the wall", function()
			local inside = Songs.tone(0, 1)
			T.eq(inside.low, 0)
			T.eq(inside.mid, 0)
			T.eq(inside.high, 0)
			T.eq(inside.distortion, 0)
			T.near(inside.volume, config.volume)
			local door, yard = Songs.tone(1, 1), Songs.tone(30, 1)
			T.truthy(door.volume < inside.volume * 0.6)
			T.truthy(door.high < -20)
			T.eq(door.distortion, 0, "the walls break nothing")
			T.truthy(yard.volume < door.volume)
			T.near(Songs.tone(config.far, 1).volume, 0)
		end)

		T.it("the worse the signal, the worse it sounds, and without one there is nothing", function()
			T.eq(Songs.share(40, 50), 0.8)
			T.eq(Songs.share(90, 50), 1)
			local last = Songs.tone(0, 1)
			for _, share in { 0.9, 0.7, 0.5, 0.35 } do
				local tone = Songs.tone(0, share)
				T.truthy(tone.high < last.high and tone.low < last.low, "thinner at " .. share)
				T.truthy(tone.distortion > last.distortion, "more broken at " .. share)
				T.truthy(tone.volume < last.volume and tone.volume > 0)
				last = tone
			end
			T.eq(Songs.tone(0, 0).volume, 0)
		end)

		T.it("stays in what Roblox takes, and quieter than the loudest sound", function()
			for _, away in { 0, 1, 30, 200 } do
				for _, share in { 0, 0.35, 0.6, 1 } do
					local tone = Songs.tone(away, share)
					for _, name in { "low", "mid", "high" } do
						T.truthy(tone[name] >= -80 and tone[name] <= 10, name)
					end
					T.truthy(tone.distortion >= 0 and tone.distortion <= 1)
					T.truthy(tone.volume >= 0 and tone.volume <= sounds.volume)
				end
			end
		end)
	end)

	T.describe("Music", function()
		T.it("comes in softly when somebody plays, and is gone when they are done", function()
			local c = client()
			c.pass(0.5)
			T.eq(#c.heard(), 0)
			local figure = c.plays(0, "punk_trio")
			c.pass(0.3)
			T.eq(#c.heard(), 1)
			local deck = c.heard()[1]
			T.eq(deck.sound.SoundId, "rbxassetid://11")
			T.truthy(deck.sound.Volume < config.volume * 0.9, "not at once")
			c.pass(1)
			T.near(deck.sound.Volume, config.volume, 0.001)
			T.eq(deck.distortion.Enabled, false)
			figure:SetAttribute("Playing", false)
			c.pass(1.2)
			T.eq(#c.heard(), 0)
			T.falsy(deck.sound.IsPlaying)
		end)

		T.it("whoever walks in hears the middle of the song", function()
			local c = client()
			c.at(500)
			c.plays(60, "metal_four")
			c.pass(8)
			T.eq(#c.heard(), 0, "too far away")
			c.at(60)
			c.pass(1)
			local deck = c.heard()[1]
			T.near(deck.sound.TimePosition, 21 + 9, 0.3)
		end)

		T.it("two bands at once: one is heard, and the other when the player goes there", function()
			local c = client()
			c.plays(0, "punk_trio")
			c.plays(60, "metal_four")
			c.pass(2)
			T.eq(#c.heard(), 1)
			T.truthy(c.heard()[1].sound.TimePosition < 20)
			c.at(60)
			c.pass(2)
			T.eq(#c.heard(), 1)
			T.truthy(c.heard()[1].sound.TimePosition > 21)
			c.at(0, 60) -- the close-up of the other one
			c.pass(2)
			T.truthy(c.heard()[1].sound.TimePosition > 21, "the studio on the screen")
		end)

		T.it("outside it is muffled, and a bad cable is heard while they play", function()
			local c = client()
			local figure = c.plays(0, "punk_trio")
			c.pass(2)
			local deck = c.heard()[1]
			T.near(deck.equalizer.HighGain, 0, 0.1)
			figure:SetAttribute("SongShare", 0.4)
			c.pass(2)
			T.truthy(deck.equalizer.HighGain < -15)
			T.eq(deck.distortion.Enabled, true)
			T.truthy(deck.distortion.Level > 0.3)
			figure:SetAttribute("SongShare", 1)
			c.at(-40)
			c.pass(2)
			T.truthy(deck.equalizer.HighGain < -30)
			T.truthy(deck.sound.Volume < config.volume / 2 and deck.sound.Volume > 0)
		end)

		T.it("ends before the next song of the file begins", function()
			local c = client()
			c.plays(0, "punk_trio")
			c.pass(25)
			T.eq(#c.heard(), 0)
			for _, deck in c.decks do
				T.truthy(deck.sound.TimePosition < 20.3)
			end
		end)

		T.it("is silent over the opening of a case, and for whoever turned it off", function()
			local c = client()
			c.plays(0, "punk_trio")
			c.pass(1)
			T.eq(#c.heard(), 1)
			c.modes.scene = true
			c.pass(1.2)
			T.eq(#c.heard(), 0)
			c.modes.scene = false
			c.pass(1)
			T.eq(#c.heard(), 1)
			c.mode = "effects"
			c.pass(1.2)
			T.eq(#c.heard(), 0)
		end)

		T.it("a figure that is taken away does not leave its song behind", function()
			local c = client()
			local figure = c.plays(0, "punk_trio")
			c.pass(1)
			figure.Parent = nil
			c.pass(1.2)
			T.eq(#c.heard(), 0)
		end)
	end)

	T.describe("What the player wants to hear", function()
		T.it("the key goes round: everything, no music, nothing", function()
			T.eq(Songs.nextMode("all"), "effects")
			T.eq(Songs.nextMode("effects"), "none")
			T.eq(Songs.nextMode("none"), "all")
		end)

		T.it("is kept in the save (version 12), and nothing else gets in", function()
			local d = Schema.template()
			T.eq(d.sound, "all")
			T.eq(Actions.setSound(d, "none"), true)
			T.eq(Actions.setSound(d, "none"), false, "nothing new")
			T.eq(Actions.setSound(d, "loud"), false)
			T.eq(Actions.setSound(d, 5), false)
			T.eq(Schema.migrate(d).sound, "none")
			d.version, d.sound = 11, nil
			T.eq(Schema.migrate(d).sound, "all", "an older save")
			d.sound = { "none" }
			T.eq(Schema.migrate(d).sound, "all")
		end)

		T.it("two channels: music goes first, then everything", function()
			local env = Offline.new({})
			local service = Instance.new("Folder")
			env.services.SoundService = service
			local Mixer = env.require("client/world/Mixer")
			local song, step = Instance.new("Sound"), Instance.new("Sound")
			Mixer.route(song, "Music")
			Mixer.route(step, "Effects")
			local function volumes()
				return string.format("%d %d", song.SoundGroup.Volume, step.SoundGroup.Volume)
			end
			T.eq(volumes(), "1 1")
			Mixer.set("effects")
			T.eq(volumes(), "0 1")
			T.eq(Mixer.isOn("Music"), false)
			Mixer.set("none")
			T.eq(volumes(), "0 0")
			Mixer.set("all")
			T.eq(volumes(), "1 1")
		end)
	end)
end
