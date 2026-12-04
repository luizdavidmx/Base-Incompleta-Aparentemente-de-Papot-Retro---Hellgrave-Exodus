local function rollItemRarity(item)
	if not item or not item.canReceiveRarity then
		return
	end

	if not item:canReceiveRarity() then
		return
	end

	-- 10% de chance de receber raridade
	if math.random(100) > 10 then
		return
	end

	local rarityRoll = math.random(100)

	if rarityRoll <= 50 then
		item:applyRarity(2) -- Rare
	elseif rarityRoll <= 90 then
		item:applyRarity(3) -- Epic
	else
		item:applyRarity(4) -- Legendary
	end
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if(player:getStorageValue(29300) == 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The chest is empty.")
		return true
	end

	local rewardId, rewardName

	if(item.uid == 3088) then
		rewardId, rewardName = 9778, "yalahari mask"
	elseif(item.uid == 3089) then
		rewardId, rewardName = 9776, "yalahari armor"
	elseif(item.uid == 3090) then
		rewardId, rewardName = 9777, "yalahari leg piece"
	elseif(item.uid == 62158) then
		rewardId, rewardName = 28949, "yalahari footwraps"
	else
		return true
	end

	local reward = Game.createItem(rewardId, 1)
	rollItemRarity(reward)

	if player:addItemEx(reward) ~= RETURNVALUE_NOERROR then
		local weight = reward:getWeight()

		if player:getFreeCapacity() < weight then
			player:sendCancelMessage(string.format('You have found a %s weighing %.2f oz. You have no capacity.', rewardName, (weight / 100)))
		else
			player:sendCancelMessage('You have found a ' .. rewardName .. ', but you have no room to take it.')
		end

		return true
	end

	player:setStorageValue(29300, 1)
	item:getPosition():sendMagicEffect(227)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a " .. rewardName .. ".")

	return true
end