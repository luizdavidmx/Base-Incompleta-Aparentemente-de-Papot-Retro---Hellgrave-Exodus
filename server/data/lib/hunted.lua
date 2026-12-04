HUNTED_OPCODE = 77

HuntedSystem = {
    CURRENCY_GOLD = 1,
    CURRENCY_PREMIUM_POINTS = 2,
    CURRENCY_POINT_ITEM = 3,

    MIN_GOLD = 10000,
    MIN_PREMIUM_POINTS = 50,
    MIN_MYPROJECT_COINS = 5,

    POINT_ITEM_ID = 28165,

    SERVER_SAVE_HOUR = 10,
    SERVER_SAVE_MIN = 0
}

function HuntedSystem.now()
    return os.time()
end

function HuntedSystem.getNextServerSave()
    local now = os.time()
    local t = os.date("*t", now)

    local saveTime = {
        year = t.year,
        month = t.month,
        day = t.day,
        hour = HuntedSystem.SERVER_SAVE_HOUR,
        min = HuntedSystem.SERVER_SAVE_MIN,
        sec = 0
    }

    local stamp = os.time(saveTime)
    if now >= stamp then
        saveTime.day = saveTime.day + 1
        stamp = os.time(saveTime)
    end

    return stamp
end

function HuntedSystem.getCurrencyName(currency)
    if currency == HuntedSystem.CURRENCY_GOLD then
        return "gold coins"
    elseif currency == HuntedSystem.CURRENCY_PREMIUM_POINTS then
        return "premium points"
    elseif currency == HuntedSystem.CURRENCY_POINT_ITEM then
        return "my project coins"
    end

    return "unknown"
end

function HuntedSystem.getMinimumAmount(currency)
    if currency == HuntedSystem.CURRENCY_GOLD then
        return HuntedSystem.MIN_GOLD
    elseif currency == HuntedSystem.CURRENCY_PREMIUM_POINTS then
        return HuntedSystem.MIN_PREMIUM_POINTS
    elseif currency == HuntedSystem.CURRENCY_POINT_ITEM then
        return HuntedSystem.MIN_MYPROJECT_COINS
    end

    return 0
end

function HuntedSystem.formatRewardText(currency, amount)
    if currency == HuntedSystem.CURRENCY_GOLD then
        return amount .. " GOLD COINS"
    elseif currency == HuntedSystem.CURRENCY_PREMIUM_POINTS then
        return amount .. " PREMIUM POINTS"
    elseif currency == HuntedSystem.CURRENCY_POINT_ITEM then
        return amount .. " MY PROJECT COINS"
    end

    return tostring(amount)
end

function HuntedSystem.getPlayerDataByName(name)
    local q = db.storeQuery("SELECT `id`, `name` FROM `players` WHERE `name` = " .. db.escapeString(name) .. " LIMIT 1;")
    if not q then
        return nil
    end

    local data = {
        guid = result.getNumber(q, "id"),
        name = result.getString(q, "name")
    }

    result.free(q)
    return data
end

function HuntedSystem.getActiveByTargetGuid(targetGuid)
    local q = db.storeQuery("SELECT * FROM `player_hunted` WHERE `target_guid` = " .. targetGuid .. " AND `status` = 1 LIMIT 1;")
    if not q then
        return nil
    end

    local data = {
        id = result.getNumber(q, "id"),
        target_guid = result.getNumber(q, "target_guid"),
        target_name = result.getString(q, "target_name"),
        creator_guid = result.getNumber(q, "creator_guid"),
        creator_name = result.getString(q, "creator_name"),
        price = result.getNumber(q, "price"),
        reward = result.getNumber(q, "reward"),
        currency = result.getNumber(q, "currency"),
        expires_at = result.getNumber(q, "expires_at"),
        status = result.getNumber(q, "status")
    }

    result.free(q)
    return data
end

function HuntedSystem.hasActiveByGuid(targetGuid)
    local bounty = HuntedSystem.getActiveByTargetGuid(targetGuid)
    if not bounty then
        return false
    end

    if HuntedSystem.now() >= bounty.expires_at then
        db.query("UPDATE `player_hunted` SET `status` = 3 WHERE `id` = " .. bounty.id .. ";")
        return false
    end

    return true
end

