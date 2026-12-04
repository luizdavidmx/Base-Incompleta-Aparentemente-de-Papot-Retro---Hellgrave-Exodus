local specialContainerId = 28165
local maxStackSize = 100

local config = {
    [ITEM_GOLD_COIN] = {changeTo = ITEM_PLATINUM_COIN},
    [ITEM_PLATINUM_COIN] = {changeBack = ITEM_GOLD_COIN, changeTo = ITEM_CRYSTAL_COIN},
    [ITEM_CRYSTAL_COIN] = {changeBack = ITEM_PLATINUM_COIN}
}

local function getContainerStackSpace(container, itemId)
    local space = 0

    for i = 0, container:getSize() - 1 do
        local insideItem = container:getItem(i)

        if insideItem and insideItem:getId() == itemId then
            local count = insideItem:getCount()

            if count < maxStackSize then
                space = space + (maxStackSize - count)
            end
        end
    end

    return space
end

local function fillContainerStacks(container, itemId, amount)
    local remaining = amount

    for i = 0, container:getSize() - 1 do
        local insideItem = container:getItem(i)

        if insideItem and insideItem:getId() == itemId then
            local count = insideItem:getCount()

            if count < maxStackSize then
                local addCount = math.min(maxStackSize - count, remaining)

                insideItem:transform(itemId, count + addCount)
                remaining = remaining - addCount

                if remaining <= 0 then
                    return 0
                end
            end
        end
    end

    return remaining
end

local function convertCoinInsideSpecialContainer(player, container, item, newItemId, newCount, removeCount)
    local sourceCount = item:getCount()
    local stackSpace = getContainerStackSpace(container, newItemId)

    if stackSpace >= newCount then
        fillContainerStacks(container, newItemId, newCount)
        item:remove(removeCount)
        return true
    end

    if sourceCount == removeCount then
        local remaining = fillContainerStacks(container, newItemId, newCount)

        if remaining > 0 then
            item:transform(newItemId, remaining)
        else
            item:remove(removeCount)
        end

        return true
    end

    local newItem = Game.createItem(newItemId, newCount)

    if not newItem then
        return true
    end

    local result = container:addItemEx(newItem, INDEX_WHEREEVER)

    if result ~= RETURNVALUE_NOERROR then
        newItem:remove()
        player:sendCancelMessage("You do not have enough room in this container.")
        return true
    end

    item:remove(removeCount)
    return true
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    --if not player:isPremium() then
    --    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Only Premium players can change gold!")
    --    return true
    --end

    local coin = config[item:getId()]
    if not coin then
        return false
    end

    local newItemId
    local newCount
    local removeCount

    if coin.changeTo and item:getCount() == 100 then
        newItemId = coin.changeTo
        newCount = 1
        removeCount = 100
    elseif coin.changeBack then
        newItemId = coin.changeBack
        newCount = 100
        removeCount = 1
    else
        return false
    end

    local parent = item:getParent()

    if parent and parent:isContainer() and parent:getId() == specialContainerId then
        return convertCoinInsideSpecialContainer(player, parent, item, newItemId, newCount, removeCount)
    end

    local newItem = Game.createItem(newItemId, newCount)
    if not newItem then
        return true
    end

    local result = player:addItemEx(newItem, INDEX_WHEREEVER)

    if result ~= RETURNVALUE_NOERROR then
        newItem:remove()
        player:sendCancelMessage("You do not have enough room.")
        return true
    end

    item:remove(removeCount)

    return true
end