--!strict
-- The texts of the game say "tap", for a finger. Who has a mouse reads "click".
local Words = {}

function Words.forMouse(text: string): string
	local big = string.gsub(text, "%f[%a]Tap%f[%A]", "Click")
	return (string.gsub(big, "%f[%a]tap%f[%A]", "click"))
end

return Words
