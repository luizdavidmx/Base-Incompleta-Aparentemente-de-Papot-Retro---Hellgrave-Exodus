function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end

	logCommand(player, words, param)

	local name, banDays, reasonText = "", 7, ""
	local reasonId, actionId = 0, 2 -- padrão (customiza se quiser)

	local firstSeparator = param:find(',')
	local secondSeparator = param:find(',', firstSeparator and firstSeparator + 1)

	if firstSeparator then
		name = param:sub(0, firstSeparator - 1):trim()
		if secondSeparator then
			banDays = tonumber(param:sub(firstSeparator + 1, secondSeparator - 1):trim()) or 7
			reasonText = param:sub(secondSeparator + 1):trim()
		else
			banDays = tonumber(param:sub(firstSeparator + 1):trim()) or 7
		end
	else
		name = param:trim()
	end

	if name == "" then
		player:sendCancelMessage("Invalid name.")
		return false
	end

	local accountId = getAccountNumberByPlayerName(name)
	if accountId == 0 then
		player:sendCancelMessage("Player not found.")
		return false
	end

	-- checa se já tá banido
	local resultId = db.storeQuery("SELECT 1 FROM `account_bans` WHERE `account_id` = " .. accountId .. " AND (`expires_at` = 0 OR `expires_at` > " .. os.time() .. ")")
	if resultId ~= false then
		result.free(resultId)
		player:sendCancelMessage("Account is already banned.")
		return false
	end

	local timeNow = os.time()
	local expiresAt = timeNow + (banDays * 86400)
	local bannedBy = player:getGuid()

	-- ESCAPA O COMENTÁRIO
	local escapedReason = db.escapeString(reasonText)

	-- AGORA A QUERY IGUAL A DA SOURCE
	local query = string.format(
		"INSERT INTO `account_bans` (`account_id`, `banned_at`, `expires_at`, `reason`, `action_id`, `banned_by`, `comment`) VALUES (%d, %d, %d, %d, %d, %d, '%s')",
		accountId, timeNow, expiresAt, reasonId, actionId, bannedBy, escapedReason
	)

	db.query(query)

	local target = Player(name)
	if target then
		target:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have been banned for " .. banDays .. " days. Reason: " .. reasonText)
		target:remove()
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, name .. " has been banned for " .. banDays .. " days. Reason: " .. reasonText)
	return false
end
