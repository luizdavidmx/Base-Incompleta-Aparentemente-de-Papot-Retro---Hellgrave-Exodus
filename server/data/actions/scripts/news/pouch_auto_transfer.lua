local pouchItemId = 28165 -- ID do Gold Pouch

local allowedItems = {
    [2148] = true,   -- Gold Coin
    [2152] = true,   -- Platinum Coin
    [2160] = true,   -- Crystal Coin
}

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local pouch = player:getItemById(pouchItemId, true)

    if not pouch then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You don't have a gold pouch.")
        return true
    end

    if not allowedItems[item:getId()] then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "This item cannot be stored in your gold pouch.")
        return true
    end

    if pouch:getCapacity() <= pouch:getSize() then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Your gold pouch is full.")
        return true
    end

    local itemCount = item:getCount()

    if item:moveTo(pouch, true) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have placed " .. itemCount .. " " .. item:getName() .. "(s) in your gold pouch.")
        return true
    else
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Failed to store the item in your gold pouch.")
        return true
    end
end
