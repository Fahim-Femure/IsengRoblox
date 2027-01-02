--!strict
-- The songs of the clients: in which file on Roblox each one is, and where in it (seconds). Written by
-- art/music/sheet.py: change it there. A client without a song here plays in silence.
export type Song = { id: number, at: number, length: number }

local songs: { [string]: Song } = {}

return songs
