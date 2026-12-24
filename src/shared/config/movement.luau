--!strict
-- How the player gets around (D53). Speeds in studs per second.
return {
	walk = 16, -- Roblox's own
	sprint = 27,
	ease = 7, -- how quickly one turns into the other, per second
	fieldOfView = 70,
	sprintView = 77, -- a little wider while running
	touchSeconds = 0.7, -- on a phone: the stick this long at its edge starts a run
	hintSeconds = 5, -- walked this long without running: tell about Shift, once
}
