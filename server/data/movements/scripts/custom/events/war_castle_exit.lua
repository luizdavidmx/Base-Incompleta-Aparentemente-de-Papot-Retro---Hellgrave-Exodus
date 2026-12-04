function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    if WAR_CASTLE.isRunning() and WAR_CASTLE.isPlayerRegistered(player) then
        player:sendCancelMessage("Voce nao pode sair da area durante o War Castle.")
        player:teleportTo(fromPosition, true)
        fromPosition:sendMagicEffect(CONST_ME_POFF)
    end

    return true
end