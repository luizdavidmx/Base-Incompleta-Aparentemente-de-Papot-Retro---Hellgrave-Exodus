function onUse(player, item, fromPosition, target, toPosition)
    local SLOT_BACKPACK = CONST_SLOT_BACKPACK 
    local SLOT_RING = CONST_SLOT_RING 

    if target:getId() == 28197 then

        if target:getPosition().x == SLOT_BACKPACK then
            target:transform(28196) 
        else
            target:transform(28195) 
        end

        player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)

        item:remove(1)

    else

        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You can only use this on an Uncharged Vallari Backpack.")
    end

    return true
end