function HuntedSystem.removePremiumPoints(player, amount)
    local accountId = player:getAccountId()
    amount = math.floor(tonumber(amount) or 0)

    if amount <= 0 then
        return false
    end

    local q = db.storeQuery("SELECT `premium_points` FROM `accounts` WHERE `id` = " .. accountId .. " LIMIT 1;")
    if not q then
        return false
    end

    local points = result.getNumber(q, "premium_points")
    result.free(q)

    if points < amount then
        return false
    end

    return syncAccountRemovePremiumPoints(accountId, amount)
end

function HuntedSystem.addPremiumPoints(player, amount)
    local accountId = player:getAccountId()
    amount = math.floor(tonumber(amount) or 0)

    if amount <= 0 then
        return false
    end

    return syncAccountAddPremiumPoints(accountId, amount)
end

function HuntedSystem.removeCurrency(player, currency, amount)
    amount = tonumber(amount)
    if not amount or amount <= 0 then
        return false, "Invalid amount."
    end

    amount = math.floor(amount)

    if currency == HuntedSystem.CURRENCY_GOLD then
        if amount < HuntedSystem.MIN_GOLD then
            return false, "O minimo em gold coins e " .. HuntedSystem.MIN_GOLD .. "."
        end

        if not player:removeTotalMoney(amount) then
            return false, "Voce nao tem gold coins suficientes."
        end

        return true
    end

    if currency == HuntedSystem.CURRENCY_PREMIUM_POINTS then
        if amount < HuntedSystem.MIN_PREMIUM_POINTS then
            return false, "O minimo em premium points e " .. HuntedSystem.MIN_PREMIUM_POINTS .. "."
        end

        if not HuntedSystem.removePremiumPoints(player, amount) then
            return false, "Voce nao tem premium points suficientes."
        end

        return true
    end

    if currency == HuntedSystem.CURRENCY_POINT_ITEM then
        if amount < HuntedSystem.MIN_MYPROJECT_COINS then
            return false, "O minimo em my project coins e " .. HuntedSystem.MIN_MYPROJECT_COINS .. "."
        end

        if not player:removeItem(HuntedSystem.POINT_ITEM_ID, amount) then
            return false, "Voce nao tem my project coins suficientes."
        end

        return true
    end

    return false, "Moeda invalida."
end

function HuntedSystem.giveReward(player, currency, amount)
    amount = tonumber(amount)
    if not amount or amount <= 0 then
        return false
    end

    amount = math.floor(amount)

    if currency == HuntedSystem.CURRENCY_GOLD then
        player:addMoney(amount)
        return true
    end

    if currency == HuntedSystem.CURRENCY_PREMIUM_POINTS then
        return HuntedSystem.addPremiumPoints(player, amount)
    end

    if currency == HuntedSystem.CURRENCY_POINT_ITEM then
        return player:addItem(HuntedSystem.POINT_ITEM_ID, amount) ~= nil
    end

    return false
end

function HuntedSystem.create(creator, targetName, currency, amount)
    amount = tonumber(amount)
    if not amount or amount <= 0 then
        return false, "Invalid amount."
    end

    amount = math.floor(amount)

    local targetData = HuntedSystem.getPlayerDataByName(targetName)
    if not targetData then
        return false, "This player does not exist."
    end

    if targetData.guid == creator:getGuid() then
        return false, "You cannot place a bounty on yourself."
    end

    if HuntedSystem.hasActiveByGuid(targetData.guid) then
        return false, "This player already has an active bounty."
    end

    local minAmount = HuntedSystem.getMinimumAmount(currency)
    if minAmount <= 0 then
        return false, "Invalid currency."
    end

    if amount < minAmount then
        return false, "The minimum bounty with " .. HuntedSystem.getCurrencyName(currency) .. " is " .. minAmount .. "."
    end

    local ok, err = HuntedSystem.removeCurrency(creator, currency, amount)
    if not ok then
        return false, err or "You do not have enough currency."
    end

    local reward = math.floor(amount * 0.80)
    local expiresAt = HuntedSystem.getNextServerSave()
    local now = HuntedSystem.now()

    local query = string.format(
        "INSERT INTO `player_hunted` (`target_guid`, `target_name`, `creator_guid`, `creator_name`, `price`, `reward`, `currency`, `expires_at`, `status`, `created_at`) VALUES (%d, %s, %d, %s, %d, %d, %d, %d, 1, %d);",
        targetData.guid,
        db.escapeString(targetData.name),
        creator:getGuid(),
        db.escapeString(creator:getName()),
        amount,
        reward,
        currency,
        expiresAt,
        now
    )

    local resultQuery = db.query(query)
    if not resultQuery then
        return false, "Could not create bounty. Please contact an administrator."
    end

    HuntedSystem.broadcastFullList()

    return true, "Bounty created successfully."
