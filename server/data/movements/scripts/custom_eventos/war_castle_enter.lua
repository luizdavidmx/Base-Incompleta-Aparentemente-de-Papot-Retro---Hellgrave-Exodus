function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    local success, result = WAR_CASTLE.registerPlayer(player)

    if not success then
        player:sendCancelMessage(result or "You cannot join War Castle right now.")
        player:teleportTo(fromPosition, true)
        fromPosition:sendMagicEffect(CONST_ME_POFF)
        return true
    end

    player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    return true
end