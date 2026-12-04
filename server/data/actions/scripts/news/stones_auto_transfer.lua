local pouchItemId = 28181 -- ID da Rock Bag

local allowedItems = {
    [1294] = true,   -- Small Stones
}

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local pouch = player:getItemById(pouchItemId, true)

    if not pouch then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You don't have a rock bag.")
        return true
    end

    if not allowedItems[item:getId()] then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "This item cannot be stored in your rock bag.")
        return true
    end

    if pouch:getCapacity() <= pouch:getSize() then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Your rock bag is full.")
        return true
    end

    local itemCount = item:getCount()

    if item:moveTo(pouch, true) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have placed " .. itemCount .. " " .. item:getName() .. "(s) in your rock bag.")
        return true
    else
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Failed to store the item in your rock bag.")
        return true
    end
end
