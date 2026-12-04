local CONFIG = {
    itemId = 28911,
    cooldownStorage = 7689514,
    cooldownSeconds = 10 * 60
}

local function sendMessage(player, message)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
end

local function formatGold(amount)
    return amount .. " gold"
end

local function getRemainingTime(seconds)
    local minutes = math.floor(seconds / 60)
    local remainingSeconds = seconds % 60

    if minutes > 0 and remainingSeconds > 0 then
        return minutes .. " minute(s) and " .. remainingSeconds .. " second(s)"
    end

    if minutes > 0 then
        return minutes .. " minute(s)"
    end

    return remainingSeconds .. " second(s)"
end

local bankItem = Action()

function bankItem.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= CONFIG.itemId then
        return false
    end

    local currentTime = os.time()
    local lastUse = player:getStorageValue(CONFIG.cooldownStorage)

    if lastUse > 0 then
        local nextUse = lastUse + CONFIG.cooldownSeconds

        if currentTime < nextUse then
            local remainingTime = nextUse - currentTime
            sendMessage(player, "You need to wait " .. getRemainingTime(remainingTime) .. " to use this item again.")
            return true
        end
    end

    local playerMoney = player:getMoney()

    if playerMoney <= 0 then
        sendMessage(player, "You do not have any money to deposit.")
        return true
    end

    if not player:removeMoney(playerMoney) then
        sendMessage(player, "Could not remove your money.")
        return true
    end

    local currentBalance = player:getBankBalance()
    player:setBankBalance(currentBalance + playerMoney)

    player:setStorageValue(CONFIG.cooldownStorage, currentTime)

    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)

    sendMessage(
        player,
        formatGold(playerMoney) .. " has been deposited into your bank balance using My Project Pix."
    )

    return true
end

bankItem:id(CONFIG.itemId)
bankItem:register()