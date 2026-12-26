--!strict
-- The gear of the special bands on screen (M3 wave B): the card of what a band sells, the player's
-- collection, and the prompts at the pedestals in front of the plot. Display only: the server sells
-- (RequestBandGear) and puts things on show (RequestDisplay).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bands = require(Shared:WaitForChild("clients"):WaitForChild("Bands") :: ModuleScript) :: any
local Collection =
	require(Shared:WaitForChild("collection"):WaitForChild("Collection") :: ModuleScript) :: any
local UiModels = require(Shared:WaitForChild("ui"):WaitForChild("UiModels") :: ModuleScript) :: any
local bandConfig = require(Shared:WaitForChild("config"):WaitForChild("bands") :: ModuleScript) :: any

local ui = script.Parent.Parent:WaitForChild("ui")
local HudView = require(ui:WaitForChild("HudView") :: ModuleScript) :: any
local OfferView = require(ui:WaitForChild("OfferView") :: ModuleScript) :: any
local Theme = require(ui:WaitForChild("Theme") :: ModuleScript) :: any
local Windows = require(ui:WaitForChild("Windows") :: ModuleScript) :: any
local OwnPlot =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("OwnPlot") :: ModuleScript) :: any
local Prompts =
	require(script.Parent.Parent:WaitForChild("world"):WaitForChild("Prompts") :: ModuleScript) :: any
local HudController = require(script.Parent:WaitForChild("HudController") :: ModuleScript) :: any
local Panel = require(script.Parent:WaitForChild("Panel") :: ModuleScript) :: any
local PlacementController = require(script.Parent:WaitForChild("PlacementController") :: ModuleScript) :: any
local RobuxController = require(script.Parent:WaitForChild("RobuxController") :: ModuleScript) :: any
local StateController = require(script.Parent:WaitForChild("StateController") :: ModuleScript) :: any
local WiringController = require(script.Parent:WaitForChild("WiringController") :: ModuleScript) :: any

local TITLE = "Your collection"
local REACH = 7 -- studs to a pedestal
local AFTER_SHOW = 1.5 -- seconds from the end of the session until the offer opens by itself
local NEWS_SECONDS = 8

local BandGearController = {}

local offer: any = nil -- OfferView.Offer, as the server sent it
local endsAt: number? = nil -- local clock time the offer ends
local card: Frame? = nil
local setTime: ((number?) -> ())? = nil
local slotShown: number? = nil -- the open list is about this pedestal
local wantsCash = false -- the player went from the card to the shop
local openTrade: (() -> ())? = nil

local function remote(name: string): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name) :: RemoteEvent
end

local function secondsLeft(): number?
	return if endsAt then math.max(0, endsAt - os.clock()) else nil
end

-- The offer ------------------------------------------------------------------------

local function closeCard()
	if card then
		card:Destroy()
	end
	card, setTime = nil, nil
end

-- The key in the collection that opens the list of players to trade with (TradeController).
function BandGearController.onTrade(callback: () -> ())
	openTrade = callback
end

-- What a band sells right now, nil if nothing is on offer.
function BandGearController.offer(): any?
	return offer
end

function BandGearController.timeText(): string
	return OfferView.timeText(secondsLeft())
end

-- Opens the card of what the band sells.
function BandGearController.open()
	local state = StateController.get()
	if not (offer and state) then
		return
	end
	local isNew = card == nil or card.Parent == nil
	closeCard()
	Windows.opening("Offer")
	local frame, time = OfferView.card(
		HudController.gui(),
		offer,
		state.cash,
		HudController.isShort(),
		function()
			remote("RequestBandGear"):FireServer()
		end,
		closeCard,
		if RobuxController.hasCash()
			then function()
				local now = StateController.get()
				wantsCash = true
				RobuxController.open(math.max(1, offer.price - now.cash))
			end
			else nil
	)
	card, setTime = frame, time
	time(secondsLeft())
	if isNew then
		Theme.pop(frame)
	end
end

local function isCardOpen(): boolean
	return card ~= nil and card.Parent ~= nil -- another panel takes it away
end

-- Nothing on screen that a card would get in the way of.
local function isFree(): boolean
	return not (
		Windows.isCovered()
		or HudController.gui():FindFirstChild("TradeTable") ~= nil
		or HudController.isInStore()
		or PlacementController.isPlacing()
		or WiringController.isHolding()
	)
end

local function onOffer(new: any)
	local before = offer
	offer = if typeof(new) == "table" then new else nil
	endsAt = if offer and offer.seconds then os.clock() + offer.seconds else nil
	if not offer then
		closeCard()
		return
	elseif isCardOpen() then
		BandGearController.open()
	end
	-- The show is over: the moment to ask.
	if offer.seconds and before and not before.seconds and before.bandId == offer.bandId then
		local which = offer.bandId
		task.delay(AFTER_SHOW, function()
			if offer and offer.bandId == which and isFree() then
				BandGearController.open()
			end
		end)
	end
