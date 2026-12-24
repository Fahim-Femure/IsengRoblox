-- How the game writes (owner, 2026-12-25): no dots or dashes in the middle of a sentence.
local fs = require("@lune/fs")

local BANNED = { "\u{B7}", "\u{2022}", "\u{2014}", "\u{2013}" } -- middle dot, bullet, long dashes

local function eachFile(path, call)
	for _, name in fs.readDir(path) do
		local at = path .. "/" .. name
		if fs.isDir(at) then
			eachFile(at, call)
		elseif string.match(name, "%.luau$") then
			call(at, fs.readFile(at))
		end
	end
end

return function(T)
	T.describe("Texts", function()
		T.it("have no dots or dashes in the middle", function()
			eachFile("src", function(path, source)
				for _, mark in BANNED do
					T.falsy(string.find(source, mark, 1, true), path .. " has " .. mark)
				end
			end)
		end)
	end)
end
