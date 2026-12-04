function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    local PRISON_STORAGE = 5605857
    local EXIT_POSITION = Position(32353, 32216, 7)

    -- posição real do player antes de mover
    local playerPos = player:getPosition()

    if player:getStorageValue(PRISON_STORAGE) > 0 then
        player:sendCancelMessage("You were arrested and cannot leave now.")

        -- volta para a posição anterior sem arrastar efeito
        player:teleportTo(fromPosition, true)
        doSendMagicEffect(fromPosition, CONST_ME_POFF)

        return true
    end

    -- Teleporta normalmente
    player:teleportTo(EXIT_POSITION, true)
    doSendMagicEffect(EXIT_POSITION, CONST_ME_TELEPORT)

    return true
end
