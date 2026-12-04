function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local requiredStorage = 42397 -- Storage necessário para passar
    local storageValue = player:getStorageValue(requiredStorage)

    if storageValue >= 1 then
        player:teleportTo(toPosition, true)
        item:transform(item.itemid + 1) -- Transforma a porta (se necessário)
    else
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "you need to finish Dragon Task to enter this place.")
    end
    return true
end
