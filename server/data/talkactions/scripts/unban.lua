function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end

	-- Validação do parâmetro
	if param == "" then
		player:sendCancelMessage("You need to provide a player name.")
		return false
	end

	-- Obtém informações da conta, IP e player ID pelo nome do jogador
	local resultId = db.storeQuery("SELECT `account_id`, `lastip`, `id` FROM `players` WHERE `name` = " .. db.escapeString(param))
	if not resultId then
		player:sendCancelMessage("Player not found.")
		return false
	end

	local accountId = result.getNumber(resultId, "account_id")
	local playerId = result.getNumber(resultId, "id")
	local lastIp = result.getNumber(resultId, "lastip")
	result.free(resultId)

	-- Variáveis para verificar se algum ban foi removido
	local accountBanRemoved = false
	local ipBanRemoved = false
	local playerBanRemoved = false

	-- Remove bans da tabela `account_bans`
	if db.storeQuery("SELECT 1 FROM `account_bans` WHERE `account_id` = " .. accountId) then
		accountBanRemoved = db.asyncQuery("DELETE FROM `account_bans` WHERE `account_id` = " .. accountId)
	end

	-- Remove bans da tabela `ip_bans`
	if lastIp > 0 and db.storeQuery("SELECT 1 FROM `ip_bans` WHERE `ip` = " .. lastIp) then
		ipBanRemoved = db.asyncQuery("DELETE FROM `ip_bans` WHERE `ip` = " .. lastIp)
	end

	-- Remove bans da tabela `player_bans`
	if db.storeQuery("SELECT 1 FROM `player_bans` WHERE `player_id` = " .. playerId) then
		playerBanRemoved = db.asyncQuery("DELETE FROM `player_bans` WHERE `player_id` = " .. playerId)
	end

	-- Feedback para o administrador
	if accountBanRemoved or ipBanRemoved or playerBanRemoved then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, param .. " has been unbanned.")
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "No bans were found for " .. param .. ".")
	end

	return false
end
