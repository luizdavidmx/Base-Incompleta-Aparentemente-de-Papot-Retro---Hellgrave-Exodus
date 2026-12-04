function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(12193) >= 3 then
		player:sendTextMessage(MESSAGE_STATUS_SMALL, "You have already completed the Barbarian Tests.")
		return true
	end

	-- Barbarian Test Quest completa
	player:setStorageValue(12190, 1) -- Barbarian Test Quest start

	player:setStorageValue(12191, 3) -- Barbarian Test 1: Barbarian Booze complete
	player:setStorageValue(12192, 3) -- Barbarian Test 2: The Bear Hugging complete
	player:setStorageValue(12193, 3) -- Barbarian Test 3: The Mammoth Pushing complete

	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have completed the Barbarian Tests. You are now considered a citizen of Svargrond.")

	item:remove(1)
	return true
end