function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    if player:getGroup():getAccess() then
        player:teleportTo(SAFEZONE.positionEnterEvent)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
        return true
    end

    local joined, message = SAFEZONE:joinPlayer(player)

    if not joined then
        player:sendCancelMessage(SAFEZONE.messages.prefix .. (message or "You cannot enter SafeZone right now."))
        player:teleportTo(fromPosition, true)
        player:getPosition():sendMagicEffect(CONST_ME_POFF)
        return true
    end

    return true
end