-- The results of playtests in Roblox Studio (PLAYTEST_M2.md), side by side.
--
--   lune run tools/report              everything Studio has logged on this computer today
--   lune run tools/report 3            the last 3 days
--   lune run tools/report results.txt  copied from the Output window instead
--
-- Studio writes what it prints to log files; this looks for the lines TelemetryService adds when a player
-- leaves and every few minutes before.
local DateTime = require("@lune/datetime")
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Playtests = require("./lib/Playtests")

local SHORTEST = 60 -- seconds; anything shorter was not a playtest

local function decode(text: string): any
	return serde.decode("json", text)
end

local argument = process.args[1]
local sessions, broken = {}, 0
if argument and not tonumber(argument) then
	sessions, broken = Playtests.read(fs.readFile(argument), decode)
else
	local days = tonumber(argument) or 1
	local folder = (process.env.LOCALAPPDATA or "") .. "/Roblox/logs"
	if not fs.isDir(folder) then
		error("No Roblox logs in " .. folder .. ". Copy the Output window into a file and give its name.")
	end
	local since = DateTime.now().unixTimestamp - days * 86400
	for _, name in fs.readDir(folder) do
		local path = folder .. "/" .. name
		if string.find(name, "_Studio_", 1, true) then
			local changed = fs.metadata(path).modifiedAt
			if changed and changed.unixTimestamp >= since then
				local found, unread = Playtests.read(fs.readFile(path), decode)
				broken += unread
				for _, s in found do
					if (s.at or 0) >= since then
						table.insert(sessions, s)
					end
				end
			end
		end
	end
end

local long = {}
for _, s in sessions do
	if s.seconds >= SHORTEST then
		table.insert(long, s)
	end
end
table.sort(long, function(a, b)
	return (a.at or 0) < (b.at or 0)
end)
print(Playtests.describe(long))
if #long < #sessions then
	print(string.format("\n%d sessions shorter than a minute left out.", #sessions - #long))
end
if broken > 0 then
	print(string.format("\n%d sessions could not be read: their lines in the log are not complete.", broken))
end
