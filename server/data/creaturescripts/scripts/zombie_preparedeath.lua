-- data/creaturescripts/scripts/zombie_preparedeath.lua

local zombieTemple = Position(32015, 31876, 6)

function onPrepareDeath(player, killer)
    if not player then
        return true
    end

    -- Verifica se quem matou foi um monstro chamado "Zombie"
    if killer and killer:isMonster() and killer:getName():lower() == "zombie" then
        removeInfiniteOnly(player)

        -- Cura totalmente o player
        player:addHealth(player:getMaxHealth())

        -- Teleporta para a posição desejada
        player:teleportTo(zombieTemple)
        zombieTemple:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

        -- Mensagem ao jogador
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE,
            "You were defeated by a Zombie and sent back to the temple.")

        -- Cancela a morte
        return false
    end

    -- Permite mortes normais
    return true
end