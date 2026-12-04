local runeBackpacks = {
    [28127] = {runeId = 2268, charges = 1, name = "SD", transformTo = 28437},
    [28128] = {runeId = 2273, charges = 1, name = "UH", transformTo = 28438},
    [28129] = {runeId = 2304, charges = 2, name = "GFB", transformTo = 28441},
    [28130] = {runeId = 2302, charges = 6, name = "Fireball", transformTo = 28445},
    [28131] = {runeId = 2313, charges = 3, name = "Explosion", transformTo = 28440},
    [28132] = {runeId = 2293, charges = 4, name = "MW", transformTo = 28439},
    [28446] = {runeId = 2287, charges = 10, name = "LMM", transformTo = 28447},
    [28134] = {runeId = 2311, charges = 5, name = "HMM", transformTo = 28442},
    [28448] = {runeId = 2274, charges = 2, name = "Avalanche", transformTo = 28444},
}

local RUNE_AMOUNT = 20

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local config = runeBackpacks[item.itemid]
    if not config then
        return false
    end

    if not item:isContainer() then
        player:sendCancelMessage("This item is not a container.")
        return true
    end

    local container = Container(item.uid)
    if not container then
        player:sendCancelMessage("Could not use this backpack.")
        return true
    end

    if container:getSize() > 0 then
        player:sendCancelMessage("Remove your items from this backpack first.")
        return false
    end

    if container:getCapacity() < RUNE_AMOUNT then
        player:sendCancelMessage("This backpack does not have enough slots.")
        return true
    end

    local oldItemId = item.itemid

    item:transform(config.transformTo)

    local newItem = Item(item.uid)
    if not newItem or not newItem:isContainer() then
        player:sendCancelMessage("Could not create the rune backpack.")
        print("[Rune Backpack Error] Transformed item is not a container. Old item: " .. oldItemId .. " | New item: " .. config.transformTo)
        return true
    end

    container = Container(item.uid)
    if not container then
        player:sendCancelMessage("Could not create the rune backpack.")
        return true
    end

    local createdItems = {}

    for i = 1, RUNE_AMOUNT do
        local rune = Game.createItem(config.runeId, config.charges)
        if not rune then
            break
        end

        local result = container:addItemEx(rune, INDEX_WHEREEVER, FLAG_NOLIMIT)
        if result == RETURNVALUE_NOERROR then
            table.insert(createdItems, rune)
        else
            rune:remove()
            break
        end
    end

    if #createdItems < RUNE_AMOUNT then
        for _, createdRune in ipairs(createdItems) do
            if createdRune and createdRune:isItem() then
                createdRune:remove()
            end
        end

        item:transform(oldItemId)

        player:sendCancelMessage("There was a problem creating the runes. Please contact an administrator.")
        print("[Rune Backpack Error] Player: " .. player:getName() ..
            " | Backpack old: " .. oldItemId ..
            " | Backpack new: " .. config.transformTo ..
            " | Rune: " .. config.runeId ..
            " | Created: " .. #createdItems .. "/" .. RUNE_AMOUNT)

        return true
    end

    player:sendTextMessage(MESSAGE_INFO_DESCR, "You received 20 " .. config.name .. " runes.")

    local pos = player:getPosition()
    pos:sendMagicEffect(CONST_ME_MAGIC_BLUE)

    return true
end