end

function HuntedSystem.claim(killer, target)
    if not killer or not target then
        return false
    end

    local bounty = HuntedSystem.getActiveByTargetGuid(target:getGuid())
    if not bounty then
        return false
    end

    if HuntedSystem.now() >= bounty.expires_at then
        db.query("UPDATE `player_hunted` SET `status` = 3 WHERE `id` = " .. bounty.id .. ";")
        HuntedSystem.broadcastRemove(bounty.target_name)
        HuntedSystem.broadcastFullList()
        return false
    end

    if killer:getGuid() == target:getGuid() then
        return false
    end

    if killer:getAccountId() == target:getAccountId() then
        return false
    end

    local rewardOk = HuntedSystem.giveReward(killer, bounty.currency, bounty.reward)
    if not rewardOk then
        return false
    end

    local update = string.format(
        "UPDATE `player_hunted` SET `status` = 2, `killer_guid` = %d, `killer_name` = %s WHERE `id` = %d;",
        killer:getGuid(),
        db.escapeString(killer:getName()),
        bounty.id
    )

    local resultQuery = db.query(update)
    if not resultQuery then
        return false
    end

    killer:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce recebeu a recompensa por matar " .. target:getName() .. ".")
    HuntedSystem.broadcastRemove(target:getName())
    HuntedSystem.broadcastFullList()

    return true
end

function HuntedSystem.expireOnStartup()
    db.query("UPDATE `player_hunted` SET `status` = 3 WHERE `status` = 1;")
end

function HuntedSystem.getAllActive()
    local list = {}
    local q = db.storeQuery("SELECT `target_name`, `reward`, `currency`, `expires_at` FROM `player_hunted` WHERE `status` = 1 AND `expires_at` > " .. HuntedSystem.now() .. " ORDER BY `created_at` DESC, `id` DESC;")
    if not q then
        return list
    end

    repeat
        local targetName = result.getString(q, "target_name")
        table.insert(list, {
            name = targetName,
            reward = result.getNumber(q, "reward"),
            currency = result.getNumber(q, "currency"),
            expires_at = result.getNumber(q, "expires_at"),
            online = Player(targetName) and 1 or 0
        })
    until not result.next(q)

    result.free(q)
    return list
end

function HuntedSystem.buildFullPayload()
    local list = HuntedSystem.getAllActive()
    local parts = {"FULL"}

    for i = 1, #list do
        parts[#parts + 1] = list[i].name .. "," .. list[i].online .. "," .. list[i].reward .. "," .. list[i].currency .. "," .. list[i].expires_at
    end

    return table.concat(parts, "|")
end

function HuntedSystem.sendFullList(player)
    player:sendExtendedOpcode(HUNTED_OPCODE, HuntedSystem.buildFullPayload())
end

function HuntedSystem.broadcastFullList()
    local payload = HuntedSystem.buildFullPayload()

    for _, player in ipairs(Game.getPlayers()) do
        player:sendExtendedOpcode(HUNTED_OPCODE, payload)
    end
end

function HuntedSystem.broadcast(message)
    for _, player in ipairs(Game.getPlayers()) do
        player:sendExtendedOpcode(HUNTED_OPCODE, message)
    end
end

function HuntedSystem.broadcastAdd(name, reward, currency, online, expiresAt)
    HuntedSystem.broadcast("ADD|" .. name .. "," .. online .. "," .. reward .. "," .. currency .. "," .. expiresAt)
end

function HuntedSystem.broadcastRemove(name)
    HuntedSystem.broadcast("REMOVE|" .. name)
end

function HuntedSystem.broadcastStatus(name, online)
    HuntedSystem.broadcast("STATUS|" .. name .. "," .. online)
end