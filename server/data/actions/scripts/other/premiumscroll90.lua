-- premium_item.lua

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local premiumDays = 90

    -- Adiciona 90 dias de premium
    player:addPremiumDays(premiumDays)

    player:sendTextMessage(MESSAGE_INFO_DESCR, "You have received 90 days of premium account!")
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)

    -- Remove o item usado
    item:remove(1)
    return true
end
