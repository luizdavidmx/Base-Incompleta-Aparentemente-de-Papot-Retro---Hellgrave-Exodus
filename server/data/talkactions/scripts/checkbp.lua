function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end

	if param == "" then
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Uso: /checkbp nomedoplayer")
		return true
	end

	local target = Player(param)
	if not target then
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Player offline (precisa estar online pra esse check).")
		return true
	end

	local hasPremium = target:hasBattlepassPremium()
	local claimed = target:getStorageValue(9838218)

	local statusPremium = hasPremium and "SIM (ativo)" or "NAO (sem premium)"
	local statusClaimed = (claimed == 1) and "SIM (ja resgatou)" or "NAO (nunca resgatou)"

	player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, string.format(
		"[CHECKBP] %s -> BattlePass Premium: %s | Ja resgatou compensacao: %s",
		target:getName(), statusPremium, statusClaimed
	))

	return true
end