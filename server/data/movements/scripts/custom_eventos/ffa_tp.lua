function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    if player:getStorageValue(98763259) == 1 then
        player:teleportTo(fromPosition)
        fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You already entered this Free For All Event, wait until the next one.")
        return true
    end

    player:setStorageValue(98763259, 1)
    player:teleportTo(Position(31696, 31864, 7))
    player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    player:sendTextMessage(MESSAGE_STATUS_SMALL, "You entered the Free For All waiting hall.")

    return true
end