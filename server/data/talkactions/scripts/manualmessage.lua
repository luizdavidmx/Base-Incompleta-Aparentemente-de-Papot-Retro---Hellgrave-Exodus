function onSay(player, words, param)
	if player:getAccountType() < ACCOUNT_TYPE_GOD then
		return false
	end

	if param == "" then
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Use: /manualmessage sua mensagem aqui")
		return false
	end

	Game.broadcastMessage(param, MESSAGE_EVENT_ADVANCE)
	return false
end