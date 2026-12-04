function Container.isContainer(self)
    return true
end

local LOOT_BOOST_STORAGE = 783260
local LOOT_BOOST_PERCENT = 5
local PREMIUM_LOOT_BONUS_PERCENT = 3

local goldItems = {
    [2148] = true,
    [2152] = true,
    [2160] = true
}

local outfitLootBonus = {
    [188] = 2,
    [187] = 2,

    [140] = 2,
    [132] = 2
}

local function getPlayerOutfitLootBonus(player, itemId)
    if not player then
        return 0
    end

    if not goldItems[itemId] then
        return 0
    end

    local outfit = player:getOutfit()
    if not outfit then
        return 0
    end

    return outfitLootBonus[outfit.lookType] or 0
end

function Container.createLootItem(self, item)
    if self:getEmptySlots() == 0 then
        return true
    end

    local itemCount = 0
    local randvalue = getLootRandom()

    if getGlobalStorageValue(480663) > os.time() then
        item.chance = item.chance * 1.25
    end

    local ownerId = self:getCorpseOwner()
    if ownerId and ownerId > 0 then
        local player = Player(ownerId)

        if player then
            if player:getItemCount(28165) > 0 then
                item.chance = item.chance * 1.03
            end

            if player:isPremium() then
                item.chance = item.chance * (1 + PREMIUM_LOOT_BONUS_PERCENT / 100)
            end

            if player:getStorageValue(LOOT_BOOST_STORAGE) > os.time() then
                item.chance = item.chance * (1 + LOOT_BOOST_PERCENT / 100)
            end

            local outfitBonus = getPlayerOutfitLootBonus(player, item.itemId)
            if outfitBonus > 0 then
                item.chance = item.chance * (1 + outfitBonus / 100)
            end
        end
    end

    if randvalue < item.chance then
        if ItemType(item.itemId):isStackable() then
            itemCount = randvalue % item.maxCount + 1
        else
            itemCount = 1
        end
    end

    if itemCount > 0 then
        local tmpItem = self:addItem(item.itemId, math.min(itemCount, 100))
        if not tmpItem then
            return false
        end

        if tmpItem:isContainer() then
            for i = 1, #item.childLoot do
                if not tmpItem:createLootItem(item.childLoot[i]) then
                    tmpItem:remove()
                    return false
                end
            end

            if tmpItem:getSize() == 0 then
                tmpItem:remove()
            end
        end

        if item.subType ~= -1 then
            tmpItem:setAttribute(ITEM_ATTRIBUTE_CHARGES, item.subType)
        end

        if item.actionId ~= -1 then
            tmpItem:setActionId(item.actionId)
        end

        if item.text and item.text ~= "" then
            tmpItem:setText(item.text)
        end
    end

    return true
end