--!strict
-- What a player can be proud of (GDD 9, audit E2): a list in the Quests window. They bring nothing but the name, so nothing
-- in the game depends on them, and none of them can be had for Robux.
--
-- `badge`: the number of the Roblox badge that goes with it. 0 = not made yet: then Roblox is never asked, and the
-- list in the game works all the same. PANDUAN_LENCANA.md says how to make them. The numbers are public, they are no secret.
export type Achievement = {
	id: string,
	name: string,
	about: string,
	count: string, -- what counts (collection/Achievements)
	goal: number,
	icon: string,
	badge: number,
	quiet: boolean?, -- no message for it: the opening says it already
}

local list: { Achievement } = {
	{
		id = "first_session",
		name = "Opening Night",
		about = "Finish your first session",
		count = "sessions",
		goal = 1,
		icon = "session",
		badge = 0,
		quiet = true,
	},
	{
		id = "sessions_100",
		name = "House Band",
		about = "Finish 100 sessions",
		count = "sessions",
		goal = 100,
		icon = "session",
		badge = 0,
	},
	{
		id = "sessions_1000",
		name = "Never Quiet",
		about = "Finish 1,000 sessions",
		count = "sessions",
		goal = 1000,
		icon = "session",
		badge = 0,
	},
	{
		id = "regulars",
		name = "Familiar Faces",
		about = "Have 5 regulars in one city",
		count = "regulars",
		goal = 5,
		icon = "clients",
		badge = 0,
	},
	{
		id = "superfan",
		name = "Number One Fan",
		about = "Play 20 great sessions with one client",
		count = "best",
		goal = 20,
		icon = "great",
		badge = 0,
	},
	{
		id = "pro_studio",
		name = "Going Pro",
		about = "Build a Pro Studio",
		count = "stage",
		goal = 5,
		icon = "build",
		badge = 0,
	},
	{
		id = "special_band",
		name = "Backstage",
		about = "Have a special band visit you",
		count = "bands",
		goal = 1,
		icon = "band",
		badge = 0,
	},
	{
		id = "special_bands",
		name = "Guest List",
		about = "Meet 5 different special bands",
		count = "bands",
		goal = 5,
		icon = "band",
		badge = 0,
	},
	{
		id = "collector",
		name = "Collector",
		about = "Own 3 pieces of band gear",
		count = "gear",
		goal = 3,
		icon = "gear",
		badge = 0,
	},
	{
		id = "on_the_road",
		name = "On the Road",
		about = "Move to another city",
		count = "moves",
		goal = 1,
		icon = "tour",
		badge = 0,
	},
	{
		id = "world_tour",
		name = "World Tour",
		about = "Play in all 4 cities",
		count = "moves",
		goal = 3,
		icon = "city",
		badge = 0,
	},
}

return list
