local rewardCooldown = 5 * 60 * 1000 -- 10 minutos em milissegundos

function onSay(player, words, param)
    -- Verificar se o jogador já usou o comando recentemente
    local lastUse = player:getStorageValue(93584) -- Número arbitrário para chave de armazenamento
    if lastUse ~= -1 and os.time() - lastUse < rewardCooldown / 1000 then
        player:sendTextMessage(MESSAGE_STATUS_WARNING, "You need to wait 5 minutes to use again!")
        return false
    end

    -- Adicionar os itens ao jogador (ID 28160 e 2160, 100 vezes cada)
    local item1 = 28160
    local item2 = 2160
    local quantidade = 10

    if player:addItem(item1, quantidade) then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_ORANGE, "You received " .. quantidade .. "x item ID " .. item1)
    else
        player:sendTextMessage(MESSAGE_STATUS_WARNING, "You do not have space!")
        return false
    end

    if player:addItem(item2, quantidade) then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_ORANGE, "You received " .. quantidade .. "x item ID " .. item2)
    else
        player:sendTextMessage(MESSAGE_STATUS_WARNING, "You do not have space!")
        return false
    end

    -- Atualizar o tempo de uso do comando
    player:setStorageValue(93584, os.time()) -- Armazenar o tempo do comando

    return true
end
