local REDSKULL_TIMER_STORAGE = 10011

function onUse(player, item, fromPosition, itemEx, toPosition, isHotkey)

    if player:getCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You cannot use this item while in battle.")
        return false
    end

    if player:getSkull() ~= SKULL_RED then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You do not have a red skull.")
        return false
    end

    player:setSkull(SKULL_NONE)
    player:setSkullTime(0)
    player:setStorageValue(REDSKULL_TIMER_STORAGE, -1)

    if not player:save() then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your red skull could not be saved. Please try again.")
        return false
    end

    item:remove(1)

    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your red skull has been removed!")

    return true
end