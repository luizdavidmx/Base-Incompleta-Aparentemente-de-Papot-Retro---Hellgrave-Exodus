function onSay(player, words, param)
    if not player:getGroup():getAccess() then
        return true
    end

    local name, banDays, reason = param:match("([^,]+),%s*(%d+),%s*(.+)")
    if not name or not banDays or not reason then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Usage: /banplayer <player_name>, <days>, <reason>")
        return false
    end

    name = string.trim(name)
    banDays = tonumber(banDays)
    reason = string.trim(reason)

    if not banDays or banDays <= 0 then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Invalid ban duration. Please enter a valid number of days.")
        return false
    end

    local target = Player(name)
    local playerId = 0

    if target then
        playerId = target:getGuid()
    else
        playerId = getPlayerGUIDByName(name)
        if playerId == 0 then
            player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Player not found.")
            return false
        end
    end

    local resultId = db.storeQuery("SELECT 1 FROM `player_bans` WHERE `player_id` = " .. playerId .. " AND (`expires_at` = 0 OR `expires_at` > " .. os.time() .. ")")
    if resultId then
        result.free(resultId)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "This player is already banned.")
        return false
    end

    local oldBalance = 0
    local balanceResult = db.storeQuery("SELECT `balance` FROM `players` WHERE `id` = " .. playerId)
    if balanceResult then
        oldBalance = result.getNumber(balanceResult, "balance")
        result.free(balanceResult)
    end

    local timeNow = os.time()
    local expiresAt = timeNow + (banDays * 86400)

    local bannedByName = player:getName()
    local bannedByGuid = player:getGuid()

    local logParam = param ..
        " | Banned player: " .. name ..
        " | Player ID: " .. playerId ..
        " | Previous balance: " .. oldBalance ..
        " | Banned by: " .. bannedByName ..
        " | Banned by GUID: " .. bannedByGuid

    logCommand(player, words, logParam)

    db.query("INSERT INTO `player_bans` (`player_id`, `banned_at`, `expires_at`, `reason`, `action_id`, `banned_by`, `comment`) VALUES (" ..
        playerId .. ", " ..
        timeNow .. ", " ..
        expiresAt .. ", " ..
        db.escapeString(reason) .. ", " ..
        "1, " ..
        bannedByGuid .. ", " ..
        db.escapeString("Ban duration: " .. banDays .. " days | Previous balance: " .. oldBalance .. " | Banned player: " .. name .. " | Banned by: " .. bannedByName) ..
    ")")

    db.query("UPDATE `players` SET `balance` = 0 WHERE `id` = " .. playerId)

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, name .. " has been banned for " .. banDays .. " day(s). Reason: " .. reason)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, name .. "'s bank balance has been reset to 0. Previous balance: " .. oldBalance)

    Game.broadcastMessage("[BAN] Player " .. name .. " has been banned for " .. banDays .. " day(s)! Reason: " .. reason, MESSAGE_STATUS_WARNING)

    if target then
        target:sendTextMessage(MESSAGE_STATUS_WARNING, "You have been banned for " .. banDays .. " day(s). Reason: " .. reason)
        target:remove()
    end

    return true
end