-- Defina o opcode a ser usado
local opcodeSound = 74

-- Função para enviar som para um jogador específico
function doPlayerSendSound(player, data)
    player:sendExtendedOpcode(opcodeSound, data)
end

-- Função para enviar som para jogadores próximos ao jogador especificado
function doPlayerSendSoundAround(player, data)
    local data = data or ""
    local position = player:getPosition()
    
    local players = Game.getSpectators(position, false, true, 17, 13)
    
    for _, targetPlayer in ipairs(players) do
        targetPlayer:sendExtendedOpcode(opcodeSound, data)
    end
end

-- Função para enviar som para todos os jogadores online
function sendSoundToEveryone(data)
    local data = data or ""
    local players = Game.getPlayers()

    for _, player in ipairs(players) do
        doPlayerSendSound(player, data)
    end
end

-- Função para enviar som para jogadores em uma área específica
function sendSoundInArea(data, position)
    local data = data or ""
    local maxRangeX = 17
    local maxRangeY = 13

    local players = isPlayerInArea(position, maxRangeX, maxRangeY)
    
    for _, player in ipairs(players) do
        player:sendExtendedOpcode(opcodeSound, data)
    end
end
