function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    if player:getStorageValue(9158) == 1 and player:getStorageValue(9159) == 1 then
        player:teleportTo(fromPosition)
        fromPosition:sendMagicEffect(CONST_ME_POFF)
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You already completed this quest and cannot access this area.")
        return true
    end

    if player:getLevel() < 20 then
        player:teleportTo(fromPosition)
        fromPosition:sendMagicEffect(CONST_ME_POFF)
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You need to be at least level 20 to enter this area.")
        return true
    end

    return true
end