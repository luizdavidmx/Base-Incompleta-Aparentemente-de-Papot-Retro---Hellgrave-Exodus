local BARBARIAN_MAMMOTH_STORAGE = 12193
local BARBARIAN_MAMMOTH_COMPLETE = 3

local CITIZENSHIP_FIRST = 30020
local CITIZENSHIP_LAST = 30060

local SVARGROND_CITIZEN_ACTIONID = 30032
local YALAHAR_CITIZEN_ACTIONID = 30033

local SVARGROND_TOWN_ID = 20
local YALAHAR_TOWN_ID = 21

function onStepIn(creature, item, position, fromPosition)
	if not creature:isPlayer() then
		return true
	end

	local player = creature
	local actionId = item.actionid

	if actionId > CITIZENSHIP_FIRST and actionId < CITIZENSHIP_LAST then

		-- Svargrond
		if actionId == SVARGROND_CITIZEN_ACTIONID then
			if player:getStorageValue(BARBARIAN_MAMMOTH_STORAGE) < BARBARIAN_MAMMOTH_COMPLETE then
				player:teleportTo(fromPosition, true)
				fromPosition:sendMagicEffect(CONST_ME_TELEPORT)

				player:sendCancelMessage(
					"You need to finish the Barbarian Tests with Sven before becoming a citizen of Svargrond."
				)
				return true
			end
		end

		-- Yalahar
		if actionId == YALAHAR_CITIZEN_ACTIONID then
			if player:getStorageValue(Storage.InServiceofYalahar.Questline) < 51 then
				player:teleportTo(fromPosition, true)
				fromPosition:sendMagicEffect(CONST_ME_TELEPORT)

				player:sendCancelMessage(
					"You need to complete the required access to Yalahar before becoming a citizen."
				)
				return true
			end
		end

		local town

		-- Svargrond usa actionid 30032, mas a town real é 20
		if actionId == SVARGROND_CITIZEN_ACTIONID then
			town = Town(SVARGROND_TOWN_ID)

		-- Yalahar usa actionid 30033
		elseif actionId == YALAHAR_CITIZEN_ACTIONID then
			town = Town(YALAHAR_TOWN_ID)

		else
			town = Town(actionId - CITIZENSHIP_FIRST)
		end

		if not town then
			player:sendCancelMessage("This citizen teleport is not configured correctly.")
			player:teleportTo(fromPosition, true)
			fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
			return true
		end

		player:setTown(town)

		local templePosition = town:getTemplePosition()
		player:teleportTo(templePosition)
		templePosition:sendMagicEffect(CONST_ME_TELEPORT)

		player:sendTextMessage(
			MESSAGE_EVENT_ADVANCE,
			"You are now a citizen of " .. town:getName() .. "."
		)
	end

	return true
end