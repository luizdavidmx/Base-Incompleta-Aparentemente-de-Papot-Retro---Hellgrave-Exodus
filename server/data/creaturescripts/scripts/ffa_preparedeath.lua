function onPrepareDeath(player, killer)
    if not FREE_FOR_ALL or not FREE_FOR_ALL.eventRunning then
        return true
    end

    if not player or not player:isPlayer() then
        return true
    end

    if player:getStorageValue(FREE_FOR_ALL.storage) ~= 1 then
        return true
    end

    if not FREE_FOR_ALL.isInArena(player) then
        return true
    end

    restoreOriginalStats(player)
    player:setStorageValue(FREE_FOR_ALL.storage, -1)

    player:removeCondition(CONDITION_POISON)
    player:removeCondition(CONDITION_FIRE)
    player:removeCondition(CONDITION_ENERGY)
    player:removeCondition(CONDITION_BLEEDING)
    player:removeCondition(CONDITION_HASTE)
    player:removeCondition(CONDITION_PARALYZE)

    player:addHealth(player:getMaxHealth())
    player:addMana(player:getMaxMana())

    player:teleportTo(FREE_FOR_ALL.templePosition)
    FREE_FOR_ALL.templePosition:sendMagicEffect(CONST_ME_TELEPORT)

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Free for All] You were defeated and removed from the event.")

    return false
end