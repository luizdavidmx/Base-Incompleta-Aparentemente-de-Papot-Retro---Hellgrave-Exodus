local blockedArenaAreas = {
    {
        name = "Ranked Arena 1",
        fromPos = Position(31661, 32286, 6),
        toPos = Position(31831, 32420, 6)
    },
    {
        name = "Ranked Arena 2",
        fromPos = Position(31870, 32318, 5),
        toPos = Position(31997, 32405, 5)
    }
}

local function isPositionInsideArea(position, area)
    return position.x >= area.fromPos.x and position.x <= area.toPos.x
        and position.y >= area.fromPos.y and position.y <= area.toPos.y
        and position.z >= area.fromPos.z and position.z <= area.toPos.z
end

local function getBlockedArenaArea(position)
    for _, area in ipairs(blockedArenaAreas) do
        if isPositionInsideArea(position, area) then
            return area
        end
    end

    return nil
end

function onCastSpell(creature, variant)
    local blockedArea = getBlockedArenaArea(creature:getPosition())
    if blockedArea then
        creature:sendCancelMessage("You cannot summon creatures inside ranked PvP arenas.")
        creature:getPosition():sendMagicEffect(CONST_ME_POFF)
        return false
    end

    if creature:getSkull() == SKULL_BLACK then
        creature:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
        return false
    end

    local monsterName = variant:getString()
    local monsterType = MonsterType(monsterName)

    if not monsterType then
        creature:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
        creature:getPosition():sendMagicEffect(CONST_ME_POFF)
        return false
    end

    if not creature:hasFlag(PlayerFlag_CanSummonAll) then
        if not monsterType:isSummonable() then
            creature:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
            creature:getPosition():sendMagicEffect(CONST_ME_POFF)
            return false
        end

        if #creature:getSummons() >= 2 then
            creature:sendCancelMessage("You cannot summon more creatures.")
            creature:getPosition():sendMagicEffect(CONST_ME_POFF)
            return false
        end
    end

    local manaCost = monsterType:getManaCost()
    if creature:getMana() < manaCost and not creature:hasFlag(PlayerFlag_HasInfiniteMana) then
        creature:sendCancelMessage(RETURNVALUE_NOTENOUGHMANA)
        creature:getPosition():sendMagicEffect(CONST_ME_POFF)
        return false
    end

    local position = creature:getPosition()
    local summon = Game.createMonster(monsterName, position, true)
    if not summon then
        creature:sendCancelMessage(RETURNVALUE_NOTENOUGHROOM)
        position:sendMagicEffect(CONST_ME_POFF)
        return false
    end

    creature:addMana(-manaCost)
    creature:addManaSpent(manaCost)
    creature:addSummon(summon)
    position:sendMagicEffect(CONST_ME_MAGIC_BLUE)
    summon:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

    summon:registerEvent("SummonDeath")

    return true
end