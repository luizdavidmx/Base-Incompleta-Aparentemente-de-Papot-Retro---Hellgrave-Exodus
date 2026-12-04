local ACCESS_ITEM_ID = 25521
local HOLY_WATER_ID = 28952

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item.itemid ~= ACCESS_ITEM_ID then
		return true
	end

	local currentQuestline = player:getStorageValue(Storage.TheInquisition.Questline)

	if currentQuestline >= 20 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'You have already gained access to the Demon Forge.')
		return true
	end

	-- Marca todas as missoes anteriores como concluidas (so pro quest log ficar coerente)
	if Storage.TheInquisition.Mission01 then player:setStorageValue(Storage.TheInquisition.Mission01, 2) end
	if Storage.TheInquisition.Mission02 then player:setStorageValue(Storage.TheInquisition.Mission02, 2) end
	if Storage.TheInquisition.Mission03 then player:setStorageValue(Storage.TheInquisition.Mission03, 2) end
	if Storage.TheInquisition.Mission04 then player:setStorageValue(Storage.TheInquisition.Mission04, 2) end
	if Storage.TheInquisition.Mission05 then player:setStorageValue(Storage.TheInquisition.Mission05, 2) end
	if Storage.TheInquisition.Mission06 then player:setStorageValue(Storage.TheInquisition.Mission06, 2) end

	-- Libera a entrada da Demon Forge e todos os tronos
	player:setStorageValue(Storage.TheInquisition.Questline, 20)
	player:setStorageValue(Storage.TheInquisition.EnterTeleport, 6)

	-- Da 1 Special Flask, ja que ele vai cair direto na Shadow Nexus
	player:addItem(HOLY_WATER_ID, 1)

	player:teleportTo(Position(33111, 31683, 12))
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'You have been granted access to the Demon Forge. Use your Special Flask on the Shadow Nexus to complete your mission.')

	item:remove(1)
	return true
end