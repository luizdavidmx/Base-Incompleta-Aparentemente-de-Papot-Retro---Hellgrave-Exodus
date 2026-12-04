function onStepIn(creature, item, position, fromPosition)
    if not creature:isPlayer() then
        return false
    end

    -- Reseta stats/flag de evento se o player ainda estiver marcado
    if isPlayerInEventZone(creature) then
        restoreOriginalStats(creature)
    end

    -- Defina o actionid que você vai usar no RME, ex: 30065
    local actionIdTeleportToHometown = 42367

    if item.actionid == actionIdTeleportToHometown then
        local town = creature:getTown()
        if not town then
            creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You do not have a town.")
            return false
        end

        local templePosition = town:getTemplePosition()
        if not templePosition then
            creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Error to find your town temple.")
            return false
        end

        creature:teleportTo(templePosition)
        creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You were teleported to your home town temple: " .. town:getName() .. ".")
    end

    return true
end