local config = {
    [50011] = Position(32636, 31881, 2),
    [50012] = Position(32636, 31881, 7)
}

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local targetPosition = config[item.actionid]
    if not targetPosition then
        return true
    end

    item:transform(item.itemid == 1945 and 1946 or 1945)

    local checkPosition = (item.actionid == 50011) and Position(32636, 31881, 7) or Position(32636, 31881, 2)
    local creature1 = Tile(checkPosition):getTopCreature()
    local creature2 = Tile(targetPosition):getTopCreature()

    if creature1 and creature1:isPlayer() and creature2 and creature2:isPlayer() then
        local pos1 = creature1:getPosition()
        local pos2 = creature2:getPosition()
        
        pos1:sendMagicEffect(CONST_ME_TELEPORT)
        pos2:sendMagicEffect(CONST_ME_TELEPORT)
        
        creature1:teleportTo(pos2, true)
        creature2:teleportTo(pos1, true)

        pos1:sendMagicEffect(CONST_ME_TELEPORT)
        pos2:sendMagicEffect(CONST_ME_TELEPORT)
    elseif creature1 and creature1:isPlayer() then
        creature1:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
        creature1:teleportTo(targetPosition, true)
        targetPosition:sendMagicEffect(CONST_ME_TELEPORT)
    elseif creature2 and creature2:isPlayer() then
        creature2:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
        creature2:teleportTo(checkPosition, true)
        checkPosition:sendMagicEffect(CONST_ME_TELEPORT)
    end

    return true
end
