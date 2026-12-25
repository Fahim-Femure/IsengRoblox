--!strict
-- The words for cities and bonuses on the player's screen (city/City has the rules).
local City = require("./City")
local Money = require("../economy/Money")
local Store = require("../store/Store")
local staff = require("../config/staff")

local CityText = {}

local NEEDS: { [string]: string } = { studios = "Studios", reputation = "Reputation", sessions = "Sessions" }

-- How far the player is, on one line.
function CityText.progress(needs: { City.Need }): string
	local parts = {}
	for _, need in needs do
		local have = Store.withCommas(math.min(need.have, need.need))
		table.insert(parts, NEEDS[need.id] .. " " .. have .. "/" .. Store.withCommas(need.need))
	end
	return table.concat(parts, ", ")
end

local function percent(share: number): string
	return string.format("%d%%", math.floor(share * 100 + 0.5))
end

local function crewText(state: any): string
	local names = {}
	for _, person in staff do
		local level = City.crew(state)[person.id]
		if level then
			table.insert(names, person.npc.name .. (if level > 1 then " (level " .. level .. ")" else ""))
		end
	end
	return table.concat(names, " and ") .. (if #names == 1 then " works" else " work") .. " from the start"
end

-- The same in a few words, for the plate on its row.
function CityText.gain(bonusId: string, level: number, moves: number?): string
	local state: any = { bonuses = { [bonusId] = level }, moves = moves or 0 }
	if bonusId == "pay" then
		return "+" .. percent(City.payBonus(state)) .. " Cash"
	elseif bonusId == "start" then
		return "Start with +" .. Money.short(City.startCash(state)) .. " Cash"
	elseif bonusId == "crew" then
		return "Staff for free"
	elseif bonusId == "prices" then
		return percent(City.priceCut(state)) .. " cheaper gear"
	end
	return "Clients " .. percent(1 - City.gapMult(state)) .. " sooner"
end

-- What a bonus does at this level, for somebody who has moved this often.
function CityText.effect(bonusId: string, level: number, moves: number?): string
	local state: any = { bonuses = { [bonusId] = level }, moves = moves or 0 }
	if bonusId == "pay" then
		return "Clients bring " .. percent(City.payBonus(state)) .. " more Cash and reputation"
	elseif bonusId == "start" then
		return "Begin with " .. Money.short(City.startCash(state)) .. " more Cash"
	elseif bonusId == "crew" then
		return crewText(state)
	elseif bonusId == "prices" then
		return percent(City.priceCut(state)) .. " off gear, decor and cables"
	end
	return "Clients come " .. percent(1 - City.gapMult(state)) .. " sooner"
end

return CityText
