-- Lista de streamers autorizados (nomes em minúsculo)
local streamers = {
    -- ["nome do personagem em minusculo"] = true,
}

-- Streamers que NÃO passam por nenhuma verificação (sempre podem usar)
local bypassCooldown = {
    -- ["nome do personagem em minusculo"] = true,
}

local BROADCAST_STORAGE = 457963 -- escolha um storage livre no seu servidor
local COOLDOWN_24H = 24 * 60 * 60 -- 24 horas em segundos
local GLOBAL_INTERVAL = 10 * 60 -- 10 minutos em segundos

-- Guarda o horário do último broadcast feito por qualquer streamer
-- OBS: essa variável reseta quando o servidor reinicia (fica em memória).
local lastGlobalBroadcast = 0

function onSay(player, words, param)
    local playerName = player:getName():lower()

    if not streamers[playerName] then
        player:sendCancelMessage("Voce nao tem permissao para usar este comando.")
        return false
    end

    if param == "" then
        player:sendCancelMessage("Digite uma mensagem para o broadcast.")
        return false
    end

    local currentTime = os.time()
    local isBypass = bypassCooldown[playerName]

    -- Se não for bypass, checa cooldown individual de 24h
    if not isBypass then
        local lastUse = player:getStorageValue(BROADCAST_STORAGE)
        if lastUse and lastUse > 0 then
            local timePassed = currentTime - lastUse
            if timePassed < COOLDOWN_24H then
                local remaining = COOLDOWN_24H - timePassed
                local hours = math.floor(remaining / 3600)
                local minutes = math.floor((remaining % 3600) / 60)
                local seconds = remaining % 60
                player:sendCancelMessage(string.format(
                    "Voce ja usou o broadcast hoje. Tente novamente em %02dh %02dm %02ds.",
                    hours, minutes, seconds
                ))
                return false
            end
        end

        -- Se não for bypass, checa intervalo global de 10 minutos
        local timeSinceLastGlobal = currentTime - lastGlobalBroadcast
        if timeSinceLastGlobal < GLOBAL_INTERVAL then
            local remaining = GLOBAL_INTERVAL - timeSinceLastGlobal
            local minutes = math.floor(remaining / 60)
            local seconds = remaining % 60
            player:sendCancelMessage(string.format(
                "Aguarde o intervalo entre broadcasts. Tente novamente em %02dm %02ds.",
                minutes, seconds
            ))
            return false
        end
    end

    -- Tudo certo, realiza o broadcast
    if not isBypass then
        player:setStorageValue(BROADCAST_STORAGE, currentTime)
        lastGlobalBroadcast = currentTime
    end

    print("> " .. player:getName() .. " broadcasted: \"" .. param .. "\".")
    for _, targetPlayer in ipairs(Game.getPlayers()) do
        targetPlayer:sendPrivateMessage(player, param, TALKTYPE_BROADCAST)
    end

    return false
end