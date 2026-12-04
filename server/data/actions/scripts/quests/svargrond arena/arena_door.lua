local storages = {
    [26100] = Storage.SvargrondArena.Greenhorn,
    [27100] = Storage.SvargrondArena.Scrapper,
    [28100] = Storage.SvargrondArena.Warlord,
    [1101] = Storage.SvargrondArena.Pit -- Storage correta para o Pit
}

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    -- Logs para depuração
    -- print("Action ID da Porta:", item.actionid)
    -- print("Item ID da Porta:", item.itemid)

    -- Cannot use opened door
    if item.itemid == 5133 then
        return false
    end

    -- Verificar a Storage da Arena
    local arenaStorage = player:getStorageValue(Storage.SvargrondArena.Arena)
    -- print("Arena Storage:", arenaStorage)

    if arenaStorage < 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'This door seems to be sealed against unwanted intruders.')
        return true
    end

    -- Doors to rewards
    local cStorage = storages[item.actionid]
    if cStorage then
        -- print("Storage correspondente à porta:", cStorage)
        local playerStorageValue = player:getStorageValue(cStorage)
        -- print("Valor da Storage do Jogador:", playerStorageValue)
        
        if playerStorageValue ~= 1 then
            player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'It\'s locked.')
            return true
        end

        item:transform(item.itemid + 1)
        return true
    end

    -- Arena entrance doors (Pit door)
    local pitStorage = player:getStorageValue(Storage.SvargrondArena.Pit)
    -- print("Pit Storage:", pitStorage)
    
    if pitStorage ~= 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'This door seems to be sealed against unwanted intruders.')
        return true
    end

    -- Se a storage do Pit for 1, a porta abre e o jogador pode passar
    item:transform(item.itemid + 1)
    return true
end
