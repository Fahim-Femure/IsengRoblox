--!strict
-- The Encore cases on this screen (D56). They have a place of their own, the Encore Hall in the middle of the town (D57):
-- at a podium there the window of that case opens, with the chance of everything in it, and from there all cases and the
-- player's own stage, which also opens at the stage itself. The server opens Roblox's window and decides what is in a
-- case (CaseService, PurchaseService). What came out is shown with its film (D65), once there is a video.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cases = require(Shared:WaitForChild("cases"):WaitForChild("Cases") :: ModuleScript) :: any
local Films = require(Shared:WaitForChild("cases"):WaitForChild("Films") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("cases") :: ModuleScript) :: any
local films = require(Shared:WaitForChild("config"):WaitForChild("caseFilms") :: ModuleScript) :: any

local client = script.Parent.Parent
local CaseAura = require(client:WaitForChild("world"):WaitForChild("CaseAura") :: ModuleScript) :: any
local CaseFilm = require(client:WaitForChild("ui"):WaitForChild("CaseFilm") :: ModuleScript) :: any
local CaseHall = require(client:WaitForChild("world"):WaitForChild("CaseHall") :: ModuleScript) :: any
local CaseView = require(client:WaitForChild("ui"):WaitForChild("CaseView") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local OwnPlot = require(client:WaitForChild("world"):WaitForChild("OwnPlot") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local Prompts = require(client:WaitForChild("world"):WaitForChild("Prompts") :: ModuleScript) :: any
local RobuxController = require(script.Parent:WaitForChild("RobuxController") :: ModuleScript) :: any
local ShopView = require(client:WaitForChild("ui"):WaitForChild("ShopView") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local ODDS_NOTE =
	"One instrument in every case. Each one you own raises the reputation you earn. You never get the same one twice."
local NOT_FOR_YOU = "Roblox does not allow random items where you live, so these are not for sale to you."
local ASKING = "Asking Roblox whether these may be sold to you. Look again in a moment."
local STAGE_NOTE =
	"Yours bring +%d%% reputation together, on the stage or not. A mythic one stands in the middle, a legendary one on each side."
local ERRORS = {
	CASE_BLOCKED = NOT_FOR_YOU,
	CASE_LATER = "Roblox has not answered yet. Try again in a moment.",
	CASE_EMPTY = "You have everything that was in there.",
}

local WINDOW = "Encore"
local TABS = {
	{ id = "cases", name = "Cases", icon = "cases" },
	{ id = "stage", name = "My stage", icon = "stage" },
}
local STAGE_REACH = 14 -- studs from the middle of the own stage

local CaseController = {}

local tab = "cases"
local looking: string? = nil -- the case the player looks into
local drawnFor = "" -- what the open window was drawn for (signOf)
local buying = false -- Roblox's purchase window is open, as far as this screen knows

-- One of the pages (ui/ShopView.Shop, without tabs).
export type Page = { cards: { any }, columns: number, cardH: number, note: string, draw: any }

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local function mine(): any
	local state = StateController.get()
	return if state and state.cases then state.cases else { owned = {}, stage = {}, allowed = "unknown" }
end

function CaseController.hasAny(): boolean
	return Cases.hasAny(mine())
end

-- `price`: gives the key for a product (RobuxController); `ofCase`: the product of a case, nil if not on sale.
local function keyFor(case: any, ofCase: (string) -> any?, price: (any, boolean) -> any): any
	local product = ofCase(case.key)
	if not product then
		return { text = "Soon", enabled = false }
	elseif #Cases.odds(mine().owned, case) == 0 then
		return { text = "You have both", enabled = false }
	elseif product.id > 0 and mine().allowed ~= "yes" then
		return { text = "Not for sale", enabled = false }
	end
	local key = price(product, false)
	if product.id > 0 then
		key.onClick = function()
			buying = true
			remote("RequestCase"):FireServer(case.id)
		end
	end
	return key
end

function CaseController.casesPage(
	ofCase: (string) -> any?,
	price: (any, boolean) -> any,
	look: (caseId: string) -> ()
): Page
	local cards, real = {}, false
	for _, case in config.cases do
		local product = ofCase(case.key)
		real = real or product ~= nil and product.id > 0
		table.insert(cards, {
			key = case.id,
			case = case,
			owned = mine().owned,
			price = keyFor(case, ofCase, price),
			onLook = function()
				look(case.id)
			end,
		})
	end
	local note = ODDS_NOTE
	if real and mine().allowed ~= "yes" then
		note = if mine().allowed == "no" then NOT_FOR_YOU else ASKING
	end
	return { cards = cards, columns = 3, cardH = 304, note = note, draw = CaseView.case }
end

-- Both instruments of a case, large.
function CaseController.lookPage(
	caseId: string,
	ofCase: (string) -> any?,
	price: (any, boolean) -> any,
	back: () -> ()
): Page?
	local case = Cases.get(caseId)
	if not case then
		return nil
	end
	local chances: { [string]: number } = {}
	for _, odd in Cases.odds(mine().owned, case) do
		chances[odd.item.id] = odd.percent
	end
	local cards = {}
	for i, itemId in { case.legend, case.mythic } do
		table.insert(cards, {
			key = itemId,
			item = Cases.item(itemId),
			percent = chances[itemId],
			owned = mine().owned[itemId] == true,
			price = if i == 1
				then { text = "All cases", enabled = true, calm = true, onClick = back }
				else keyFor(case, ofCase, price),
		})
	end
	return {
		cards = cards,
		columns = 2,
		cardH = 304,
		note = "Everything that can be in the " .. case.name .. ", and how likely it is for you.",
		draw = CaseView.item,
	}
end

-- What the player has, and what stands on the stage.
function CaseController.stagePage(): Page
	local state = mine()
	local cards = {}
	for _, item in config.items do
		table.insert(cards, {
			key = item.id,
			item = item,
			owned = state.owned[item.id] == true,
			shown = Cases.placeOf(state, item.id) ~= nil,
			onTap = function()
				remote("RequestStage"):FireServer(item.id, Cases.placeOf(mine(), item.id) == nil)
			end,
		})
	end
	local note = string.format(STAGE_NOTE, math.round(Cases.reputation(state.owned) * 100))
	return { cards = cards, columns = 6, cardH = 204, note = note, draw = CaseView.icon }
end

local render: () -> ()

local function isOpen(): boolean
	return ShopView.isOpen(HudController.gui(), WINDOW)
end

-- What the open window depends on, as text. The state comes every few seconds, and the pictures of the cases are too
-- much work to make them again for nothing.
local function signOf(): string
	local state, words = mine(), { tab, looking or "", mine().allowed }
	for _, list in { state.owned, state.stage } do
		local keys = {}
		for key, value in list do
			table.insert(keys, tostring(key) .. "=" .. tostring(value))
		end
		table.sort(keys)
		table.insert(words, table.concat(keys, ","))
	end
	return table.concat(words, "|")
end

-- Films move a lot. Whoever asks Roblox for less motion gets the drawn opening.
local function wantsFilms(): boolean
	return Films.isReady() and not GuiService.ReducedMotionEnabled
end

-- Loads the video, and gives its memory back when the player has not looked at the cases for a while.
local function loadFilms()
	if wantsFilms() and CaseFilm.load() then
		task.spawn(function()
			repeat
				task.wait(films.keep)
			until not isOpen() and not CaseFilm.isOn()
			CaseFilm.unload()
		end)
	end
end

render = function()
	local ofCase, price = RobuxController.ofCase, RobuxController.priceOf
	local page: Page? = nil
	if tab == "stage" and CaseController.hasAny() then
		page = CaseController.stagePage()
	else
		tab = "cases"
		if looking then
			page = CaseController.lookPage(looking, ofCase, price, function()
				looking = nil
				render()
			end)
		end
		page = page
			or CaseController.casesPage(ofCase, price, function(caseId: string)
				looking = caseId
				render()
			end)
	end
	local tabs = { TABS[1], if CaseController.hasAny() then TABS[2] else nil }
	drawnFor = signOf()
	Panel.close()
	local shop: any = page
	shop.name, shop.title, shop.tabs, shop.tab, shop.page = WINDOW, "Encore", tabs, tab, looking
	shop.onTab = function(id: string)
		tab, looking = id, nil
		render()
	end
	shop.onClose = function()
		ShopView.close(HudController.gui(), WINDOW)
	end
	ShopView.open(HudController.gui(), shop)
	if tab == "cases" then
		loadFilms() -- so that it is there when a case is opened
	end
end

-- Opens the window: "cases", with `caseId` right at that one, or "stage".
function CaseController.open(which: string, caseId: string?)
	tab, looking = which, caseId
	RobuxController.askPrices()
	render()
end

local function onOpened(itemId: string)
	local item = Cases.item(itemId)
	local from = nil
	for _, case in config.cases do
		from = if case.legend == itemId or case.mythic == itemId then case else from
	end
	if not (item and from) then
		return
	end
	local film = if wantsFilms() then Films.of(itemId) else nil
	loadFilms()
	CaseView.open((if film then CaseFilm.front() else nil) or HudController.gui(), {
		case = from,
		item = item,
		onStage = function()
			return Cases.placeOf(mine(), itemId) ~= nil
		end,
		onDone = CaseFilm.rest,
		isCovered = function()
			return buying
		end,
		film = if film
			then function(show: any): string
				return CaseFilm.play(film, show)
			end
			else nil,
	}, task.wait)
	buying = false
end

function CaseController.start()
	remote("ActionResult").OnClientEvent:Connect(function(action, ok, err, itemId)
		if action ~= "case" then
			return
		elseif ok and typeof(itemId) == "string" then
			onOpened(itemId)
		elseif typeof(err) == "string" then
			buying = false -- the server did not open the window
			HudController.showMessage((ERRORS :: any)[err] or "That did not work. Try again.", "error")
		end
	end)
	-- Fires when the window closes, not when something is bought. The documentation does not say whether a client hears
	-- of it, so the opening does not wait for it for ever (config/caseFilms).
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number)
		if userId == Players.LocalPlayer.UserId then
			buying = false
		end
	end)
	StateController.onChanged(function()
		if isOpen() and signOf() ~= drawnFor then
			render()
		end
	end)
	RobuxController.onPrices(function()
		if isOpen() then
			render()
		end
	end)
	OwnPlot.watch("Deck", function(deck)
		Prompts.new(deck, { object = "Encore Stage", action = "Change", reach = STAGE_REACH }, function()
			CaseController.open("stage")
		end)
	end)
	task.spawn(CaseAura.start)
	task.spawn(CaseHall.start, function(caseId: string)
		CaseController.open("cases", caseId)
	end)
end

return CaseController
