--!strict
-- Daily and weekly quests (GDD 9, M2 K9). Starting values: tune with tools/pace and playtest data.
--
-- kind: what counts. "sessions": finished sessions; "earn": Cash paid by clients; "great": sessions of the
-- best tier; "client": sessions with one kind of client the player can serve.
export type Template = {
	id: string,
	kind: "sessions" | "earn" | "great" | "client",
	goal: number,
	cash: number, -- reward, before `scale`
	reputation: number,
}

local quests = {
	-- They begin with this studio stage. Since D69 with the first one: the way to the second studio and its gear is the
	-- longest without anything new, and three small goals shorten it. The key waits until the opening is over.
	unlockStage = 1,
	dailyCount = 3,
	weeklyCount = 1,
	-- Rewards, and the goal of "earn", grow with the player's highest studio stage, on top of economy/Scale.
	scale = { 1, 2, 4, 8, 14 },

	daily = {
		{ id = "d_sessions", kind = "sessions", goal = 12, cash = 200, reputation = 3 },
		{ id = "d_earn", kind = "earn", goal = 600, cash = 200, reputation = 3 },
		{ id = "d_great", kind = "great", goal = 8, cash = 200, reputation = 3 },
		{ id = "d_client", kind = "client", goal = 6, cash = 200, reputation = 3 },
	} :: { Template },
	weekly = {
		{ id = "w_sessions", kind = "sessions", goal = 250, cash = 2500, reputation = 15 },
		{ id = "w_earn", kind = "earn", goal = 12000, cash = 2500, reputation = 15 },
		{ id = "w_great", kind = "great", goal = 200, cash = 2500, reputation = 15 },
	} :: { Template },
}

return quests
