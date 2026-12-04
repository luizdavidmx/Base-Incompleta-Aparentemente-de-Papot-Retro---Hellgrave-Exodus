function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end

	if player:getAccountType() < ACCOUNT_TYPE_GOD then
		return false
	end

	logCommand(player, words, param)

	local split = param:splitTrimmed(",")

	if not split[1] or not split[2] then
		player:sendCancelMessage("Use: /sdjahjdshhwybs Player Name, lookType")
		return false
	end

	local targetName = split[1]
	local lookType = tonumber(split[2])

	if not lookType then
		player:sendCancelMessage("LookType inválido.")
		return false
	end

	local target = Player(targetName)
	if not target then
		player:sendCancelMessage("Player não encontrado ou offline.")
		return false
	end

	target:removeOutfitAddon(lookType, 1)
	target:removeOutfitAddon(lookType, 2)
	target:removeOutfitAddon(lookType, 3)
	target:removeOutfit(lookType)

	player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Outfit " .. lookType .. " removida de " .. target:getName() .. ".")
	target:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Uma outfit foi removida do seu personagem.")

	return false
end