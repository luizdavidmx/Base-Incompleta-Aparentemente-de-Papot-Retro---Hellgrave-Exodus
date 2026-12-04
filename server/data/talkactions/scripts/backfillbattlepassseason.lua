local STORAGE_BATTLEPASS_SEASON = 1005231
local SEASON_TO_MARK = 1 -- season atual rodando agora, antes de qualquer troca

function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		player:sendCancelMessage("Voce nao tem permissao para usar esse comando.")
		return true
	end

	-- 1) Marca todos os players ONLINE agora
	local onlineCount = 0
	local players = Game.getPlayers()
	for i = 1, #players do
		players[i]:setStorageValue(STORAGE_BATTLEPASS_SEASON, SEASON_TO_MARK)
		onlineCount = onlineCount + 1
	end

	-- 2) Marca todos os players OFFLINE direto na tabela player_storage
	local success = db.query(string.format(
		"INSERT INTO `player_storage` (`player_id`, `key`, `value`) " ..
		"SELECT `id`, %d, %d FROM `players` " ..
		"ON DUPLICATE KEY UPDATE `value` = %d",
		STORAGE_BATTLEPASS_SEASON, SEASON_TO_MARK, SEASON_TO_MARK
	))

	if success then
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, string.format(
			"[Battlepass] Storage %d marcada com season %d para TODOS os players (online: %d, banco atualizado geral).",
			STORAGE_BATTLEPASS_SEASON, SEASON_TO_MARK, onlineCount
		))
	else
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_RED, "[Battlepass] Erro ao atualizar player_storage no banco. Nada foi alterado nos offline.")
	end

	return true
end