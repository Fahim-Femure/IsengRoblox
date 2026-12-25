--!strict
-- The Encore cases (D56): instrument cases for Robux with a legendary or a mythic instrument in them, and whoever plays
-- it as a statue. Design: Figma, page "Gacha Box (Robux)". The models: art/blender/encore.
--
-- A case is a paid random item. Roblox's rules for those (create.roblox.com/docs, production/monetization/
-- paid-random-items, read 2026-12-25), and where they are kept:
--   - the chance of everything a case can hold stands on its card as a percentage, before it is bought (ui/CaseView);
--   - nobody gets something twice, and the chances shown are the ones left for this player (cases/Cases.odds);
--   - players for whom PolicyService says ArePaidRandomItemsRestricted cannot buy one (CaseService);
--   - what comes out cannot be traded.
-- Every instrument out of a case raises the reputation its owner earns, by its rating (D59, wished by the owner of the
-- game; before that they were only for show, D56). It brings no Cash, no Brand Equity and no bands (D13, D51), and there
-- is no other way to get it.
export type Rating = {
	id: string,
	name: string,
	chance: number, -- percent; together 100
	reputation: number, -- share that every good session brings on top, for each instrument of this rating
	color: string,
	ink: string,
}
export type Item = {
	id: string, -- also the name of its model in shared/cases/art
	name: string,
	rating: string,
	tool: string, -- what it is
	player: string, -- who plays it
	about: string,
	color: string, -- of its aura
}
export type Case = {
	id: string,
	key: string, -- of its product in config/robux
	name: string,
	art: string, -- shared/cases/art/case_<art>
	legend: string,
	mythic: string,
	face: string, -- behind its picture
}

local ratings: { Rating } = {
	{ id = "legend", name = "Legend", chance = 80, reputation = 0.05, color = "#E07A1F", ink = "#2B2A2E" },
	{ id = "mythic", name = "Mythic", chance = 20, reputation = 0.15, color = "#A3195B", ink = "#FAF6EF" },
}

local items: { Item } = {
	{
		id = "forgefire",
		name = "Forgefire",
		rating = "legend",
		tool = "Guitar",
		player = "The Blacksmith",
		about = "A wall of forge fire. Embers fly up from it.",
		color = "#FF7A2E",
	},
	{
		id = "stormsplit",
		name = "Stormsplit",
		rating = "mythic",
		tool = "Guitar",
		player = "The Storm Caller",
		about = "Lightning strikes from above. The body is split in two.",
		color = "#6FD0FF",
	},
	{
		id = "frostkeys",
		name = "Frostkeys",
		rating = "legend",
		tool = "Keyboard",
		player = "The Polar Explorer",
		about = "A crown of ice. Snow falls slowly.",
		color = "#A9E9FF",
	},
	{
		id = "prismatica",
		name = "Prismatica",
		rating = "mythic",
		tool = "Keytar",
		player = "The Seven Colour Star",
		about = "A fan of light in seven colours. Splinters turn around it.",
		color = "#FF6FB5",
	},
	{
		id = "stonequake",
		name = "Stonequake",
		rating = "legend",
		tool = "Drums",
		player = "The Horned Warrior",
		about = "The ground breaks open and glows. Boulders float around it.",
		color = "#B4E84A",
	},
	{
		id = "ringfall",
		name = "Ringfall",
		rating = "mythic",
		tool = "Drums",
		player = "The Astronaut",
		about = "Planets circle the drums. Comets leave a tail.",
		color = "#A07CFF",
	},
	{
		id = "goldenhour",
		name = "Golden Hour",
		rating = "legend",
		tool = "Saxophone",
		player = "The Jazz Player",
		about = "An evening sun behind it. A ribbon of melody winds upwards.",
		color = "#FFC94D",
	},
	{
		id = "jadeserpent",
		name = "Jade Serpent",
		rating = "mythic",
		tool = "Saxophone",
		player = "The Jade Hermit",
		about = "The spirit of a serpent coils up from the ground.",
		color = "#2FE6A0",
	},
	{
		id = "thornrose",
		name = "Thornrose",
		rating = "legend",
		tool = "Violin",
		player = "The Rose Queen",
		about = "A whirl of rose petals over a ring of thorns.",
		color = "#FF5C8A",
	},
	{
		id = "halcyon",
		name = "Halcyon",
		rating = "mythic",
		tool = "Violin",
		player = "The Sky Goddess",
		about = "A halo behind it. Feathers fall from its wings.",
		color = "#FFE9B8",
	},
	{
		id = "sirencall",
		name = "Siren Call",
		rating = "legend",
		tool = "Microphone",
		player = "The Sea Princess",
		about = "Waves of sound go round it. Bubbles rise.",
		color = "#2FD8D0",
	},
	{
		id = "eclipse",
		name = "Eclipse",
		rating = "mythic",
		tool = "Microphone",
		player = "The Lord of the Eclipse",
		about = "A black sun with a red corona. It pulls splinters in.",
		color = "#FF3B4E",
	},
}

local cases: { Case } = {
	{
		id = "guitar",
		key = "case_guitar",
		name = "Guitar Case",
		art = "guitar",
		legend = "forgefire",
		mythic = "stormsplit",
		face = "#5A3A26",
	},
	{
		id = "keyboard",
		key = "case_keyboard",
		name = "Keyboard Case",
		art = "keyboard",
		legend = "frostkeys",
		mythic = "prismatica",
		face = "#1F5A56",
	},
	{
		id = "drums",
		key = "case_drums",
		name = "Covered Drums",
		art = "drum",
		legend = "stonequake",
		mythic = "ringfall",
		face = "#6E2A22",
	},
	{
		id = "sax",
		key = "case_sax",
		name = "Sax Case",
		art = "sax",
		legend = "goldenhour",
		mythic = "jadeserpent",
		face = "#6B4E17",
	},
	{
		id = "violin",
		key = "case_violin",
		name = "Violin Case",
		art = "violin",
		legend = "thornrose",
		mythic = "halcyon",
		face = "#57262A",
	},
	{
		id = "mic",
		key = "case_mic",
		name = "Mic Flight Case",
		art = "mic",
		legend = "sirencall",
		mythic = "eclipse",
		face = "#3A3A44",
	},
}

return {
	ratings = ratings,
	items = items,
	cases = cases,
	-- The places on the Encore Stage (config/plot `stage`, lib/EncoreStage): a mythic one stands in the middle and
	-- higher, a legendary one on either side. x, z: from the middle of the stage as seen from the street.
	slots = {
		{ id = "left", rating = "legend", x = -6.35, z = -0.55 },
		{ id = "middle", rating = "mythic", x = 0, z = -1 },
		{ id = "right", rating = "legend", x = 6.35, z = -0.55 },
	},
}
