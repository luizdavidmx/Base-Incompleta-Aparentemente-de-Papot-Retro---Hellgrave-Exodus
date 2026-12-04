function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    if item.actionid ~= TEAM_FFA.teleportActionId then
        return true
    end

    if not TEAM_FFA.eventOpen or TEAM_FFA.eventRunning then
        player:teleportTo(fromPosition)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
        player:sendCancelMessage("The event is closed.")
        return true
    end

    if not TEAM_FFA:insertPlayer(player) then
        player:teleportTo(fromPosition)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    end

    return true
end