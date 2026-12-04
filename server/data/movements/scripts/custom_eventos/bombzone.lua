function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    if player:getGroup():getAccess() then
        player:teleportTo(BOMBZONE.positionEnterEvent)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
        return true
    end

    local joined, message = BOMBZONE:joinPlayer(player)

    if not joined then
        player:sendCancelMessage(BOMBZONE.messages.prefix .. (message or "You cannot enter BombZone right now."))
        player:teleportTo(fromPosition, true)
        player:getPosition():sendMagicEffect(CONST_ME_POFF)
        return true
    end

    return true
end