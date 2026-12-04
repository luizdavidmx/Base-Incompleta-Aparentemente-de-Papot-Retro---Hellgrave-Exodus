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
		player:sendCancelMessage("Use: /addoutfit Player Name, lookType")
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

	target:addOutfit(lookType)
	target:addOutfitAddon(lookType, 1)
	target:addOutfitAddon(lookType, 2)
	target:addOutfitAddon(lookType, 3)

	player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Outfit " .. lookType .. " adicionada para " .. target:getName() .. ".")
	target:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Uma outfit foi adicionada ao seu personagem.")

	return false
end