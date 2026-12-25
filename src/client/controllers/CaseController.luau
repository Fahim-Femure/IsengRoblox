--!strict
-- The Encore cases on this screen (D56): their cards in the shop, a look inside, the player's collection and stage, the
-- opening, and the auras in the world. RobuxController keeps the shop and asks here for these pages. The server opens
-- Roblox's window and decides what is in a case (CaseService, PurchaseService).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cases = require(Shared:WaitForChild("cases"):WaitForChild("Cases") :: ModuleScript) :: any
local config = require(Shared:WaitForChild("config"):WaitForChild("cases") :: ModuleScript) :: any

local client = script.Parent.Parent
local CaseAura = require(client:WaitForChild("world"):WaitForChild("CaseAura") :: ModuleScript) :: any
local CaseView = require(client:WaitForChild("ui"):WaitForChild("CaseView") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any

local ODDS_NOTE =
	"One instrument in every case, for show on your Encore Stage. You never get the same one twice."
local NOT_FOR_YOU = "Roblox does not allow random items where you live, so these are not for sale to you."
local ASKING = "Asking Roblox whether these may be sold to you. Look again in a moment."
local STAGE_NOTE =
	"Three stand on the stage in front of your plot: a mythic one in the middle, a legendary one on each side."
local ERRORS = {
	CASE_BLOCKED = NOT_FOR_YOU,
	CASE_LATER = "Roblox has not answered yet. Try again in a moment.",
	CASE_EMPTY = "You have everything that was in there.",
}

local CaseController = {}

-- What the shop shows on one of its pages (ui/ShopView.Shop, without tabs).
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
		if product then
			real = real or product.id > 0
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
	end
	local note = ODDS_NOTE
	if real and mine().allowed ~= "yes" then
		note = if mine().allowed == "no" then NOT_FOR_YOU else ASKING
	end
	return { cards = cards, columns = 3, cardH = 262, note = note, draw = CaseView.case }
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
				then { text = "Back to the cases", enabled = true, onClick = back }
				else keyFor(case, ofCase, price),
		})
	end
	return {
		cards = cards,
		columns = 2,
		cardH = 270,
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
	return { cards = cards, columns = 6, cardH = 178, note = STAGE_NOTE, draw = CaseView.icon }
end

local function onOpened(itemId: string)
	local item = Cases.item(itemId)
	local from = nil
	for _, case in config.cases do
		from = if case.legend == itemId or case.mythic == itemId then case else from
	end
	if item and from then
		CaseView.open(HudController.gui(), {
			case = from,
			item = item,
			onStage = function()
				return Cases.placeOf(mine(), itemId) ~= nil
			end,
			onDone = function() end,
		}, task.wait)
	end
end

function CaseController.start()
	remote("ActionResult").OnClientEvent:Connect(function(action, ok, err, itemId)
		if action ~= "case" then
			return
		elseif ok and typeof(itemId) == "string" then
			onOpened(itemId)
		elseif typeof(err) == "string" then
			HudController.showMessage((ERRORS :: any)[err] or "That did not work. Try again.", "error")
		end
	end)
	task.spawn(CaseAura.start)
end

return CaseController