end

-- The collection -------------------------------------------------------------------

local function titleOf(slot: number?): string
	if not slot then
		return TITLE
	end
	return if slot == Collection.POOL then "Mythic pool" else "Pedestal " .. slot
end

local function display(key: string, slot: number?)
	remote("RequestDisplay"):FireServer(key, slot)
end

local function pieceRow(piece: any, slot: number?): any
	local grade = Bands.gradeOf(piece.band)
	local here = slot ~= nil and piece.slot == slot
	local where = if piece.slot
		then "On show: " .. (if piece.slot == Collection.POOL
			then "mythic pool"
			else "pedestal " .. piece.slot)
		else "In your collection"
	local down = if slot then here else piece.slot ~= nil
	return {
		tag = Panel.gradeTag(grade),
		text = Bands.gearName(piece.band),
		sub = string.format(
			"#%03d of %s, worth %s\n%s",
			piece.serial,
			HudView.withCommas(grade.supply),
			HudView.short(Collection.worth(piece.band)),
			where
		),
		model = UiModels.gear(piece.band),
		button = if down then "Hide" elseif slot then "Put here" else "Show",
		enabled = true,
		onClick = function()
			display(piece.key, if down then 0 else slot)
		end,
	}
end

-- `slot`: only what fits this pedestal, to put it there. Without: everything there is to collect.
local function render(slot: number?)
	local state = StateController.get()
	if not state then
		return
	end
	local rows: { any } = {}
	local owned: { [string]: boolean } = {}
	for _, piece in state.collection do
		owned[piece.band] = true
		if not slot or Collection.fits(piece.band, slot) then
			table.insert(rows, pieceRow(piece, slot))
		end
	end
	if slot then
		if #rows == 0 then
			table.insert(rows, {
				text = "Nothing to show here yet",
				sub = "Special bands sell a piece of their gear while they visit. Look for them under Clients.",
			})
		end
	else
		table.insert(rows, 1, {
			text = "Worth " .. HudView.short(state.collectionValue),
			sub = string.format(
				"%d %s. Special bands sell one per visit.",
				#state.collection,
				if #state.collection == 1 then "piece" else "pieces"
			),
			button = if openTrade then "Trade" else nil,
			enabled = true,
			onClick = openTrade,
		})
		for i = #bandConfig.list, 1, -1 do -- the rarest first
			local band = bandConfig.list[i]
			if not owned[band.id] then
				local met = state.bandsMet[band.id]
				table.insert(rows, {
					tag = Panel.gradeTag(Bands.gradeOf(band.id)),
					text = Bands.gearName(band.id),
					sub = if met then "You have met them. Not yours yet." else "Not met yet",
					model = UiModels.gear(band.id),
					dark = true,
				})
			end
		end
	end
	slotShown = slot
	Panel.open(titleOf(slot), rows)
end

function BandGearController.openCollection()
	render(nil)
end

local function dress(pedestal: BasePart)
	local slot = pedestal:GetAttribute("Slot")
	if typeof(slot) ~= "number" then
		return
	end
	Prompts.new(pedestal, {
		object = titleOf(slot),
		action = "Display",
		reach = REACH * (if slot == Collection.POOL then 1.4 else 1),
		offset = Vector2.new(0, -70), -- below the piece, not over it
	}, function()
		render(slot)
	end)
end

local function onBought(key: string)
	local state = StateController.get()
	for _, piece in if state then state.collection else {} do
		if piece.key == key then
			local grade = Bands.gradeOf(piece.band)
			HudController.showMessage(
				string.format(
					"%s #%03d is yours! %s",
					Bands.gearName(piece.band),
					piece.serial,
					if piece.slot then "It stands in front of your plot." else "Find it in your collection."
				),
				"success",
				NEWS_SECONDS,
				{ face = Color3.fromHex(grade.color), ink = Color3.fromHex(grade.ink) }
			)
		end
	end
end

function BandGearController.start()
	remote("BandOffer").OnClientEvent:Connect(onOffer)
	remote("ActionResult").OnClientEvent:Connect(function(name, ok, _, key)
		if name == "bandGear" and ok and typeof(key) == "string" then
			onBought(key)
		elseif name == "robux" and ok and wantsCash then
			wantsCash = false
			BandGearController.open() -- back to what the Cash was for
		end
	end)
	StateController.onChanged(function()
		if isCardOpen() then
			BandGearController.open() -- what the player can afford
		end
		if Panel.isOpen(titleOf(slotShown)) then
			render(slotShown)
		end
	end)
	OwnPlot.watch("Pedestal", dress)
	local last = 0
	RunService.Heartbeat:Connect(function()
		if endsAt and setTime and os.clock() - last > 0.25 then
			last = os.clock()
			setTime(secondsLeft())
		end
	end)
end

Windows.register("Offer", { close = closeCard, isOpen = isCardOpen })

return BandGearController
