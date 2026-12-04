local EXERCISE_BOX_ID = 28325

local exerciseItems = {
    sword  = {lasting = 27744},
    axe    = {lasting = 27745},
    club   = {lasting = 27746},
    bow    = {lasting = 27747},
    rod    = {lasting = 27748},
    wand   = {lasting = 27749},
    fist   = {lasting = 28459},
    shield   = {lasting = 27760},
}

local LASTING_CHARGES = 14400

function onSay(player, words, param)
    local weaponType = words:sub(2):lower()

    local weapon = exerciseItems[weaponType]
    if not weapon then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Invalid weapon type.")
        return false
    end

    local boxItem = player:getItemById(EXERCISE_BOX_ID, true)
    if not boxItem then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You need an exercise box (ID "..EXERCISE_BOX_ID..") to use this command.")
        return false
    end

    local ownerGuid = boxItem:getCustomAttribute("daily_owner_guid")

    -- Só bloqueia se existir um owner gravado e ele for diferente do player atual.
    -- Caixas antigas (sem owner gravado) passam livremente.
    if ownerGuid and tonumber(ownerGuid) ~= player:getGuid() then
        local ownerName = boxItem:getCustomAttribute("daily_owner_name")

        if ownerName and ownerName ~= "" then
            player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "This exercise box belongs to " .. ownerName .. ". You were not the one who redeemed it, so you cannot use this command.")
        else
            player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "This exercise box does not belong to you. You cannot use this command.")
        end

        return false
    end

    local itemId = weapon.lasting
    local item = player:addItem(itemId, 1)

    if item then
        item:setAttribute(ITEM_ATTRIBUTE_CHARGES, LASTING_CHARGES)
        item:setCustomAttribute("daily_owner_guid", player:getGuid())
        item:setCustomAttribute("daily_owner_name", player:getName())
        boxItem:remove(1)

        player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
            "You opened your box and received a lasting %s (%d charges)!",
            weaponType, LASTING_CHARGES
        ))
    else
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You do not have enough capacity or space to receive this item.")
    end

    return false
end