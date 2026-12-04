function onUse(player, item, fromPosition, itemEx, toPosition, isHotkey)

    -- Bloqueia uso em batalha
    if player:getCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You cannot use this item while in battle.")
        return false
    end

    -- Reseta as frags (storage 10010)
    player:setStorageValue(10010, 0)

    -- Efeito visual + mensagem
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your frags have been removed!")

    -- Remove o item
    item:remove(1)
    player:save()

    return true
end
