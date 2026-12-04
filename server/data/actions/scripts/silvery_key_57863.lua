local keyItemId = 2088
local keyActionId = 3701
local storageId = 783102 -- ajuste/crie essa storage em storages.lua

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(storageId) >= 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'The floor is empty.')
		return true
	end

	local key = Game.createItem(keyItemId, 1)
	key:setActionId(keyActionId)

	if player:addItemEx(key) ~= RETURNVALUE_NOERROR then
		local weight = key:getWeight()
		if player:getFreeCapacity() < weight then
			player:sendCancelMessage('You have found a silver key. Weighing ' .. string.format('%.2f', (weight / 100)) .. ' oz, it is too heavy.')
		else
			player:sendCancelMessage('You have found a silver key, but you have no room to take it.')
		end
		return true
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'You have found a silver key.')
	player:setStorageValue(storageId, 1)
	return true
end