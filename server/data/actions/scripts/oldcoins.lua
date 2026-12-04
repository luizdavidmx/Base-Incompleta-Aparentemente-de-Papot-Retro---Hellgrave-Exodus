function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if not player then
        return true
    end

    local itemCount = item:getCount() -- Obtém a quantidade do item
    if itemCount < 1 then
        return false
    end

    item:remove(itemCount)

    local pointsToAdd = itemCount * 10

    local accountId = player:getAccountId()
    syncAccountAddPremiumPoints(accountId, pointsToAdd)

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have added " .. pointsToAdd .. " premium points to your store!")

    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)

    return true
end
